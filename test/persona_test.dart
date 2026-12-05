import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:loli_world/main.dart';
import 'package:loli_world/persona.dart';
import 'package:flutter/material.dart';
import 'package:loli_world/content.dart';
import 'package:loli_world/screens/parent.dart';
import 'package:loli_world/screens/games.dart';
import 'package:loli_world/store.dart';
import 'package:loli_world/packs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Packs.loadBundled();
  });
  test('personalize: name and gender forms', () {
    const t = '{قال|قالت} {n}: أنا {جائع|جائعة}';
    expect(personalize(t, name: 'سامي', female: false), 'قال سامي: أنا جائع');
    expect(personalize(t, name: 'ليلى', female: true), 'قالت ليلى: أنا جائعة');
    expect(personalize('كان{|ت} {n}', name: 'ليلى', female: true), 'كانت ليلى');
    expect(personalize('كان{|ت} {n}', name: 'سامي', female: false), 'كان سامي');
    expect(personalize('بلا رموز'), 'بلا رموز');
  });

  test('stories use the current child name and no raw tokens remain', () {
    Persona.use('ليلى', 'f');
    for (final s in stories) {
      expect(s.title.contains('{'), false, reason: s.id);
      for (final p in s.pages) {
        expect(p.text.contains('{'), false, reason: s.id);
        expect(p.text.contains('خالد'), false, reason: '${s.id} still says خالد for another child');
      }
    }
    expect(stories.firstWhere((s) => s.id == 's2').title, startsWith('ليلى'));
    Persona.use('خالد', 'm');
    expect(stories.firstWhere((s) => s.id == 's2').title, startsWith('خالد'));
  });

  test('update keeps data: old v1 save (no version) loads with progress, badges, points', () async {
    final old = jsonEncode({
      'email': 'a@b.c', 'passHash': 'x', 'pinHash': 'y', 'consent': true, 'religion': false, 'loggedIn': true, 'support': [],
      'children': [
        {'id': 'c1', 'name': 'خالد', 'gender': 'm', 'birth': '2021-01-01T00:00:00.000', 'points': 42, 'badges': ['star1'], 'level': {'math': 2}, 'storiesRead': ['s1'], 'played': {'g_mem': 3}}
      ]
    });
    SharedPreferences.setMockInitialValues({'state': old});
    await app.load();
    expect(app.children.length, 1);
    expect(app.children.first.points, 42);
    expect(app.children.first.badges, ['star1']);
    expect(app.children.first.level['math'], 2);
    expect(app.children.first.storiesRead, ['s1']);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('state_backup_v1'), old, reason: 'untouched backup of the old data');
    await app.save();
    expect(jsonDecode(p.getString('state')!)['v'], 3);
  });

  test('unreadable save is never overwritten', () async {
    SharedPreferences.setMockInitialValues({'state': '{"children":[{"id":1'});
    await app.load();
    app.email = 'new@x.y';
    await app.save();
    final p = await SharedPreferences.getInstance();
    expect(p.getString('state'), '{"children":[{"id":1');
    expect(p.getString('state_unreadable'), '{"children":[{"id":1');
  });

  testWidgets('owner mode: content tab lists stories and a switch hides one', (t) async {
    SharedPreferences.setMockInitialValues({});
    await app.load();
    app.hiddenStories.clear();
    await t.binding.setSurfaceSize(const Size(500, 4000));
    await t.pumpWidget(const MaterialApp(home: ParentDashboard()));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.widgetWithText(Tab, 'المحتوى'));
    await t.pumpAndSettle();
    expect(find.textContaining('تحديث المحتوى الآن'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsWidgets);
    final before = app.visibleStories.length;
    await t.tap(find.descendant(of: find.byType(SwitchListTile).at(1), matching: find.byType(Switch)));
    await t.pump();
    expect(app.hiddenStories.length, 1);
    expect(app.visibleStories.length, before - 1);
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
    final p = await SharedPreferences.getInstance();
    expect((jsonDecode(p.getString('state')!)['hidden'] as List).length, 1);
    app.hiddenStories.clear();
  });

  testWidgets('every game has a restart button that sets the level back to 1 and keeps points', (t) async {
    SharedPreferences.setMockInitialValues({});
    await app.load();
    await t.binding.setSurfaceSize(const Size(500, 900));
    for (final g in games) {
      final ch = Child(id: 'c1', name: 'خالد', gender: 'm', birth: DateTime(2021, 1, 1));
      ch.points = 77;
      ch.level[g.subject] = 3;
      ch.recent[g.subject] = [1, 1, 1];
      await t.pumpWidget(MaterialApp(home: Builder(builder: (ctx) => Scaffold(body: TextButton(onPressed: () => openGame(ctx, ch, g), child: const Text('go'))))));
      await t.tap(find.text('go')); await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey('restart-game')), findsOneWidget, reason: g.id);
      await t.tap(find.byKey(const ValueKey('restart-game')));
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.text('أيوه، من الأول'));
      await t.pump(const Duration(milliseconds: 500));
      expect(ch.lvl(g.subject), 1, reason: g.id);
      expect(ch.points, greaterThanOrEqualTo(77), reason: g.id);
      expect(find.byKey(const ValueKey('restart-game')), findsOneWidget, reason: g.id);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('voice switch fails closed without native on-device support', (t) async {
    SharedPreferences.setMockInitialValues({});
    await app.load();
    app.voiceAnswers = true; // even a stale saved "on" must not show as on
    await t.binding.setSurfaceSize(const Size(500, 4000));
    await t.pumpWidget(const MaterialApp(home: ParentDashboard()));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.widgetWithText(Tab, 'المحتوى'));
    await t.pumpAndSettle();
    final sw = t.widget<SwitchListTile>(find.byKey(const ValueKey('voice-switch')));
    expect(sw.onChanged, isNull);
    expect(sw.value, false);
    app.voiceAnswers = false;
  });
}
