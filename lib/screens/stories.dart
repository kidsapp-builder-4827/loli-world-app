import 'dart:async';
import 'package:flutter/material.dart';
import '../content.dart';
import '../persona.dart';
import '../main.dart';
import '../store.dart';
import '../widgets.dart';
import 'games.dart';
import 'bedtime.dart';

class StoryList extends StatelessWidget {
  final Child child;
  const StoryList({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final list = app.visibleStories.where((s) => child.subjects.contains(s.subject) && (s.subject != 'religion' || app.religion)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('القصص')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        for (int i = 0; i < list.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Colors.primaries[(i * 3 + 4) % Colors.primaries.length].shade300,
              borderRadius: BorderRadius.circular(24),
              elevation: 4,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoryReader(child: child, story: list[i]))),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Text(list[i].emoji, style: const TextStyle(fontSize: 52)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(list[i].title, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
                        Text(list[i].type == 'interactive' ? 'قصة تفاعلية: أنت تختار' : 'قصة تعليمية', style: const TextStyle(color: Colors.white, fontSize: 14)),
                      ]),
                    ),
                    if (child.storiesRead.contains(list[i].id)) const Text('✅', style: TextStyle(fontSize: 28)),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class StoryReader extends StatefulWidget {
  final Child child;
  final Story story;
  const StoryReader({super.key, required this.child, required this.story});
  @override
  State<StoryReader> createState() => _StoryReaderState();
}

class _StoryReaderState extends State<StoryReader> {
  int idx = 0;
  Timer? _bedCheck;

  @override
  void initState() {
    super.initState();
    Persona.use(widget.child.name, widget.child.gender);
    app.like(widget.child, widget.story.tags, 2);
    WidgetsBinding.instance.addPostFrameCallback((_) => _read());
    if (app.bedtimeEnd != null) {
      _bedCheck = Timer.periodic(const Duration(seconds: 10), (_) {
        final end = app.bedtimeEnd;
        if (end != null && DateTime.now().isAfter(end) && mounted) {
          _bedCheck?.cancel();
          Audio.i.stop();
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => GoodnightScreen(child: widget.child)));
        }
      });
    }
  }

  @override
  void dispose() {
    _bedCheck?.cancel();
    Audio.i.stop();
    super.dispose();
  }

  void _read() {
    final pg = widget.story.pages[idx];
    var clip = pg.audio;
    // pages with the child's name: the recorded clip says "خالد"; other children get the neutral clip
    if (clip != null && pg.personal && !Persona.isDefaultHero) clip = Persona.female ? '${clip}_g' : '${clip}_b';
    Audio.i.playClip(clip, pg.text);
  }

  Future<void> _finish() async {
    final c = widget.child;
    final s = widget.story;
    if (s.quiz != null) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => QuizRunner(child: c, title: 'سؤال عن القصة', subject: s.subject, questions: [s.quiz!])));
    }
    if (!c.storiesRead.contains(s.id)) {
      c.storiesRead.add(s.id);
      app.addPoints(c, 15);
      if (c.storiesRead.length >= 3) c.badges.contains('story3') ? null : app.giveBadge(c, 'story3');
      app.changed();
    }
    Audio.i.sfx('win');
    if (mounted) Navigator.pop(context);
  }

  void goTo(int n) {
    final p = widget.story.pages[idx];
    final nx = n;
    if (nx < 0 || nx >= widget.story.pages.length) {
      _finish();
      return;
    }
    setState(() => idx = nx);
    _read();
    if (p.choices.isNotEmpty) Audio.i.sfx('star');
  }

  int _nextOf(Pg p) => p.next == null ? idx + 1 : p.next!;

  @override
  Widget build(BuildContext context) {
    final s = widget.story;
    final p = s.pages[idx];
    final young = widget.child.band == 1;
    return Scaffold(
      appBar: AppBar(title: Text(s.title, style: const TextStyle(fontSize: 18))),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE1F5FE), Color(0xFFFFF8E1)])),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black12)]),
                child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Padding(padding: const EdgeInsets.all(12), child: Text(p.scene, style: const TextStyle(fontSize: 90))))),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              flex: 3,
              child: SingleChildScrollView(child: Text(p.text, textAlign: TextAlign.center, style: TextStyle(fontSize: young ? 28 : 23, fontWeight: FontWeight.bold, height: 1.6, color: kBrown))),
            ),
            if (p.choices.isNotEmpty)
              for (final ch in p.choices) Padding(padding: const EdgeInsets.only(bottom: 8), child: BigBtn(ch.label, emoji: '👉', color: kPurple, onTap: () => goTo(ch.go)))
            else
              Row(children: [
                IconButton(onPressed: _read, icon: const Icon(Icons.volume_up, size: 40, color: kHoneyDark)),
                const SizedBox(width: 8),
                Expanded(child: BigBtn(_nextOf(p) < 0 || _nextOf(p) >= s.pages.length ? 'انتهت القصة' : 'التالي', emoji: _nextOf(p) < 0 ? '🎉' : null, onTap: () => goTo(_nextOf(p)))),
              ]),
            Text('صفحة ${idx + 1}', style: const TextStyle(fontSize: 12, color: Colors.black45)),
          ]),
        ),
      ),
    );
  }
}
