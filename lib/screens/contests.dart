import 'dart:math';
import 'package:flutter/material.dart';
import '../content.dart';
import '../main.dart';
import '../store.dart';
import '../widgets.dart';
import 'games.dart';

List<Q> _mix(Child c, int n, int seed) {
  final subs = c.subjects.where((s) => s != 'religion' || app.religion).toList();
  final out = <Q>[];
  for (int i = 0; i < n; i++) {
    final s = subs[i % subs.length];
    out.addAll(app.drawQuestions(c, s, c.lvl(s), 1));
  }
  return out;
}

class ContestsScreen extends StatefulWidget {
  final Child child;
  const ContestsScreen({super.key, required this.child});
  @override
  State<ContestsScreen> createState() => _ContestsScreenState();
}

class _ContestsScreenState extends State<ContestsScreen> {
  String? result;

  String get season {
    final m = DateTime.now().month;
    if (m == 12 || m <= 2) return 'مسابقة الشتاء';
    if (m <= 5) return 'مسابقة الربيع';
    if (m <= 8) return 'مسابقة الصيف';
    return 'مسابقة الخريف';
  }

  Future<void> daily() async {
    final c = widget.child;
    if (c.dailyDone == dayKey()) return;
    final n = DateTime.now();
    final ok = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => QuizRunner(child: c, title: 'تحدي اليوم', subject: 'mix', questions: _mix(c, 6, n.year * 1000 + n.month * 40 + n.day + c.id.hashCode))));
    if (ok != null) {
      c.dailyDone = dayKey();
      app.addPoints(c, 20 + ok * 5);
      app.giveBadge(c, 'daily');
      setState(() => result = 'أنهيت تحدي اليوم! أجبت $ok من 6');
    }
  }

  Future<void> vsLoli() async {
    final c = widget.child;
    final total = 8;
    final ok = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => QuizRunner(child: c, title: 'تحدّي لولي', subject: 'mix', questions: _mix(c, total, DateTime.now().millisecondsSinceEpoch))));
    if (ok == null) return;
    final r = Random();
    final loli = (total * (0.35 + 0.1 * c.avgLevel)).round() + r.nextInt(2);
    final won = ok > loli;
    if (won) {
      app.giveBadge(c, 'beatloli');
      app.addPoints(c, 30);
      Audio.i.sfx('win');
    }
    app.changed();
    setState(() => result = won ? '🎉 فزت! أنت $ok ولولي $loli' : (ok == loli ? '🤝 تعادلنا! أنت $ok ولولي $loli' : 'لولي فازت هذه المرة ($loli مقابل $ok). حاول مرة أخرى!'));
  }

  Future<void> seasonal() async {
    final c = widget.child;
    final ok = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => QuizRunner(child: c, title: season, subject: 'mix', questions: _mix(c, 10, DateTime.now().month * 77))));
    if (ok == null) return;
    if (ok >= 8) {
      app.giveBadge(c, 'season');
      app.addPoints(c, 50);
    }
    setState(() => result = ok >= 8 ? '🏆 أنت بطل $season!' : 'أجبت $ok من 10. تحتاج 8 لتنال الشارة.');
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.child;
    final dailyDone = c.dailyDone == dayKey();
    return Scaffold(
      appBar: AppBar(title: const Text('المسابقات')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: Bee(size: 110, bow: c.gender == 'f')),
        if (result != null) Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)), child: Text(result!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        SizedBox(height: 90, child: BigBtn(dailyDone ? 'تحدي اليوم (تم ✅)' : 'تحدي اليوم', emoji: '📅', color: dailyDone ? Colors.grey : kGreen, onTap: dailyDone ? null : daily)),
        const SizedBox(height: 12),
        SizedBox(height: 90, child: BigBtn('تحدّي لولي النحلة', emoji: '🐝', color: kPink, onTap: vsLoli)),
        const SizedBox(height: 12),
        SizedBox(height: 90, child: BigBtn(season, emoji: '🏆', color: kPurple, onTap: seasonal)),
        const SizedBox(height: 16),
        const Text('تنافس مع نفسك ومع لولي فقط. لا توجد قوائم متصدرين ولا محادثات. الجوائز المالية غير مفعّلة حالياً، والمكافآت نقاط وشارات.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Colors.black54)),
      ]),
    );
  }
}
