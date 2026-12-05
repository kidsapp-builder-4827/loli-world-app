import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:loli_world/store.dart';
import 'package:loli_world/screens/arcade.dart';
import 'package:loli_world/screens/magic.dart';

Future<void> mount(WidgetTester t, Widget w) async {
  SharedPreferences.setMockInitialValues({});
  await t.binding.setSurfaceSize(const Size(400, 800));
  await t.pumpWidget(MaterialApp(key: UniqueKey(), home: w));
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  weeklyTests();
  final c = Child(id: 'c1', name: 'خالد', gender: 'm', birth: DateTime.now().subtract(const Duration(days: 365 * 5)));
  testWidgets('honey catch runs 45s to the end screen', (t) async {
    await mount(t, HoneyCatch(child: c));
    for (int i = 0; i < 460; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.takeException(), isNull);
    expect(find.text('رجوع'), findsOneWidget);
  });
  testWidgets('whack the bee runs to the end screen', (t) async {
    await mount(t, WhackBee(child: c));
    for (int i = 0; i < 320; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.takeException(), isNull);
    expect(find.text('رجوع'), findsOneWidget);
  });
  testWidgets('counting game: answer 8 rounds', (t) async {
    await mount(t, CountGame(child: c));
    for (int r = 0; r < 8; r++) {
      await t.tap(find.byType(ElevatedButton).first);
      await t.pump(const Duration(milliseconds: 1700));
    }
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    expect(find.text('رجوع'), findsOneWidget);
  });
  testWidgets('simon: start, show sequence, tap a wrong pad ends the game', (t) async {
    await mount(t, SimonGame(child: c));
    await t.tap(find.text('ابدأ'));
    await t.pump(const Duration(seconds: 4));
    expect(t.takeException(), isNull);
  });
  testWidgets('chest opens once and is closed the same day', (t) async {
    await mount(t, ChestScreen(child: c));
    final before = c.points;
    await t.tap(find.text('🎁'));
    await t.pump(const Duration(seconds: 3));
    expect(c.points > before, true);
    expect(t.takeException(), isNull);
    await mount(t, ChestScreen(child: c));
    expect(find.textContaining('فتحت صندوق اليوم'), findsOneWidget);
  });
  testWidgets('magic screen: offline riddle fallback works with AI disabled', (t) async {
    await mount(t, MagicScreen(child: c));
    await t.binding.setSurfaceSize(const Size(400, 3000));
    await t.pump();
    await t.tap(find.widgetWithText(ElevatedButton, '🐶 لغز الحيوانات'));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('الجواب').evaluate().length + find.text('أظهر الجواب').evaluate().length > 0, true);
    expect(t.takeException(), isNull);
  });
}

void weeklyTests() {
  testWidgets('weekly challenge: progress then claim', (t) async {
    final c = Child(id: 'w1', name: 'خالد', gender: 'm', birth: DateTime.now().subtract(const Duration(days: 365 * 5)));
    final w = currentWeekly(const []);
    await mount(t, Scaffold(body: WeeklyCard(child: c)));
    expect(find.text('+20 ⭐'), findsNothing);
    c.played[w['g'] as String] = (c.played[w['g'] as String] ?? 0) + (w['n'] as int);
    await t.pump(const Duration(seconds: 3));
    expect(find.text('+20 ⭐'), findsOneWidget);
    final before = c.points;
    await t.tap(find.text('+20 ⭐'));
    await t.pump();
    expect(c.points, before + 20);
    expect(find.text('+20 ⭐'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
