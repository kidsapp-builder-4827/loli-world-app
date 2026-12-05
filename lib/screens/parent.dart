import 'package:flutter/material.dart';
import '../main.dart';
import '../store.dart';
import '../widgets.dart';
import 'auth.dart';
import 'legal.dart';
import 'cert.dart';
import 'quran.dart';
import 'report.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../content.dart';
import '../packs.dart';
import '../voice.dart';

class ParentPinGate extends StatefulWidget {
  const ParentPinGate({super.key});
  @override
  State<ParentPinGate> createState() => _ParentPinGateState();
}

class _ParentPinGateState extends State<ParentPinGate> {
  final pin = TextEditingController();
  String? err;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قسم ولي الأمر')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Text('🔒', style: TextStyle(fontSize: 60)),
          const Text('اكتب الرمز السري (4 أرقام)', style: TextStyle(fontSize: 20)),
          const SizedBox(height: 10),
          TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, maxLength: 4, textAlign: TextAlign.center, style: const TextStyle(fontSize: 30), decoration: const InputDecoration(border: OutlineInputBorder(), filled: true, fillColor: Colors.white)),
          if (err != null) Text(err!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 10),
          BigBtn('دخول', onTap: () {
            if (app.checkPin(pin.text)) {
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ParentDashboard()));
            } else {
              setState(() => err = 'الرمز غير صحيح');
            }
          }),
        ]),
      ),
    );
  }
}

class ParentDashboard extends StatelessWidget {
  const ParentDashboard({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('لوحة ولي الأمر'),
            bottom: const TabBar(tabs: [Tab(text: 'التقارير'), Tab(text: 'التحكم'), Tab(text: 'المحتوى'), Tab(text: 'الحساب')]),
          ),
          body: TabBarView(children: [
            _Reports(),
            _Controls(),
            _Content(),
            _Account(),
          ]),
        ),
      ),
    );
  }
}

String _fmt(int secs) => secs >= 60 ? '${secs ~/ 60} دقيقة' : '$secs ثانية';

class _Reports extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (app.children.isEmpty) return const Center(child: Text('أضف طفلاً من تبويب التحكم'));
    return ListView(padding: const EdgeInsets.all(12), children: [
      for (final c in app.children) _ChildReport(c),
    ]);
  }
}

class _ChildReport extends StatelessWidget {
  final Child c;
  const _ChildReport(this.c);
  @override
  Widget build(BuildContext context) {
    final week = List.generate(7, (i) => dayKey(DateTime.now().subtract(Duration(days: i))));
    final weekSecs = week.fold<int>(0, (a, d) => a + (c.usage[d] ?? 0));
    final weekPts = week.fold<int>(0, (a, d) => a + (c.pointsByDay[d] ?? 0));
    final subs = subjectNames.keys.where((s) => (c.totalAns[s] ?? 0) > 0).toList();
    double acc(String s) => (c.totalOk[s] ?? 0) / (c.totalAns[s] ?? 1);
    final sorted = List<String>.from(subs)..sort((a, b) => acc(b).compareTo(acc(a)));
    final strong = sorted.where((s) => (c.totalAns[s] ?? 0) >= 5 && acc(s) >= 0.7).take(2).toList();
    final weak = sorted.reversed.where((s) => (c.totalAns[s] ?? 0) >= 5 && acc(s) < 0.6).take(2).toList();
    final flagged = c.chatLog.where((m) => m['flag'] == true).toList();
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${c.gender == 'f' ? '👧' : '👦'} ${c.name} (${c.age} سنوات)', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text('المرحلة الحالية: ${c.band == 1 ? 'لولي الصغير (3-5)' : 'لولي المستكشف (6-8)'}${c.promotedEarly ? ' - انتقل مبكراً بسبب مستواه' : ''}'),
          if (c.overAge) Container(margin: const EdgeInsets.only(top: 6), padding: const EdgeInsets.all(8), color: Colors.orange.shade100, child: const Text('تنبيه: الطفل تجاوز الفئة العمرية المستهدفة (3-8 سنوات).')),
          const Divider(),
          Text('استخدام اليوم: ${_fmt(app.usedToday(c))}'),
          Text('استخدام آخر 7 أيام: ${_fmt(weekSecs)}'),
          Text('النقاط الإجمالية: ${c.points}  (هذا الأسبوع: $weekPts)'),
          Text('قصص مقروءة: ${c.storiesRead.length}   |   شارات: ${c.badges.length}'),
          Text('السلسلة اليومية: 🔥 ${c.streak} يوم متتالٍ   |   ملصقات: ${c.stickers.length}'),
          const SizedBox(height: 6),
          const Text('المواد والمستويات', style: TextStyle(fontWeight: FontWeight.bold)),
          for (final s in subjectNames.keys.where((s) => s != 'religion' || app.religion))
            Text('${subjectEmoji[s]} ${subjectNames[s]}: مستوى ${c.lvl(s)}/3، إجابات ${c.totalAns[s] ?? 0}${(c.totalAns[s] ?? 0) > 0 ? '، دقة ${(acc(s) * 100).round()}%' : ''}'),
          const SizedBox(height: 6),
          Row(children: [
            const Text('الشهادات: ', style: TextStyle(fontWeight: FontWeight.bold)),
            for (final s in subjectNames.keys.where((s) => s != 'religion' || app.religion))
              if (c.lvl(s) >= 2)
                IconButton(
                  icon: Text('${subjectEmoji[s]}🎓', style: const TextStyle(fontSize: 20)),
                  tooltip: 'شهادة ${subjectNames[s]} مستوى ${c.lvl(s)}',
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CertScreen(child: c, title: subjectNames[s]!, level: c.lvl(s)))),
                ),
          ]),
          const SizedBox(height: 6),
          Text('اهتماماته: ${app.topInterests(c, 4).map((k) => interestList[k]?[0] ?? k).join('، ').isEmpty ? 'لم تظهر بعد' : app.topInterests(c, 4).map((k) => interestList[k]?[0] ?? k).join('، ')}'),
          Text('نقاط القوة: ${strong.isEmpty ? 'تحتاج بيانات أكثر' : strong.map((s) => subjectNames[s]).join('، ')}'),
          Text('يحتاج مراجعة: ${weak.isEmpty ? 'لا شيء حالياً' : weak.map((s) => subjectNames[s]).join('، ')}'),
          const Divider(),
          Text('محادثات لولي (${c.chatLog.length})${flagged.isNotEmpty ? ' - عبارات مقلقة: ${flagged.length}' : ''}', style: TextStyle(fontWeight: FontWeight.bold, color: flagged.isNotEmpty ? Colors.red : null)),
          for (final m in c.chatLog.reversed.take(8)) Text('${m['flag'] == true ? '⚠️ ' : '• '}${m['msg']}', style: TextStyle(color: m['flag'] == true ? Colors.red : null)),
        ]),
      ),
    );
  }
}

class _Controls extends StatefulWidget {
  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  Future<void> pickTime(Child c, bool start) async {
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 21, minute: 0));
    if (t == null) return;
    final s = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    if (start) {
      c.lockStart = s;
      c.lockEnd ??= '07:00';
    } else {
      c.lockEnd = s;
      c.lockStart ??= '21:00';
    }
    app.changed();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(12), children: [
      SwitchListTile(
        title: const Text('تفعيل القسم الديني'),
        subtitle: const Text('قصص وأسئلة القيم الدينية (اختياري)'),
        value: app.religion,
        onChanged: (v) {
          app.religion = v;
          for (final c in app.children) {
            if (v && !c.subjects.contains('religion')) c.subjects.add('religion');
            if (!v) c.subjects.remove('religion');
          }
          app.changed();
        },
      ),
      for (final c in app.children)
        Card(
          child: ExpansionTile(
            title: Text('${c.gender == 'f' ? '👧' : '👦'} ${c.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            children: [
              SwitchListTile(
                title: const Text('حد يومي للاستخدام'),
                subtitle: Text(c.limitMinutes == null ? 'غير مفعّل' : '${c.limitMinutes} دقيقة في اليوم'),
                value: c.limitMinutes != null,
                onChanged: (v) {
                  c.limitMinutes = v ? 30 : null;
                  app.changed();
                },
              ),
              if (c.limitMinutes != null)
                Slider(value: c.limitMinutes!.toDouble(), min: 10, max: 120, divisions: 22, label: '${c.limitMinutes}', onChanged: (v) {
                  c.limitMinutes = v.round();
                  app.changed();
                }),
              SwitchListTile(
                title: const Text('أوقات قفل التطبيق (النوم/المذاكرة)'),
                subtitle: Text(c.lockStart == null ? 'غير مفعّل' : 'من ${c.lockStart} إلى ${c.lockEnd}'),
                value: c.lockStart != null,
                onChanged: (v) {
                  if (v) {
                    c.lockStart = '21:00';
                    c.lockEnd = '07:00';
                  } else {
                    c.lockStart = null;
                    c.lockEnd = null;
                  }
                  app.changed();
                },
              ),
              if (c.lockStart != null)
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  OutlinedButton(onPressed: () => pickTime(c, true), child: Text('بداية القفل ${c.lockStart}')),
                  OutlinedButton(onPressed: () => pickTime(c, false), child: Text('نهاية القفل ${c.lockEnd}')),
                ]),
              SwitchListTile(title: const Text('السماح باستخدام الرفيق لولي'), value: c.companionOn, onChanged: (v) {
                c.companionOn = v;
                app.changed();
              }),
              ListTile(
                leading: const Text('📊', style: TextStyle(fontSize: 24)),
                title: const Text('التقرير الأسبوعي'),
                subtitle: const Text('النقاط والدقة والمستويات في آخر ٧ أيام'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WeeklyReportScreen(child: c))),
              ),
              if (app.religion)
                ListTile(
                  leading: const Text('🕌', style: TextStyle(fontSize: 24)),
                  title: const Text('حفظ القرآن'),
                  subtitle: const Text('اختيار السور، تحديد الجائزة، وتأشير الآيات المحفوظة'),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ParentQuranScreen(child: c))),
                ),
              const Padding(padding: EdgeInsets.all(8), child: Align(alignment: Alignment.centerRight, child: Text('المواد المسموحة:', style: TextStyle(fontWeight: FontWeight.bold)))),
              Wrap(spacing: 6, children: [
                for (final s in subjectNames.keys.where((s) => s != 'religion' || app.religion))
                  FilterChip(
                    label: Text('${subjectEmoji[s]} ${subjectNames[s]}'),
                    selected: c.subjects.contains(s),
                    onSelected: (v) {
                      v ? c.subjects.add(s) : c.subjects.remove(s);
                      if (c.subjects.isEmpty) c.subjects.add('arabic');
                      app.changed();
                    },
                  ),
              ]),
              TextButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text('حذف ${c.name}؟'),
                    content: const Text('سيتم حذف الملف وكل بياناته نهائياً.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                      TextButton(onPressed: () { app.deleteChild(c); Navigator.pop(ctx); }, child: const Text('حذف', style: TextStyle(color: Colors.red))),
                    ],
                  ),
                ),
                icon: const Icon(Icons.delete, color: Colors.red),
                label: const Text('حذف الملف وكل بياناته', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ),
      const SizedBox(height: 8),
      BigBtn('إضافة طفل', emoji: '➕', color: kGreen, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddChildScreen()))),
    ]);
  }
}

class _Account extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(12), children: [
      ListTile(leading: const Icon(Icons.email), title: Text(app.email ?? '')),
      ListTile(leading: const Icon(Icons.privacy_tip), title: const Text('سياسة الخصوصية'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LegalScreen(privacy: true)))),
      ListTile(leading: const Icon(Icons.description), title: const Text('شروط الاستخدام'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LegalScreen(privacy: false)))),
      ListTile(leading: const Icon(Icons.support_agent), title: const Text('تواصل معنا'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()))),
      ListTile(leading: const Icon(Icons.workspace_premium), title: const Text('الخطط والاشتراكات'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlansScreen()))),
      ListTile(
        leading: const Icon(Icons.logout),
        title: const Text('تسجيل الخروج'),
        onTap: () {
          app.logout();
          Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AuthScreen()), (r) => false);
        },
      ),
    ]);
  }
}

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final t = TextEditingController();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تواصل معنا')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          const Text('اكتب رسالتك. في هذه النسخة تُحفظ الرسالة على جهازك، وسيبدأ إرسالها للمالك بعد ربط الخدمة السحابية.', style: TextStyle(fontSize: 14)),
          const SizedBox(height: 10),
          TextField(controller: t, maxLines: 5, decoration: const InputDecoration(border: OutlineInputBorder(), filled: true, fillColor: Colors.white)),
          const SizedBox(height: 10),
          BigBtn('حفظ الرسالة', onTap: () {
            if (t.text.trim().isEmpty) return;
            app.support.add({'t': DateTime.now().toIso8601String(), 'msg': t.text.trim()});
            app.changed();
            t.clear();
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ الرسالة')));
          }),
          Text('رسائل محفوظة: ${app.support.length}'),
        ]),
      ),
    );
  }
}

class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget plan(String n, String price, List<String> f, Color col, bool current) => Card(
          color: col,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$n  $price', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              for (final x in f) Text('• $x'),
              const SizedBox(height: 6),
              Text(current ? 'خطتك الحالية' : 'الاشتراك غير متاح قبل ربط Google Play Billing', style: const TextStyle(fontWeight: FontWeight.bold)),
            ]),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('الخطط')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        plan('مجانية', '0', ['قصص وألعاب', 'مسابقات', 'رفيق لولي (15 رسالة يومياً)'], Colors.green.shade100, true),
        plan('Premium', '3 دولار شهرياً', ['كل المحتوى', 'بدون إعلانات', 'رفيق كامل', 'تقارير مفصلة'], Colors.amber.shade100, false),
        plan('Family', '5 دولار شهرياً', ['Premium لعدة أطفال', 'تنزيل المحتوى للعمل دون إنترنت'], Colors.blue.shade100, false),
      ]),
    );
  }
}

/// Owner mode: what content the app has, refresh it, and switch stories on or off.
class _Content extends StatefulWidget {
  @override
  State<_Content> createState() => _ContentState();
}

class _ContentState extends State<_Content> {
  bool busy = false;
  String note = '';
  String? vstate; // null while checking, then ok / old / nopack / none

  @override
  void initState() {
    super.initState();
    Voice.status().then((s) {
      if (mounted) setState(() => vstate = s);
    });
  }

  Future<void> _refresh() async {
    setState(() => busy = true);
    await Packs.syncRemote();
    if (mounted) {
      setState(() {
        busy = false;
        note = Packs.lastStatus;
      });
    }
  }

  Future<void> _clearAudio() async {
    try {
      final dir = await getApplicationSupportDirectory();
      for (final e in dir.listSync()) {
        if (e is Directory && e.path.contains('audio_')) await e.delete(recursive: true);
      }
      note = 'تم حذف الأصوات المحمّلة. ستُحمّل من جديد عند الحاجة';
    } catch (_) {
      note = 'تعذر حذف الأصوات';
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final weekly = Packs.weekly.isEmpty ? 'الافتراضي' : '${Packs.weekly.length} تحديات';
    return ListView(padding: const EdgeInsets.all(12), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('القصص: ${stories.length}   الألغاز: ${Packs.riddles.length}   التحديات الأسبوعية: $weekly', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(Packs.lastSync == null ? 'آخر تحديث: لم يتم في هذه الجلسة' : 'آخر تحديث: ${Packs.lastSync!.hour.toString().padLeft(2, '0')}:${Packs.lastSync!.minute.toString().padLeft(2, '0')}'),
            if (note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(note, style: const TextStyle(color: kGreen, fontWeight: FontWeight.bold))),
            const SizedBox(height: 10),
            BigBtn(busy ? 'جارٍ التحديث...' : 'تحديث المحتوى الآن', emoji: '🔄', onTap: busy ? null : _refresh),
            const SizedBox(height: 8),
            BigBtn('حذف الأصوات المحمّلة', emoji: '🧹', color: Colors.grey, onTap: _clearAudio),
          ]),
        ),
      ),
      Card(
        child: SwitchListTile(
          key: const ValueKey('voice-switch'),
          title: const Text('الإجابة بالصوت 🎤'),
          subtitle: Text(vstate == null
              ? 'جارٍ فحص الجهاز...'
              : vstate == 'ok'
                  ? 'يتكلم الطفل بدل الضغط. يعمل على الجهاز فقط عبر التعرف على الصوت غير المتصل في أندرويد 13 أو أحدث، ولا يُرسل أي صوت لأي خادم، ولا يسجّل التطبيق أو يحفظ أي صوت. يُطلب إذن الميكروفون عند التشغيل.'
                  : 'الإجابة بالصوت تحتاج أندرويد 13 أو أحدث مع تنزيل حزمة اللغة العربية للتعرف على الصوت دون اتصال. غير متاحة على هذا الجهاز، والتطبيق لا يلتقط أي صوت.'),
          value: app.voiceAnswers && vstate == 'ok',
          onChanged: vstate != 'ok'
              ? null
              : (on) async {
                  if (!on) {
                    app.voiceAnswers = false;
                    app.changed();
                    setState(() {});
                    return;
                  }
                  final ok = await Voice.enable();
                  app.voiceAnswers = ok;
                  app.changed();
                  if (mounted) {
                    setState(() {});
                    if (!ok) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم يتم السماح بالميكروفون')));
                  }
                },
        ),
      ),
      const Padding(padding: EdgeInsets.all(8), child: Text('القصص (أطفئ ما لا تريد ظهوره)', style: TextStyle(fontWeight: FontWeight.bold))),
      for (final s in stories)
        SwitchListTile(
          title: Text('${s.emoji} ${s.title}'),
          value: !app.hiddenStories.contains(s.id),
          onChanged: (on) {
            on ? app.hiddenStories.remove(s.id) : app.hiddenStories.add(s.id);
            app.changed();
          },
        ),
    ]);
  }
}
