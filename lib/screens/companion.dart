import 'dart:math';
import 'package:flutter/material.dart';
import '../content.dart';
import '../main.dart';
import '../store.dart';
import '../spoken.dart';
import '../voice.dart';
import '../widgets.dart';
import 'games.dart';
import 'stories.dart';

const _freeLimit = 15;
const _worry = ['أكره نفسي', 'اقتل نفسي', 'أموت', 'اموت', 'ضربني', 'يضربني', 'خائف', 'أخاف', 'اخاف', 'يخوفني', 'وحيد', 'تعبان', 'لا أحد يحبني', 'يؤذيني'];
const _bad = ['قتل', 'دم', 'سلاح', 'مسدس', 'جنس', 'سكين', 'أغبى', 'غبي', 'اشتم'];

class _Msg {
  final String text;
  final bool me;
  _Msg(this.text, this.me);
}

class CompanionScreen extends StatefulWidget {
  final Child child;
  const CompanionScreen({super.key, required this.child});
  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends State<CompanionScreen> {
  final List<_Msg> msgs = [];
  final ctrl = TextEditingController();
  final scroll = ScrollController();
  final r = Random();
  String? riddleAnswer;

  Child get c => widget.child;
  int get used => c.chatCount[dayKey()] ?? 0;

  @override
  void initState() {
    super.initState();
    final young = c.band == 1;
    final hl = young ? Say.hello1 : Say.hello2;
    final hello = hl.shown(c.name);
    msgs.add(_Msg(hello, false));
    WidgetsBinding.instance.addPostFrameCallback((_) => Audio.i.say(hello, clip: hl.clipText()));
  }

  void reply(String t, {String? clip}) {
    msgs.add(_Msg(t, false));
    Audio.i.say(t, clip: clip);
    setState(() {});
    Future.delayed(const Duration(milliseconds: 100), () {
      if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent + 200);
    });
  }

  void send(String text) {
    text = text.trim();
    if (text.isEmpty) return;
    ctrl.clear();
    msgs.add(_Msg(text, true));
    if (used >= _freeLimit) {
      reply('انتهت محادثاتنا المجانية اليوم. نلتقي غداً! هل نلعب لعبة؟');
      return;
    }
    c.chatCount[dayKey()] = used + 1;
    final worry = _worry.any(text.contains);
    final bad = _bad.any(text.contains);
    c.chatLog.add({'t': DateTime.now().toIso8601String(), 'msg': text, 'flag': worry || bad});
    if (c.chatLog.length > 100) c.chatLog.removeAt(0);
    app.changed();
    if (worry) {
      reply(Say.worry.shown(c.name), clip: Say.worry.clipText());
      return;
    }
    if (bad) {
      reply('هذا الكلام ليس مناسباً لنا. هيا نتحدث عن شيء جميل: قصة أو لعبة؟');
      return;
    }
    if (riddleAnswer != null && text.contains(riddleAnswer!)) {
      riddleAnswer = null;
      app.addPoints(c, 5);
      app.changed();
      Audio.i.sfx('correct');
      reply('أحسنت! إجابة صحيحة! 🌟');
      return;
    }
    if (text.contains('قصة') || text.contains('حكاية')) {
      final tops = app.topInterests(c);
      final ok = app.visibleStories.where((s) => c.subjects.contains(s.subject) && (s.subject != 'religion' || app.religion)).toList();
      final pick = ok.firstWhere((s) => s.tags.any(tops.contains), orElse: () => ok[r.nextInt(ok.length)]);
      reply('عندي لك قصة جميلة: ${pick.title}. اضغط على الزر لنقرأها!', clip: Say.storyOffer);
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => StoryReader(child: c, story: pick)));
      });
      return;
    }
    if (text.contains('لعب')) {
      final g = games.where((g) => c.subjects.contains(g.subject)).toList()..shuffle(r);
      reply('هيا نلعب ${g.first.title}!', clip: 'هيا نلعب ${g.first.title}!');
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) openGame(context, c, g.first);
      });
      return;
    }
    if (text.contains('نكتة') || text.contains('اضحك')) return reply(companionJokes[r.nextInt(companionJokes.length)]);
    if (text.contains('لغز') || text.contains('حزورة')) {
      final q = companionRiddles[r.nextInt(companionRiddles.length)];
      riddleAnswer = q[1];
      return reply(q[0]);
    }
    if (text.contains('مرحبا') || text.contains('السلام') || text.contains('اهلا') || text.contains('أهلا')) return reply(Say.greet.shown(c.name), clip: Say.greet.clipText());
    if (text.contains('حزين') || text.contains('زعلان')) return reply(Say.sad.shown(c.name), clip: Say.sad.clipText());
    if (text.contains('ملل') || text.contains('زهقان')) return reply('هيا نلعب لعبة ممتعة! قل لي: لعبة.');
    if (text.contains('شكرا') || text.contains('شكراً')) return reply('على الرحب والسعة! أنت صديق رائع.');
    reply(c.band == 1 ? 'جميل! هل نسمع قصة أو نلعب؟' : 'فكرة رائعة! يمكنني أن أحكي لك قصة، أو أطرح لغزاً، أو نلعب لعبة. ماذا تختار؟');
  }

  @override
  Widget build(BuildContext context) {
    final chips = ['📖 قصة', '🎮 لعبة', '🧩 لغز', '😂 نكتة'];
    return Scaffold(
      appBar: AppBar(title: Text('لولي صديقي  (${_freeLimit - used > 0 ? _freeLimit - used : 0} متبقية اليوم)', style: const TextStyle(fontSize: 17))),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(8), child: Bee(size: 90, bow: c.gender == 'f')),
        Expanded(
          child: ListView(
            controller: scroll, padding: const EdgeInsets.all(12),
            children: [
              for (final m in msgs)
                Align(
                  alignment: m.me ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                    decoration: BoxDecoration(color: m.me ? kSky : Colors.white, borderRadius: BorderRadius.circular(18)),
                    child: Text(m.text, style: TextStyle(fontSize: c.band == 1 ? 22 : 18, color: m.me ? Colors.white : kBrown, fontWeight: FontWeight.w600)),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 56,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
            for (final ch in chips) Padding(padding: const EdgeInsets.all(4), child: ActionChip(label: Text(ch, style: const TextStyle(fontSize: 18)), onPressed: () => send(ch.substring(ch.indexOf(' ') + 1)))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: Row(children: [
            Expanded(child: TextField(controller: ctrl, onSubmitted: send, decoration: const InputDecoration(hintText: 'اكتب للولي...', border: OutlineInputBorder(), filled: true, fillColor: Colors.white))),
            if (app.voiceAnswers)
              IconButton(
                key: const ValueKey('mic'),
                onPressed: () async {
                  await Audio.i.stop();
                  final r = await Voice.listenOnce();
                  if (!mounted) return;
                  if (r.error == null && r.text.trim().isNotEmpty) {
                    send(r.text);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(r.error == 'permission' ? 'محتاجين إذن الميكروفون من ولي الأمر' : 'ما سمعتش كويس، جرّب تاني')));
                  }
                },
                icon: const Icon(Icons.mic, color: kSky, size: 32),
              ),
            IconButton(onPressed: () => send(ctrl.text), icon: const Icon(Icons.send, color: kHoneyDark, size: 32)),
          ]),
        ),
      ]),
    );
  }
}
