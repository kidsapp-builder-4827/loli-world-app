import 'package:flutter/material.dart';
import '../main.dart';
import '../store.dart';
import '../widgets.dart';
import 'child_home.dart';
import 'parent.dart';
import 'legal.dart';

InputDecoration _dec(String l) => InputDecoration(labelText: l, border: const OutlineInputBorder(), filled: true, fillColor: Colors.white);

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController(), pass = TextEditingController(), pin = TextEditingController();
  bool consent = false;
  int step = 0; // 0 = email + password, 1 = pin + consent (register only)
  String? err;
  late bool register = !app.hasAccount;

  void next() {
    final e = email.text.trim();
    if (!e.contains('@') || !e.contains('.')) return setState(() => err = 'اكتب بريداً إلكترونياً صحيحاً');
    if (pass.text.length < 6) return setState(() => err = 'كلمة المرور 6 أحرف على الأقل');
    FocusManager.instance.primaryFocus?.unfocus();
    if (register) {
      setState(() { step = 1; err = null; });
    } else {
      if (!app.login(e, pass.text)) return setState(() => err = 'البريد أو كلمة المرور غير صحيحة');
      _enter();
    }
  }

  void finish() {
    if (pin.text.length != 4 || int.tryParse(pin.text) == null) return setState(() => err = 'الرمز السري 4 أرقام');
    if (!consent) return setState(() => err = 'ضع علامة الموافقة أولاً');
    FocusManager.instance.primaryFocus?.unfocus();
    app.register(email.text.trim(), pass.text, pin.text);
    _enter();
  }

  void _enter() {
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => app.children.isEmpty ? const AddChildScreen() : const WhoPlays()));
  }

  @override
  Widget build(BuildContext context) {
    final title = register ? (step == 0 ? 'حساب ولي الأمر (1 من 2)' : 'حساب ولي الأمر (2 من 2)') : 'دخول ولي الأمر';
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontSize: 18)),
        leading: step == 1 ? IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => setState(() { step = 0; err = null; })) : null,
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Column(children: [
                const Bee(size: 72),
                const SizedBox(height: 4),
                const Text('التطبيق للأطفال من 3 إلى 8 سنوات. هذا حساب ولي الأمر فقط.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14)),
                const SizedBox(height: 10),
                if (step == 0) ...[
                  TextField(controller: email, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next, decoration: _dec('البريد الإلكتروني')),
                  const SizedBox(height: 10),
                  TextField(controller: pass, obscureText: true, textInputAction: TextInputAction.done, onSubmitted: (_) => next(), decoration: _dec('كلمة المرور')),
                ] else ...[
                  TextField(controller: pin, keyboardType: TextInputType.number, maxLength: 4, obscureText: true, decoration: _dec('رمز سري من 4 أرقام لقسم ولي الأمر')),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: consent,
                    onChanged: (v) => setState(() => consent = v ?? false),
                    title: const Text('أنا ولي الأمر وأوافق على حفظ بيانات طفلي داخل التطبيق فقط، وعلى سياسة الخصوصية وشروط الاستخدام.', style: TextStyle(fontSize: 14)),
                  ),
                  Wrap(children: [
                    TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LegalScreen(privacy: true))), child: const Text('سياسة الخصوصية')),
                    TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LegalScreen(privacy: false))), child: const Text('شروط الاستخدام')),
                  ]),
                ],
                if (step == 0 && app.hasAccount)
                  TextButton(onPressed: () => setState(() { register = !register; err = null; }), child: Text(register ? 'لدي حساب بالفعل' : 'إنشاء حساب جديد (يستبدل الحالي)')),
              ]),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (err != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(err!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontSize: 16, fontWeight: FontWeight.bold))),
              BigBtn(step == 1 ? 'إنشاء الحساب' : (register ? 'التالي' : 'دخول'), height: 56, onTap: step == 1 ? finish : next),
            ]),
          ),
        ]),
      ),
    );
  }
}

class AddChildScreen extends StatefulWidget {
  const AddChildScreen({super.key});
  @override
  State<AddChildScreen> createState() => _AddChildScreenState();
}

class _AddChildScreenState extends State<AddChildScreen> {
  final name = TextEditingController();
  DateTime? birth;
  String gender = 'm';
  String? err;

  Future<void> pick() async {
    final n = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: DateTime(n.year - 5, n.month, n.day), firstDate: DateTime(n.year - 14), lastDate: n);
    if (d != null) setState(() => birth = d);
  }

  void save() {
    if (name.text.trim().isEmpty) return setState(() => err = 'اكتب اسم الطفل');
    if (birth == null) return setState(() => err = 'اختر تاريخ ميلاد الطفل');
    final t = Child(id: 'tmp', name: name.text.trim(), gender: gender, birth: birth!);
    if (t.tooYoung) return setState(() => err = 'التطبيق مخصص للأطفال من عمر 3 سنوات');
    final ch = app.addChild(name.text.trim(), birth!, gender);
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => InterestQuiz(child: ch)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ملف طفل جديد')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        TextField(controller: name, decoration: _dec('اسم الطفل')),
        const SizedBox(height: 12),
        BigBtn(birth == null ? 'اختر تاريخ الميلاد' : '${birth!.day}/${birth!.month}/${birth!.year}', emoji: '🎂', color: kPurple, onTap: pick),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: BigBtn('ولد', emoji: '👦', color: gender == 'm' ? kSky : Colors.grey, onTap: () => setState(() => gender = 'm'))),
          const SizedBox(width: 10),
          Expanded(child: BigBtn('بنت', emoji: '👧', color: gender == 'f' ? kPink : Colors.grey, onTap: () => setState(() => gender = 'f'))),
        ]),
        const SizedBox(height: 6),
        const Text('رفيق الطفل نحلة لطيفة: بفيونكة وردية للبنات وبدونها للأولاد.', style: TextStyle(fontSize: 13)),
        if (err != null) Padding(padding: const EdgeInsets.all(8), child: Text(err!, style: const TextStyle(color: Colors.red, fontSize: 16))),
        const SizedBox(height: 14),
        BigBtn('التالي', onTap: save),
      ]),
    );
  }
}

class InterestQuiz extends StatefulWidget {
  final Child child;
  const InterestQuiz({super.key, required this.child});
  @override
  State<InterestQuiz> createState() => _InterestQuizState();
}

class _InterestQuizState extends State<InterestQuiz> {
  final sel = <String>{};
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('ماذا يحب ${widget.child.name}؟')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          const Text('اختر الأشياء التي يحبها الطفل (يمكن لولي الأمر أو الطفل الاختيار). سيتعلم التطبيق أكثر من اللعب.', textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Expanded(
            child: GridView.count(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, children: [
              for (final e in interestList.entries)
                Tile(e.value[0], e.value[1], sel.contains(e.key) ? kGreen : Colors.blueGrey.shade300, () => setState(() { sel.contains(e.key) ? sel.remove(e.key) : sel.add(e.key); }), badge: sel.contains(e.key) ? '✓' : null, size: 54),
            ]),
          ),
          const SizedBox(height: 8),
          BigBtn('تم', onTap: () {
            for (final k in sel) {
              widget.child.interests[k] = (widget.child.interests[k] ?? 0) + 5;
            }
            widget.child.quizDone = true;
            app.changed();
            Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WhoPlays()), (r) => false);
          }),
        ]),
      ),
    );
  }
}

class WhoPlays extends StatelessWidget {
  const WhoPlays({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF81D4FA), kBg])),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: app,
            builder: (c, _) => Column(children: [
              const SizedBox(height: 10),
              const Bee(size: 110),
              const Text('من سيلعب اليوم؟', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: kBrown)),
              const SizedBox(height: 10),
              Expanded(
                child: GridView.count(padding: const EdgeInsets.all(16), crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 14, children: [
                  for (final ch in app.children)
                    Tile(ch.name, ch.gender == 'f' ? '👧' : '👦', ch.gender == 'f' ? kPink : kSky, () {
                      app.currentId = ch.id;
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ChildGate(childId: ch.id)));
                    }, size: 64),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: BigBtn('قسم ولي الأمر', emoji: '🔒', color: kBrown, height: 54, font: 18, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ParentPinGate()))),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
