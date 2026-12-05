import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:loli_world/content.dart';
import 'package:loli_world/spoken.dart';
import 'package:loli_world/voice.dart';

void main() {
  test('spoken manifest: unique keys, no emoji, name lines covered, dumped for recording', () {
    final rj = File('packs/riddles.json');
    final sj = File('packs/stories.json');
    final riddles = <List<String>>[];
    final prompts = <String>[];
    if (rj.existsSync()) {
      for (final r in jsonDecode(rj.readAsStringSync())['riddles']) {
        riddles.add([r['q'] as String, r['a'] as String]);
      }
    }
    if (sj.existsSync()) {
      for (final s in jsonDecode(sj.readAsStringSync())['stories']) {
        final q = s['quiz'];
        if (q != null) prompts.add(q['q'] as String);
      }
    }
    final bankLines = <Map<String, String>>[];
    final banks = <String, List<dynamic>>{};
    for (final s in ['arabic', 'math', 'english', 'logic', 'science', 'life', 'religion']) {
      final f = File('assets/banks/bank_$s.json');
      expect(f.existsSync(), true, reason: 'missing bank_$s.json');
      final list = jsonDecode(f.readAsStringSync())['bank'] as List<dynamic>;
      banks[s] = list;
      for (final q in list) {
        final speak = (q['s'] as String?) ?? (q['q'] as String);
        bankLines.add({'text': speak, 'lang': (q['lang'] as String?) ?? 'ar'});
      }
    }
    final m = allSpoken(packRiddles: riddles, packQuizPrompts: prompts, bankLines: bankLines);
    expect(m.length, greaterThan(150));
    expect(m.map((e) => e['key']).toSet().length, m.length);
    for (final e in m) {
      expect(e['text']!.contains('{'), false, reason: e['text']);
      expect(spokenKey(e['text']!), e['key']);
    }
    final keys = m.map((e) => e['key']).toSet();
    expect(keys.contains(spokenKey(Say.hello1.boy)), true);
    expect(keys.contains(spokenKey(Say.surprise(9))), true);
    expect(keys.contains(spokenKey(Say.pressNumber('4'))), true);
    expect(keys.contains(spokenKey('كم يساوي 3 زائد 4')), true);
    expect(keys.contains(spokenKey(Say.levelUp(2))), true);
    expect(keys.contains(spokenKey(Say.levelUp(5))), true);
    for (final s in banks.keys) {
      for (final q in banks[s]!) {
        final speak = (q['s'] as String?) ?? (q['q'] as String);
        expect(keys.contains(spokenKey(speak)), true, reason: '$s L${q['l']} $speak');
        expect(spokenText(speak).isNotEmpty, true, reason: '$s L${q['l']} empty speak');
      }
    }
    final out = File(Platform.environment['SPOKEN_OUT'] ?? '/tmp/spoken_manifest.json');
    out.writeAsStringSync(const JsonEncoder.withIndent(' ').convert(m));
  });

  test('voice matching: option, number words, riddle answer, plain-text only', () {
    expect(matchOption('أنا أعتقد النحلة', ['الفيل', 'النحلة', 'الأسد']), 1);
    expect(matchOption('نحلة', ['الفيل', 'النحلة', 'الأسد']), 1);
    expect(matchOption('ثلاثة', ['2', '3', '4']), 1);
    expect(matchOption('٤', ['2', '3', '4']), 2);
    expect(matchOption('الفيل الأسد', ['الفيل', 'النحلة', 'الأسد']), -1);
    expect(matchOption('', ['1', '2']), -1);
    expect(matchOption('بطة', ['الفيل', 'النحلة']), -1);
    expect(matchAnswer('هي الفيل', 'الفيل'), true);
    expect(matchAnswer('فيل', 'الفيل'), true);
    expect(matchAnswer('الأسد', 'الفيل'), false);
    expect(canAnswerByVoice(['الماء', 'الحلوى'], false), true);
    expect(canAnswerByVoice(['🍎', '⭐'], true), false);
    expect(canAnswerByVoice(['fish', 'سمكة'], false), false);
    expect(canAnswerByVoice(['12', '13'], false), true);
  });
}
