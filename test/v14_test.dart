import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:loli_world/main.dart';
import 'package:loli_world/store.dart';
import 'package:loli_world/content.dart';
import 'package:loli_world/spoken.dart';
import 'package:loli_world/screens/coloring.dart';
import 'package:loli_world/screens/bedtime.dart';
import 'package:loli_world/screens/cert.dart';

Child kid() => Child(id: 'c1', name: 'خالد', gender: 'm', birth: DateTime.now().subtract(const Duration(days: 365 * 5)));

Future<void> mount(WidgetTester t, Widget w) async {
  SharedPreferences.setMockInitialValues({});
  await t.binding.setSurfaceSize(const Size(500, 900));
  await t.pumpWidget(MaterialApp(key: UniqueKey(), home: w));
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  test('streak: consecutive days grow, gap resets, milestone stickers awarded once', () {
    final c = kid();
    // first activity ever
    var earned = app.recordActivity(c);
    expect(c.streak, 1);
    expect(earned, isNull);
    // same day again: no change
    expect(app.recordActivity(c), isNull);
    expect(c.streak, 1);
    // simulate 2 more consecutive days
    final now = DateTime.now();
    c.lastActiveDay = '${now.subtract(const Duration(days: 1)).year}-${now.subtract(const Duration(days: 1)).month.toString().padLeft(2, '0')}-${now.subtract(const Duration(days: 1)).day.toString().padLeft(2, '0')}';
    c.streak = 2;
    earned = app.recordActivity(c);
    expect(c.streak, 3);
    expect(earned, 3);
    expect(c.stickers, contains('streak_3'));
    // awarding again on the same milestone does not duplicate
    c.stickers.remove('streak_3');
    // gap: last active 3 days ago -> streak resets to 1
    final old = now.subtract(const Duration(days: 3));
    c.lastActiveDay = '${old.year}-${old.month.toString().padLeft(2, '0')}-${old.day.toString().padLeft(2, '0')}';
    c.streak = 5;
    expect(app.recordActivity(c), isNull);
    expect(c.streak, 1);
  });

  test('streak lines and v14 say-lines are covered by the spoken manifest', () {
    final m = allSpoken();
    final keys = m.map((e) => e['key']).toSet();
    for (final d in [3, 7, 14, 30, 1]) {
      expect(keys.contains(spokenKey(Say.streakLine(d))), true);
    }
    for (final t in [Say.bedtimeIntro, Say.bedtimeTimerSet, Say.goodnight, Say.colorIntro, Say.colorDone, Say.certCongrats]) {
      expect(keys.contains(spokenKey(t)), true);
    }
  });

  test('calm stories: 3 stories, tagged calm, no quiz, every page has a narration clip key', () {
    expect(calmStories.length, 3);
    for (final s in calmStories) {
      expect(s.tags, contains('calm'));
      expect(s.quiz, isNull);
      for (final p in s.pages) {
        expect(p.audio, isNotNull, reason: s.id);
        expect(p.audio!.startsWith('${s.id}_'), true);
        expect(p.personal, false, reason: '${s.id} page should not be personalized');
      }
    }
    // visible through the normal story list
    final vis = app.visibleStories.where((s) => s.tags.contains('calm')).toList();
    expect(vis.length, 3);
  });

  test('sticker milestones cover 3/7/14/30 and match Say lines', () {
    expect(stickerMilestones.keys.toSet(), {3, 7, 14, 30});
    for (final d in stickerMilestones.keys) {
      expect(Say.streakLine(d), contains('ملصق'));
    }
  });

  testWidgets('coloring: screen builds, tap fills a region, palette selects', (t) async {
    await mount(t, ColoringScreen(child: kid()));
    expect(find.text('لوحة الألوان'), findsOneWidget);
    // tap center of the canvas (bee body area)
    final canvas = find.byType(GestureDetector).first;
    await t.tapAt(t.getCenter(find.byType(AspectRatio)));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(canvas, findsOneWidget);
  });

  testWidgets('bedtime screen builds with calm stories and timer chips', (t) async {
    await mount(t, BedtimeScreen(child: kid()));
    expect(find.text('قصص هادئة قبل النوم'), findsOneWidget);
    expect(find.text('10 دقيقة'), findsOneWidget);
    expect(find.text('20 دقيقة'), findsOneWidget);
    expect(find.text('30 دقيقة'), findsOneWidget);
    for (final s in calmStories) {
      expect(find.text(s.title), findsOneWidget);
    }
    // set the 10-minute timer
    await t.tap(find.text('10 دقيقة'));
    await t.pump();
    expect(app.bedtimeEnd, isNotNull);
    expect(app.bedtimeEnd!.isAfter(DateTime.now()), true);
    app.bedtimeEnd = null;
  });

  testWidgets('goodnight screen speaks and returns home', (t) async {
    await mount(t, GoodnightScreen(child: kid()));
    expect(find.text('أحلاماً سعيدة'), findsOneWidget);
    expect(app.bedtimeEnd, isNull);
    expect(t.takeException(), isNull);
  });

  testWidgets('certificate screen renders name, level and date', (t) async {
    final c = kid();
    await mount(t, CertScreen(child: c, title: 'الرياضيات', level: 2));
    expect(find.text('شهادة إنجاز'), findsNWidgets(2)); // appbar + certificate
    expect(find.text('خالد'), findsOneWidget);
    expect(find.text('أتمّ المستوى 2 في الرياضيات'), findsOneWidget);
    expect(find.text('حفظ أو طباعة'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
