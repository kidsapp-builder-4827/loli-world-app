import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:loli_world/main.dart';
import 'package:loli_world/widgets.dart';
import 'package:loli_world/packs.dart';

Future<void> tapText(WidgetTester t, String s) async {
  final f = find.text(s);
  expect(f, findsWidgets, reason: 'missing "$s"');
  await t.ensureVisible(f.first);
  await t.tap(f.first);
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Packs.loadBundled();
  });
  testWidgets('full flow: signup, child, quiz, home, games', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.binding.setSurfaceSize(const Size(360, 640));
    await app.load();
    await t.pumpWidget(const LoliApp());
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('حساب ولي الأمر (1 من 2)'), findsOneWidget);
    // primary button visible without scrolling
    final btn = find.text('التالي');
    expect(btn, findsOneWidget);
    expect(t.getRect(btn).bottom <= 640, true);

    await t.enterText(find.byType(TextField).at(0), 'a@b.com');
    await t.enterText(find.byType(TextField).at(1), '123456');
    await tapText(t, 'التالي');
    expect(find.text('حساب ولي الأمر (2 من 2)'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '1234');
    // no consent -> error
    await tapText(t, 'إنشاء الحساب');
    expect(find.text('ضع علامة الموافقة أولاً'), findsOneWidget);
    await t.tap(find.byType(Checkbox));
    await t.pump(const Duration(milliseconds: 300));
    await tapText(t, 'إنشاء الحساب');
    await t.pump(const Duration(seconds: 1));

    expect(find.text('ملف طفل جديد'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'خالد');
    await tapText(t, 'اختر تاريخ الميلاد');
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.descendant(of: find.byType(Dialog), matching: find.byType(TextButton)).last);
    await t.pump(const Duration(milliseconds: 500));
    await tapText(t, 'التالي');
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('ماذا يحب'), findsOneWidget);
    await tapText(t, 'الحيوانات');
    await tapText(t, 'تم');
    await t.pump(const Duration(seconds: 1));

    expect(find.text('من سيلعب اليوم؟'), findsOneWidget);
    await tapText(t, 'خالد');
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('خالد'), findsWidgets);
    expect(find.text('الألعاب'), findsOneWidget);
    await tapText(t, 'الألعاب');
    await t.pump(const Duration(seconds: 1));
    // open the first game tile
    final noBack = <int>[];
    final n = find.byType(InkWell).evaluate().length;
    expect(n > 3, true);
    for (int i = 0; i < n; i++) {
      final tiles = find.byType(InkWell);
      if (i >= tiles.evaluate().length) break;
      await t.ensureVisible(tiles.at(i));
      await t.tap(tiles.at(i), warnIfMissed: false);
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull, reason: 'game tile $i');
      if (find.text('الألعاب').evaluate().isEmpty) {
        final hasBack = find.byType(BackButton).evaluate().isNotEmpty || find.byIcon(Icons.arrow_back).evaluate().isNotEmpty || find.byIcon(Icons.arrow_forward).evaluate().isNotEmpty || find.byIcon(Icons.close).evaluate().isNotEmpty || find.byType(CupertinoNavigationBarBackButton).evaluate().isNotEmpty;
        if (!hasBack) noBack.add(i);
        t.state<NavigatorState>(find.byType(Navigator).first).pop();
        await t.pump(const Duration(seconds: 1));
      }
    }
    expect(noBack, isEmpty, reason: 'screens without a back button');
  });

  testWidgets('big system font on a small phone: signup button still visible', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    await t.binding.setSurfaceSize(const Size(320, 568));
    await app.load();
    await t.pumpWidget(const LoliApp());
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(seconds: 1));
    final btn = find.byType(BigBtn);
    expect(btn.evaluate().length >= 1, true);
    expect(t.getRect(btn.first).bottom <= 568, true);
    expect(t.takeException(), isNull);
    addTearDown(t.platformDispatcher.clearAllTestValues);
  });
}
