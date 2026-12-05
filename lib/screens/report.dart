import 'package:flutter/material.dart';
import '../content.dart';
import '../main.dart';
import '../store.dart';
import '../widgets.dart';

/// Weekly parent report: what this child did in the last 7 days, computed locally on the device.
class WeeklyReportScreen extends StatelessWidget {
  final Child child;
  const WeeklyReportScreen({super.key, required this.child});

  List<MapEntry<String, int>> _week() {
    final out = <MapEntry<String, int>>[];
    final now = DateTime.now();
    for (var i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final k = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      out.add(MapEntry(k, child.pointsByDay[k] ?? 0));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final week = _week();
    final weekPoints = week.fold<int>(0, (a, e) => a + e.value);
    final maxDay = week.fold<int>(1, (a, e) => e.value > a ? e.value : a);
    final ans = child.totalAns.values.fold(0, (a, b) => a + b);
    final ok = child.totalOk.values.fold(0, (a, b) => a + b);
    final acc = ans == 0 ? 0 : (100 * ok / ans).round();
    const dayNames = ['إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'];
    return Scaffold(
      appBar: AppBar(title: Text('التقرير الأسبوعي - ${child.name}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('النقاط في آخر ٧ أيام', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 12),
              SizedBox(
                height: 128,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (final e in week)
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text('${e.value}', style: const TextStyle(fontSize: 12)),
                        const SizedBox(height: 4),
                        Container(
                          height: 72.0 * e.value / maxDay,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(6)),
                        ),
                        const SizedBox(height: 4),
                        Text(dayNames[(DateTime.parse(e.key).weekday - 1) % 7], style: const TextStyle(fontSize: 11)),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 8),
              Text('المجموع: $weekPoints نقطة هذا الأسبوع'),
            ]),
          ),
        ),
        Card(
          child: Column(children: [
            ListTile(leading: const Text('🔥', style: TextStyle(fontSize: 26)), title: const Text('سلسلة الأيام'), trailing: Text('${child.streak} يوم')),
            ListTile(leading: const Text('🎯', style: TextStyle(fontSize: 26)), title: const Text('دقة الإجابات (كل الوقت)'), trailing: Text('$acc% ($ok/$ans)')),
            ListTile(leading: const Text('📖', style: TextStyle(fontSize: 26)), title: const Text('قصص مقروءة'), trailing: Text('${child.storiesRead.length}')),
            ListTile(leading: const Text('🏅', style: TextStyle(fontSize: 26)), title: const Text('الأوسمة والملصقات'), trailing: Text('${child.badges.length + child.stickers.length}')),
          ]),
        ),
        Card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.fromLTRB(14, 14, 14, 0), child: Text('مستوى المواد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
            for (final s in child.subjects.where((s) => subjectNames.containsKey(s) && (s != 'religion' || app.religion)))
              ListTile(
                dense: true,
                leading: Text(subjectEmoji[s]!, style: const TextStyle(fontSize: 22)),
                title: Text(subjectNames[s]!),
                trailing: Text('المستوى ${child.lvl(s)}'),
              ),
          ]),
        ),
        FutureBuilder<List<QuranChapter>>(
          future: loadQuran(),
          builder: (context, snap) {
            final chapters = snap.data ?? const <QuranChapter>[];
            if (chapters.isEmpty || child.quranSurahs.isEmpty) return const SizedBox.shrink();
            final done = app.quranPlanDone(child, chapters);
            final total = app.quranPlanTotal(child, chapters);
            return Card(
              child: ListTile(
                leading: const Text('🕌', style: TextStyle(fontSize: 26)),
                title: const Text('حفظ القرآن'),
                subtitle: total > 0 ? LinearProgressIndicator(value: done / total, minHeight: 8) : null,
                trailing: Text('$done/$total آية'),
              ),
            );
          },
        ),
        const Padding(
          padding: EdgeInsets.all(10),
          child: Text('يُحسب هذا التقرير محلياً على الجهاز ولا يُرسل إلى أي مكان.', style: TextStyle(fontSize: 12, color: Colors.grey)),
        ),
      ]),
    );
  }
}
