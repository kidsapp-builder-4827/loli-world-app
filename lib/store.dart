import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'content.dart';
import 'packs.dart';

String hashStr(String s) => sha256.convert(utf8.encode('loli:$s')).toString();
String dayKey([DateTime? d]) {
  d ??= DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

const subjectNames = {
  'arabic': 'اللغة العربية', 'math': 'الرياضيات', 'science': 'العلوم', 'english': 'الإنجليزية',
  'life': 'مهارات الحياة', 'logic': 'المنطق والألوان', 'religion': 'القيم الدينية',
};
const subjectEmoji = {
  'arabic': '🔤', 'math': '🔢', 'science': '🔬', 'english': '🅰️', 'life': '🌟', 'logic': '🧩', 'religion': '🕌',
};
const interestList = {
  'animals': ['الحيوانات', '🐘'], 'space': ['الفضاء', '🚀'], 'cars': ['السيارات', '🚗'],
  'dino': ['الديناصورات', '🦖'], 'sea': ['البحر', '🐠'], 'nature': ['الطبيعة', '🌳'],
  'sports': ['الرياضة', '⚽'], 'art': ['الرسم والألوان', '🎨'],
};
const badgeNames = {
  'first10': ['🥇', 'عشر إجابات صحيحة'], 'p100': ['💯', 'مئة نقطة'], 'p500': ['🏆', 'خمسمئة نقطة'],
  'story3': ['📖', 'قرأ ثلاث قصص'], 'daily': ['📅', 'أنهى التحدي اليومي'], 'beatloli': ['🐝', 'فاز على لولي'],
  'season': ['❄️', 'بطل المسابقة الموسمية'],
};

Map<String, int> _mi(dynamic m) => (m as Map? ?? {}).map((k, v) => MapEntry(k.toString(), (v as num).toInt()));

class Child {
  String id, name, gender;
  DateTime birth;
  Map<String, int> interests, level, usage, bonus, chatCount, played, totalAns, totalOk, pointsByDay, gameLevel;
  Map<String, List<int>> recent, pools;
  List<String> subjects, badges, storiesRead, stickers;
  List<int> quranSurahs;
  Map<String, List<int>> quranMem;
  String? quranPrize;
  int streak;
  String? lastActiveDay;
  List<Map<String, dynamic>> chatLog;
  int points;
  String? dailyDone, lockStart, lockEnd;
  int? limitMinutes;
  bool companionOn, quizDone;
  Child({
    required this.id, required this.name, required this.gender, required this.birth,
    Map<String, int>? interests, List<String>? subjects, this.points = 0, List<String>? badges,
    Map<String, int>? level, Map<String, List<int>>? recent, Map<String, int>? usage, Map<String, int>? bonus,
    Map<String, int>? chatCount, List<Map<String, dynamic>>? chatLog, List<String>? storiesRead,
    Map<String, int>? played, Map<String, int>? totalAns, Map<String, int>? totalOk, Map<String, int>? pointsByDay,
    Map<String, int>? gameLevel, Map<String, List<int>>? pools,
    this.dailyDone, this.limitMinutes, this.lockStart, this.lockEnd, this.companionOn = true, this.quizDone = false,
    this.streak = 0, this.lastActiveDay, List<String>? stickers,
    List<int>? quranSurahs, Map<String, List<int>>? quranMem, this.quranPrize,
  })  : interests = interests ?? {},
        subjects = subjects ?? ['arabic', 'math', 'science', 'english', 'life', 'logic'],
        badges = badges ?? [], level = level ?? {}, recent = recent ?? {}, usage = usage ?? {},
        bonus = bonus ?? {}, chatCount = chatCount ?? {}, chatLog = chatLog ?? [],
        storiesRead = storiesRead ?? [], played = played ?? {}, totalAns = totalAns ?? {},
        totalOk = totalOk ?? {}, pointsByDay = pointsByDay ?? {},
        gameLevel = gameLevel ?? {}, pools = pools ?? {}, stickers = stickers ?? [],
        quranSurahs = quranSurahs ?? [], quranMem = quranMem ?? {};

  int get age {
    final n = DateTime.now();
    int a = n.year - birth.year;
    if (n.month < birth.month || (n.month == birth.month && n.day < birth.day)) a--;
    return a;
  }

  bool get overAge => age > 8;
  bool get tooYoung => age < 3;
  int lvl(String s) => level[s] ?? 1;

  double get avgLevel {
    final subs = subjects.where((s) => subjectNames.containsKey(s)).toList();
    if (subs.isEmpty) return 1;
    return subs.map((s) => lvl(s)).reduce((a, b) => a + b) / subs.length;
  }

  int get answered => totalAns.values.fold(0, (a, b) => a + b);

  /// 1 = لولي الصغير (3-5), 2 = لولي المستكشف (6-8), 3 = لولي الخبير (9+). Moves by age and by actual level.
  int get band {
    if (age >= 9) return 3;
    if (age >= 6) return 2;
    if (age >= 5 && avgLevel >= 2.4 && answered >= 30) return 2;
    return 1;
  }

  bool get promotedEarly => age < 6 && band == 2;

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'gender': gender, 'birth': birth.toIso8601String(),
        'interests': interests, 'subjects': subjects, 'points': points, 'badges': badges,
        'level': level, 'recent': recent, 'usage': usage, 'bonus': bonus, 'chatCount': chatCount,
        'gameLevel': gameLevel, 'pools': pools,
        'chatLog': chatLog, 'storiesRead': storiesRead, 'played': played, 'totalAns': totalAns,
        'totalOk': totalOk, 'pointsByDay': pointsByDay, 'dailyDone': dailyDone, 'limitMinutes': limitMinutes,
        'lockStart': lockStart, 'lockEnd': lockEnd, 'companionOn': companionOn, 'quizDone': quizDone,
        'streak': streak, 'lastActiveDay': lastActiveDay, 'stickers': stickers,
        'quranSurahs': quranSurahs, 'quranMem': quranMem, 'quranPrize': quranPrize,
      };

  factory Child.fromJson(Map<String, dynamic> j) => Child(
        id: j['id'], name: j['name'], gender: j['gender'], birth: DateTime.parse(j['birth']),
        interests: _mi(j['interests']), subjects: List<String>.from(j['subjects'] ?? []),
        points: j['points'] ?? 0, badges: List<String>.from(j['badges'] ?? []), level: _mi(j['level']),
        recent: (j['recent'] as Map? ?? {}).map((k, v) => MapEntry(k.toString(), List<int>.from(v))),
        usage: _mi(j['usage']), bonus: _mi(j['bonus']), chatCount: _mi(j['chatCount']),
        chatLog: List<Map<String, dynamic>>.from((j['chatLog'] ?? []).map((e) => Map<String, dynamic>.from(e))),
        storiesRead: List<String>.from(j['storiesRead'] ?? []), played: _mi(j['played']),
        totalAns: _mi(j['totalAns']), totalOk: _mi(j['totalOk']), pointsByDay: _mi(j['pointsByDay']),
        gameLevel: _mi(j['gameLevel']),
        pools: (j['pools'] as Map? ?? {}).map((k, v) => MapEntry(k.toString(), List<int>.from(v))),
        dailyDone: j['dailyDone'], limitMinutes: j['limitMinutes'], lockStart: j['lockStart'], lockEnd: j['lockEnd'],
        companionOn: j['companionOn'] ?? true, quizDone: j['quizDone'] ?? false,
        streak: j['streak'] ?? 0, lastActiveDay: j['lastActiveDay'],
        stickers: List<String>.from(j['stickers'] ?? []),
        quranSurahs: List<int>.from((j['quranSurahs'] ?? []).map((e) => (e as num).toInt())),
        quranMem: (j['quranMem'] as Map? ?? {}).map((k, v) => MapEntry(k.toString(), List<int>.from((v as List).map((e) => (e as num).toInt())))),
        quranPrize: j['quranPrize'],
      );
}

/// Bump when the saved shape changes and add a step in AppState._migrate.
const int kSchema = 3;

class AppState extends ChangeNotifier {
  final Random _rng = Random();
  SharedPreferences? _p;
  String? email, passHash, pinHash, currentId;
  bool consent = false, religion = false, loggedIn = false;
  List<Child> children = [];
  List<Map<String, dynamic>> support = [];
  /// stories the parent switched off (owner mode)
  Set<String> hiddenStories = {};
  /// Parent toggle: children may answer by voice (off by default).
  bool voiceAnswers = false;
  List<Story> get visibleStories {
    final s = currentSeason(Packs.season);
    return [...stories, ...calmStories, if (s != null) ...seasonStories.where((x) => x.tags.contains(s.id))]
        .where((s) => !hiddenStories.contains(s.id))
        .toList();
  }

  /// Arcade game level (1-5). Default follows the age band; rises when the child finishes a game.
  int gameLvl(Child c, String gameId) => (c.gameLevel[gameId] ?? c.band).clamp(1, 5);

  /// Bump a finished arcade game one level up (max 5). Returns the new level, or 0 when already max.
  int gameLevelUp(Child c, String gameId) {
    final l = gameLvl(c, gameId);
    if (l >= 5) return 0;
    c.gameLevel[gameId] = l + 1;
    changed();
    return l + 1;
  }

  /// Fixed-pool quiz draw: shuffled, no repeats until the whole level pool cycles.
  List<Q> drawQuestions(Child c, String subject, int level, int n) {
    final pool = Packs.pool(subject, level);
    if (pool.isEmpty) return [];
    final key = '$subject:$level';
    var q = (c.pools[key] ?? []).where((i) => i < pool.length).toList();
    while (q.length < n) {
      final all = List<int>.generate(pool.length, (i) => i)..removeWhere(q.contains)..shuffle(_rng);
      if (all.isEmpty) break;
      q.addAll(all);
    }
    final take = q.take(n).toList();
    c.pools[key] = q.skip(n).length == q.length - n ? q.skip(n).toList() : [];
    changed();
    return [for (final i in take) shuffledQ(pool[i], _rng)];
  }

  Child? get current {
    for (final c in children) {
      if (c.id == currentId) return c;
    }
    return null;
  }

  Future<void> load() async {
    _readFailed = false;
    _p = await SharedPreferences.getInstance();
    final s = _p!.getString('state');
    if (s != null) {
      try {
        final j = Map<String, dynamic>.from(jsonDecode(s));
        final from = (j['v'] as num?)?.toInt() ?? 1;
        if (from < kSchema) {
          // keep an untouched copy of the old data before anything is rewritten
          await _p!.setString('state_backup_v$from', s);
          _migrate(j, from);
        }
        email = j['email'];
        passHash = j['passHash'];
        pinHash = j['pinHash'];
        consent = j['consent'] ?? false;
        religion = j['religion'] ?? false;
        loggedIn = j['loggedIn'] ?? false;
        hiddenStories = Set<String>.from((j['hidden'] as List? ?? []).map((e) => e.toString()));
        voiceAnswers = j['voiceAns'] == true;
        children = (j['children'] as List? ?? []).map((e) => Child.fromJson(Map<String, dynamic>.from(e))).toList();
        support = List<Map<String, dynamic>>.from((j['support'] ?? []).map((e) => Map<String, dynamic>.from(e)));
      } catch (e) {
        debugPrint('load error $e');
        // never overwrite data we could not read: keep the raw copy and stop saving over it
        try {
          if (_p!.getString('state_unreadable') == null) await _p!.setString('state_unreadable', s);
        } catch (_) {}
        _readFailed = true;
      }
    }
    notifyListeners();
  }

  bool _readFailed = false;

  /// Upgrades old saved data step by step. Missing fields already have defaults in Child.fromJson.
  void _migrate(Map<String, dynamic> j, int from) {
    // v1 -> v2: version field added, no shape change.
    // v2 -> v3: Quran tracker fields added; Child.fromJson defaults cover them.
  }

  Future<void> save() async {
    if (_readFailed) return;
    await _p?.setString('state', jsonEncode({
      'v': kSchema,
      'email': email, 'passHash': passHash, 'pinHash': pinHash, 'consent': consent, 'religion': religion,
      'loggedIn': loggedIn, 'children': children.map((c) => c.toJson()).toList(), 'support': support,
      'hidden': hiddenStories.toList(),
      'voiceAns': voiceAnswers,
    }));
  }

  void changed() {
    save();
    notifyListeners();
  }

  bool get hasAccount => email != null;

  void register(String e, String pass, String pin) {
    email = e.trim().toLowerCase();
    passHash = hashStr(pass);
    pinHash = hashStr(pin);
    consent = true;
    loggedIn = true;
    children = [];
    changed();
  }

  bool login(String e, String pass) {
    if (email == e.trim().toLowerCase() && passHash == hashStr(pass)) {
      loggedIn = true;
      changed();
      return true;
    }
    return false;
  }

  void logout() {
    loggedIn = false;
    currentId = null;
    changed();
  }

  bool checkPin(String pin) => pinHash == hashStr(pin);

  Child addChild(String name, DateTime birth, String gender) {
    final c = Child(id: 'c${DateTime.now().microsecondsSinceEpoch}', name: name, gender: gender, birth: birth);
    children.add(c);
    changed();
    return c;
  }

  void deleteChild(Child c) {
    children.remove(c);
    if (currentId == c.id) currentId = null;
    changed();
  }

  int usedToday(Child c) => c.usage[dayKey()] ?? 0;

  void tick(Child c, int secs) {
    c.usage[dayKey()] = usedToday(c) + secs;
    if (c.usage.length > 40) {
      final keys = c.usage.keys.toList()..sort();
      c.usage.remove(keys.first);
    }
    save();
  }

  /// null if allowed, otherwise the reason text.
  String? blockReason(Child c) {
    if (c.limitMinutes != null) {
      final allowed = c.limitMinutes! * 60 + (c.bonus[dayKey()] ?? 0);
      if (usedToday(c) >= allowed) return 'انتهى وقت اللعب اليوم';
    }
    if (c.lockStart != null && c.lockEnd != null) {
      int m(String s) => int.parse(s.split(':')[0]) * 60 + int.parse(s.split(':')[1]);
      final n = DateTime.now();
      final now = n.hour * 60 + n.minute;
      final a = m(c.lockStart!), b = m(c.lockEnd!);
      final inLock = a <= b ? (now >= a && now < b) : (now >= a || now < b);
      if (inLock) return 'التطبيق مقفل الآن (وقت الراحة)';
    }
    return null;
  }

  /// Back to level 1 for a subject. Points, badges and other progress stay.
  void resetGame(Child c, String subject) {
    c.level[subject] = 1;
    c.recent[subject] = [];
    changed();
  }

  void recordAnswer(Child c, String subject, bool ok) {
    c.totalAns[subject] = (c.totalAns[subject] ?? 0) + 1;
    if (ok) c.totalOk[subject] = (c.totalOk[subject] ?? 0) + 1;
    final r = c.recent[subject] ?? [];
    r.add(ok ? 1 : 0);
    if (r.length > 6) r.removeAt(0);
    c.recent[subject] = r;
    if (r.length >= 5) {
      final sc = r.reduce((a, b) => a + b) / r.length;
      final l = c.lvl(subject);
      if (sc >= 0.8 && l < 3) {
        c.level[subject] = l + 1;
        c.recent[subject] = [];
      } else if (sc <= 0.4 && l > 1) {
        c.level[subject] = l - 1;
        c.recent[subject] = [];
      }
    }
    if (ok) addPoints(c, 10);
    if (c.totalOk.values.fold(0, (a, b) => a + b) >= 10) _badge(c, 'first10');
    if (c.points >= 100) _badge(c, 'p100');
    if (c.points >= 500) _badge(c, 'p500');
    changed();
  }

  void addPoints(Child c, int p) {
    c.points += p;
    c.pointsByDay[dayKey()] = (c.pointsByDay[dayKey()] ?? 0) + p;
    recordActivity(c);
  }

  /// Bedtime mode: when set (runtime only), story/bedtime screens end the session at this time.
  DateTime? bedtimeEnd;

  int? _pendingStreak;

  /// One-shot child-facing Quran celebration: 1 = a verse marked, 2 = a surah completed, 3 = the whole plan completed.
  int? _pendingQuran;
  int? consumeQuranCelebration() {
    final v = _pendingQuran;
    _pendingQuran = null;
    return v;
  }

  /// Parent picks the memorization plan (surah chapter numbers) and the promised reward text.
  void setQuranPlan(Child c, List<int> surahs, String? prize) {
    c.quranSurahs = List<int>.from(surahs)..sort();
    c.quranPrize = (prize ?? '').trim().isEmpty ? null : prize!.trim();
    changed();
  }

  int quranMemCount(Child c, int surah) => (c.quranMem['$surah'] ?? []).length;

  /// Parent marks or unmarks one verse as memorized. Returns 2 when this completed a surah,
  /// 3 when it completed the whole plan, 1 for an ordinary verse mark, 0 when unmarking.
  int toggleQuranVerse(Child c, QuranChapter ch, int ayah) {
    final key = '${ch.n}';
    final mem = c.quranMem[key] ?? [];
    if (mem.contains(ayah)) {
      mem.remove(ayah);
      c.quranMem[key] = mem;
      changed();
      return 0;
    }
    mem.add(ayah);
    mem.sort();
    c.quranMem[key] = mem;
    var result = 1;
    if (mem.length >= ch.verses.length) {
      final sticker = 'quran_surah_${ch.n}';
      if (!c.stickers.contains(sticker)) {
        c.stickers.add(sticker);
        addPoints(c, 50);
      }
      result = 2;
      final planDone = c.quranSurahs.isNotEmpty && c.quranSurahs.every((n) => c.stickers.contains('quran_surah_$n'));
      if (planDone && !c.stickers.contains('quran_all')) {
        c.stickers.add('quran_all');
        result = 3;
      }
    }
    _pendingQuran = result;
    changed();
    return result;
  }

  /// Whole-plan progress across chapters the parent selected.
  int quranPlanDone(Child c, List<QuranChapter> chapters) =>
      c.quranSurahs.fold(0, (a, n) => a + quranMemCount(c, n));

  int quranPlanTotal(Child c, List<QuranChapter> chapters) {
    var t = 0;
    for (final n in c.quranSurahs) {
      for (final ch in chapters) {
        if (ch.n == n) t += ch.verses.length;
      }
    }
    return t;
  }

  /// One-shot: the home screen speaks the celebration for a newly earned streak sticker.
  int? consumeStreakCelebration() {
    final v = _pendingStreak;
    _pendingStreak = null;
    return v;
  }

  /// Marks the child active today. Returns the milestone day count when a streak sticker is earned, else null.
  int? recordActivity(Child c) {
    final today = dayKey();
    if (c.lastActiveDay == today) return null;
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yKey = '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
    c.streak = (c.lastActiveDay == yKey) ? c.streak + 1 : 1;
    c.lastActiveDay = today;
    int? earned;
    if (stickerMilestones.containsKey(c.streak) && !c.stickers.contains('streak_${c.streak}')) {
      c.stickers.add('streak_${c.streak}');
      earned = c.streak;
      _pendingStreak = c.streak;
    }
    changed();
    return earned;
  }

  void _badge(Child c, String b) {
    if (!c.badges.contains(b)) c.badges.add(b);
  }

  void giveBadge(Child c, String b) {
    _badge(c, b);
    changed();
  }

  void like(Child c, List<String> tags, [int w = 1]) {
    for (final t in tags) {
      c.interests[t] = (c.interests[t] ?? 0) + w;
    }
    changed();
  }

  List<String> topInterests(Child c, [int n = 3]) {
    final e = c.interests.entries.where((e) => e.value > 0).toList()..sort((a, b) => b.value.compareTo(a.value));
    return e.take(n).map((x) => x.key).toList();
  }
}
