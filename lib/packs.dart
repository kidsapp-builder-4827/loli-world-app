import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'content.dart';
import 'main.dart';

/// Content packs: stories (and later games/questions) published as JSON in the public content repo.
/// The app caches the last pack, so it works offline, and fetches a fresh one on every launch.
class Packs {
  static const base = 'https://raw.githubusercontent.com/kidsapp-builder-4827/loli-world-content/main/packs/';
  static final Set<String> _remoteIds = {};
  static const bankSubjects = ['arabic', 'math', 'science', 'life', 'religion', 'english', 'logic'];
  static final Map<String, Map<int, List<Q>>> _banks = {};

  /// The fixed question pool for a subject and level (bundled with the app, refreshed from the repo).
  static List<Q> pool(String subject, int level) => _banks[subject]?[level] ?? const [];

  static void _applyBank(String subject, String body) {
    final j = jsonDecode(body);
    final byLevel = <int, List<Q>>{1: [], 2: [], 3: []};
    for (final e in (j['bank'] as List? ?? [])) {
      try {
        final m = Map<String, dynamic>.from(e);
        final l = (m['l'] as num).toInt().clamp(1, 3);
        byLevel[l]!.add(Q(subject, m['q'] as String, List<String>.from(m['o'] as List), (m['a'] as num).toInt(),
            visual: m['e'] as String?, speak: m['s'] as String?, speakLang: m['lang'] as String?, emojiOptions: m['eo'] == true));
      } catch (err) {
        debugPrint('bad bank item in $subject: $err');
      }
    }
    _banks[subject] = byLevel;
  }

  /// Bundled snapshot of every question bank, so quizzes work on first launch without internet.
  static Future<void> loadBundled() async {
    for (final s in bankSubjects) {
      try {
        _applyBank(s, await rootBundle.loadString('assets/banks/bank_$s.json'));
      } catch (e) {
        debugPrint('bundled bank $s missing: $e');
      }
    }
    try {
      applySeason(await rootBundle.loadString('assets/season.json'));
    } catch (e) {
      debugPrint('bundled season missing: $e');
    }
  }
  /// riddles: [question, answer]. weekly: {g: gameId, n: times, t: title, e: emoji}
  static DateTime? lastSync;
  static String lastStatus = 'لم يتم التحديث بعد';
  static final List<List<String>> riddles = [];
  static final List<Map<String, dynamic>> weekly = [];
  /// Parsed packs/season.json (Ramadan/Eid windows). Null until bundled or remote copy loads.
  static Map<String, dynamic>? season;

  static void applySeason(String body) {
    try {
      final j = Map<String, dynamic>.from(jsonDecode(body));
      if (j['seasons'] is List) season = j;
    } catch (e) {
      debugPrint('bad season json: $e');
    }
  }

  static void applyRiddles(String body) {
    final j = jsonDecode(body);
    final out = <List<String>>[];
    for (final r in (j['riddles'] as List? ?? [])) {
      final q = r['q'], a = r['a'];
      if (q is String && a is String && q.isNotEmpty && a.isNotEmpty) out.add([q, a]);
    }
    if (out.isNotEmpty) {
      riddles
        ..clear()
        ..addAll(out);
    }
  }

  static void applyWeekly(String body) {
    final j = jsonDecode(body);
    final out = <Map<String, dynamic>>[];
    for (final w in (j['weekly'] as List? ?? [])) {
      if (w['g'] is String && w['n'] is num && w['t'] is String) out.add(Map<String, dynamic>.from(w));
    }
    if (out.isNotEmpty) {
      weekly
        ..clear()
        ..addAll(out);
    }
  }


  static Story? _story(Map j) {
    try {
      final pages = <Pg>[];
      for (final p in (j['pages'] as List)) {
        pages.add(Pg(p['t'] as String, p['s'] as String, audio: p['a'] as String?));
      }
      Q? q;
      final qj = j['quiz'];
      if (qj != null) {
        q = Q(j['subject'] as String, qj['q'] as String, List<String>.from(qj['o']), (qj['a'] as num).toInt());
      }
      return Story(j['id'] as String, j['title'] as String, j['emoji'] as String? ?? '📖', j['type'] as String? ?? 'edu',
          j['subject'] as String, List<String>.from(j['tags'] ?? []), pages, quiz: q);
    } catch (e) {
      debugPrint('bad story in pack: $e');
      return null;
    }
  }

  static int apply(String body) {
    final j = jsonDecode(body);
    var added = 0;
    final seen = <String>{};
    for (final sj in (j['stories'] as List? ?? [])) {
      final s = _story(Map<String, dynamic>.from(sj));
      if (s == null) continue;
      final i = stories.indexWhere((x) => x.id == s.id);
      if (i >= 0) {
        stories[i] = s;
      } else {
        stories.add(s);
        added++;
      }
      _remoteIds.add(s.id);
      seen.add(s.id);
    }
    // stories the owner switched off or deleted in the web page disappear now
    final gone = j['stories'] is! List ? <String>[] : _remoteIds.where((id) => !seen.contains(id)).toList();
    for (final id in gone) {
      stories.removeWhere((x) => x.id == id);
      _remoteIds.remove(id);
      added++;
    }
    return added;
  }

  static Future<void> loadCached() async {
    try {
      final p = await SharedPreferences.getInstance();
      final c = p.getString('pack_stories');
      if (c != null) apply(c);
      final r = p.getString('pack_riddles');
      if (r != null) applyRiddles(r);
      final w = p.getString('pack_weekly');
      if (w != null) applyWeekly(w);
      final se = p.getString('pack_season');
      if (se != null) applySeason(se);
      for (final s in bankSubjects) {
        final b = p.getString('pack_bank_$s');
        if (b != null) _applyBank(s, b);
      }
    } catch (e) {
      debugPrint('cached pack error: $e');
    }
  }

  static Future<bool> syncRemote() async {
    var ok = false;
    try {
      final r = await http.get(Uri.parse('${base}stories.json')).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception('http ${r.statusCode}');
      final body = utf8.decode(r.bodyBytes);
      final added = apply(body);
      final p = await SharedPreferences.getInstance();
      await p.setString('pack_stories', body);
      if (added > 0) app.changed();
      ok = true;
      lastSync = DateTime.now();
      lastStatus = 'تم التحديث. القصص: ${stories.length}';
    } catch (e) {
      debugPrint('pack sync skipped: $e');
      lastStatus = 'تعذر التحديث. تأكد من الإنترنت';
    }
    for (final s in bankSubjects) {
      try {
        final r = await http.get(Uri.parse('${base}bank_$s.json')).timeout(const Duration(seconds: 10));
        if (r.statusCode != 200) continue;
        final body = utf8.decode(r.bodyBytes);
        _applyBank(s, body);
        final p = await SharedPreferences.getInstance();
        await p.setString('pack_bank_$s', body);
      } catch (e) {
        debugPrint('bank $s sync skipped: $e');
      }
    }
    for (final n in ['riddles', 'weekly', 'season']) {
      try {
        final r = await http.get(Uri.parse('$base$n.json')).timeout(const Duration(seconds: 10));
        if (r.statusCode != 200) continue;
        final body = utf8.decode(r.bodyBytes);
        if (n == 'riddles') {
          applyRiddles(body);
        } else if (n == 'weekly') {
          applyWeekly(body);
        } else {
          applySeason(body);
        }
        final p = await SharedPreferences.getInstance();
        await p.setString('pack_$n', body);
      } catch (e) {
        debugPrint('$n sync skipped: $e');
      }
    }
    return ok;
  }
}
