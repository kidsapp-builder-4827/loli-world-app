import 'dart:math';
import 'package:flutter/material.dart';
import '../packs.dart';
import '../main.dart';
import '../store.dart';
import '../content.dart';
import '../widgets.dart';
import 'stories.dart';

const _topics = {
  'animals': ['الحيوانات', '🐶'],
  'space': ['الفضاء', '🚀'],
  'sea': ['البحر', '🐠'],
  'dino': ['الديناصورات', '🦖'],
  'forest': ['الغابة', '🌳'],
  'friends': ['الصداقة', '🤝'],
};


class MagicScreen extends StatefulWidget {
  final Child child;
  const MagicScreen({super.key, required this.child});
  @override
  State<MagicScreen> createState() => _MagicScreenState();
}

class _MagicScreenState extends State<MagicScreen> {
  String? text, answer;
  bool busy = false, show = false;
  final r = Random();

  Future<void> _go(String kind, String topic) async {
    setState(() {
      busy = true;
      text = null;
      show = false;
    });
    String? t;
    answer = null;
    {
      if (kind == 'story') {
        final ok = app.visibleStories.where((s) => s.tags.contains(topic == 'dino' ? 'dino' : topic)).toList();
        final pool = ok.isNotEmpty ? ok : app.visibleStories;
        final s = pool[r.nextInt(pool.length)];
        if (!mounted) return;
        setState(() => busy = false);
        Navigator.push(context, MaterialPageRoute(builder: (_) => StoryReader(child: widget.child, story: s)));
        return;
      }
      final all = [...magicRiddles, ...Packs.riddles];
      final q = all[r.nextInt(all.length)];
      t = q[0];
      answer = q[1];
    }
    if (!mounted) return;
    setState(() {
      text = t;
      busy = false;
    });
    app.addPoints(widget.child, 2);
    app.changed();
    Audio.i.say(t);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('لولي السحرية ✨')),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: ListView(children: [
          const Text('اختر موضوعاً وسأحكي لك قصة أو أطرح لغزاً', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final e in _topics.entries)
              for (final k in ['story', 'riddle'])
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 50) / 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: k == 'story' ? kPurple : kPink, padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: busy ? null : () => _go(k, e.key),
                    child: Text('${e.value[1]} ${k == 'story' ? 'قصة' : 'لغز'} ${e.value[0]}', style: const TextStyle(fontSize: 17, color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
          ]),
          const SizedBox(height: 16),
          if (busy) const Center(child: Column(children: [Text('🐝', style: TextStyle(fontSize: 60)), Text('لولي تفكر...')])),
          if (text != null)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(text!, style: const TextStyle(fontSize: 22, height: 1.7)),
                if (answer != null) ...[
                  const SizedBox(height: 10),
                  if (show) Text('الجواب: $answer 🎉', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: kGreen)) else BigBtn('أظهر الجواب', color: kSky, onTap: () => setState(() => show = true)),
                ],
                const SizedBox(height: 10),
                BigBtn('اسمعها مرة أخرى', emoji: '🔊', onTap: () => Audio.i.say(text!)),
              ]),
            ),
        ]),
      ),
    );
  }
}
