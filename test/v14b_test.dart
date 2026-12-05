import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:loli_world/main.dart';
import 'package:loli_world/store.dart';
import 'package:loli_world/content.dart';
import 'package:loli_world/packs.dart';
import 'package:loli_world/spoken.dart';
import 'package:loli_world/screens/quran.dart';
import 'package:loli_world/screens/report.dart';

Child kid() => Child(id: 'c1', name: 'خالد', gender: 'm', birth: DateTime.now().subtract(const Duration(days: 365 * 5)));

Future<void> mount(WidgetTester t, Widget w) async {
  SharedPreferences.setMockInitialValues({});
  await t.binding.setSurfaceSize(const Size(500, 1200));
  await t.pumpWidget(MaterialApp(key: UniqueKey(), home: w));
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  test('season window: active inside, at edges, inactive outside', () {
    final cfg = {
      'seasons': [
        {'id': 'ramadan', 'title': 'رمضان كريم', 'emoji': '🌙', 'start': '2027-02-08', 'end': '2027-03-09'},
        {'id': 'eid', 'title': 'عيد الفطر', 'emoji': '🎉', 'start': '2027-03-10', 'end': '2027-03-13'},
      ]
    };
    expect(currentSeason(cfg, DateTime(2027, 2, 8))?.id, 'ramadan');
    expect(currentSeason(cfg, DateTime(2027, 2, 20))?.id, 'ramadan');
    expect(currentSeason(cfg, DateTime(2027, 3, 9))?.id, 'ramadan');
    expect(currentSeason(cfg, DateTime(2027, 3, 10))?.id, 'eid');
    expect(currentSeason(cfg, DateTime(2027, 2, 7)), isNull);
    expect(currentSeason(cfg, DateTime(2027, 3, 14)), isNull);
    expect(currentSeason(null, DateTime(2027, 2, 20)), isNull);
  });

  test('visibleStories includes season stories only during their season', () {
    final c = kid();
    app.children = [c];
    Packs.season = {
      'seasons': [
        {'id': 'ramadan', 'title': 'رمضان كريم', 'emoji': '🌙', 'start': '2027-02-08', 'end': '2027-03-09'},
      ]
    };
    final now = DateTime.now();
    final inRamadan = !now.isBefore(DateTime(2027, 2, 8)) && !now.isAfter(DateTime(2027, 3, 10));
    final hasRm = app.visibleStories.any((s) => s.id == 'rm1');
    expect(hasRm, inRamadan);
    // a past season never shows
    Packs.season = {
      'seasons': [
        {'id': 'ramadan', 'title': 'رمضان', 'emoji': '🌙', 'start': '2020-01-01', 'end': '2020-02-01'},
      ]
    };
    expect(app.visibleStories.any((s) => s.id == 'rm1'), false);
    // calm stories always show
    expect(app.visibleStories.any((s) => s.id == 'c1'), true);
  });

  test('quran tracker: plan, verse marks, surah and plan completion, points once', () {
    final c = kid();
    const ch = QuranChapter(112, 'الإخلاص', ['قُلْ هُوَ ٱللَّهُ أَحَدٌ', 'ٱللَّهُ ٱلصَّمَدُ', 'لَمْ يَلِدْ وَلَمْ يُولَدْ', 'وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ']);
    app.setQuranPlan(c, [112], 'لعبة جديدة');
    expect(c.quranSurahs, [112]);
    expect(c.quranPrize, 'لعبة جديدة');
    final before = c.points;
    expect(app.toggleQuranVerse(c, ch, 1), 1);
    expect(app.quranMemCount(c, 112), 1);
    // unmark returns 0
    expect(app.toggleQuranVerse(c, ch, 1), 0);
    expect(app.quranMemCount(c, 112), 0);
    app.toggleQuranVerse(c, ch, 1);
    app.toggleQuranVerse(c, ch, 2);
    app.toggleQuranVerse(c, ch, 3);
    expect(app.toggleQuranVerse(c, ch, 4), 3); // surah done AND plan done (single-surah plan)
    expect(c.stickers, contains('quran_surah_112'));
    expect(c.stickers, contains('quran_all'));
    expect(c.points, before + 50);
    // re-marking a complete surah re-celebrates the surah but does not award points again
    expect(app.toggleQuranVerse(c, ch, 4), 0);
    expect(app.toggleQuranVerse(c, ch, 4), 2);
    expect(c.points, before + 50);
  });

  test('quran fields survive serialization', () {
    final c = kid();
    app.setQuranPlan(c, [1, 112, 114], 'نزهة');
    c.quranMem['112'] = [1, 2];
    final r = Child.fromJson(c.toJson());
    expect(r.quranSurahs, [1, 112, 114]);
    expect(r.quranPrize, 'نزهة');
    expect(r.quranMem['112'], [1, 2]);
  });

  test('v14b say-lines and season narration keys', () {
    final m = allSpoken();
    final keys = m.map((e) => e['key']).toSet();
    for (final t in [Say.quranIntro, Say.quranPraise, Say.quranSurahDone, Say.quranPlanDone, Say.ramadanGreet, Say.eidGreet]) {
      expect(keys.contains(spokenKey(t)), true, reason: t);
    }
    expect(seasonStories.length, 5);
    final expected = <String>{
      for (var i = 0; i < 6; i++) ...['rm1_$i', 'rm2_$i', 'rm3_$i', 'eid1_$i', 'eid2_$i'],
    };
    final got = <String>{};
    for (final s in seasonStories) {
      expect(s.tags.any((t) => t == 'ramadan' || t == 'eid'), true);
      for (final p in s.pages) {
        expect(p.audio, isNotNull);
        got.add(p.audio!);
      }
    }
    expect(got, expected);
  });

  testWidgets('child quran screen shows plan progress and opens a surah', (t) async {
    final c = kid();
    app.children = [c];
    app.currentId = c.id;
    app.religion = true;
    app.setQuranPlan(c, [112], null);
    await mount(t, ChildQuranScreen(child: c));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('الإخلاص'), findsWidgets);
    await t.tap(find.byType(ListTile).first);
    await t.pumpAndSettle();
    expect(find.textContaining('قُلْ هُوَ'), findsWidgets);
  });

  testWidgets('parent quran screen marks a verse memorized', (t) async {
    final c = kid();
    app.children = [c];
    app.currentId = c.id;
    app.religion = true;
    app.setQuranPlan(c, [112], null);
    await mount(t, ParentQuranScreen(child: c));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.textContaining('سورة الإخلاص').first);
    await t.pumpAndSettle();
    await t.ensureVisible(find.byType(CheckboxListTile).first);
    await t.pumpAndSettle();
    await t.tap(find.byType(CheckboxListTile).first);
    await t.pumpAndSettle();
    expect(app.quranMemCount(c, 112), 1);
  });

  testWidgets('weekly report renders points and subjects', (t) async {
    final c = kid();
    app.children = [c];
    app.currentId = c.id;
    c.pointsByDay[dayKey()] = 30;
    c.totalAns['math'] = 10;
    c.totalOk['math'] = 8;
    await mount(t, WeeklyReportScreen(child: c));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('30'), findsWidgets);
    expect(find.textContaining('80%'), findsWidgets);
    expect(find.textContaining('مستوى المواد'), findsOneWidget);
  });
}
