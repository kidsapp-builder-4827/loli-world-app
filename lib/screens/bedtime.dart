import 'dart:async';
import 'package:flutter/material.dart';
import '../main.dart';
import '../store.dart';
import '../spoken.dart';
import '../widgets.dart';
import 'stories.dart';

/// Bedtime mode: calm stories plus a sleep timer that fades the session to a goodnight screen.
class BedtimeScreen extends StatefulWidget {
  final Child child;
  const BedtimeScreen({super.key, required this.child});
  @override
  State<BedtimeScreen> createState() => _BedtimeScreenState();
}

class _BedtimeScreenState extends State<BedtimeScreen> {
  Timer? _check;
  bool _spoken = false;

  @override
  void initState() {
    super.initState();
    _check = Timer.periodic(const Duration(seconds: 10), (_) => _maybeEnd());
  }

  @override
  void dispose() {
    _check?.cancel();
    super.dispose();
  }

  void _maybeEnd() {
    final end = app.bedtimeEnd;
    if (end != null && DateTime.now().isAfter(end) && mounted) {
      _check?.cancel();
      Audio.i.stop();
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => GoodnightScreen(child: widget.child)));
    }
  }

  void _setTimer(int minutes) {
    setState(() => app.bedtimeEnd = DateTime.now().add(Duration(minutes: minutes)));
    Audio.i.say(Say.bedtimeTimerSet);
  }

  @override
  Widget build(BuildContext context) {
    if (!_spoken) {
      _spoken = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => Audio.i.say(Say.bedtimeIntro));
    }
    final calm = app.visibleStories.where((s) => s.tags.contains('calm')).toList();
    final end = app.bedtimeEnd;
    return Scaffold(
      appBar: AppBar(title: const Text('وقت النوم 🌙'), backgroundColor: const Color(0xFF1A237E), foregroundColor: Colors.white),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1A237E), Color(0xFF283593)])),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Center(child: Text('🌙✨', style: TextStyle(fontSize: 64))),
              const Center(child: Text('قصص هادئة قبل النوم', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white))),
              const SizedBox(height: 12),
              const Text('مؤقت النوم:', style: TextStyle(fontSize: 18, color: Colors.white70)),
              const SizedBox(height: 6),
              Wrap(alignment: WrapAlignment.center, runSpacing: 6, children: [
                for (final m in [10, 20, 30])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text('$m دقيقة', style: const TextStyle(fontSize: 16)),
                      selected: end != null && end.isAfter(DateTime.now()) && (end.difference(DateTime.now()).inMinutes == m - 1 || end.difference(DateTime.now()).inMinutes == m),
                      onSelected: (_) => _setTimer(m),
                    ),
                  ),
                if (end != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ActionChip(label: const Text('إيقاف', style: TextStyle(fontSize: 16)), onPressed: () => setState(() => app.bedtimeEnd = null)),
                  ),
              ]),
              if (end != null)
                Center(child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('ستنتهي القصص بعد ${end.difference(DateTime.now()).inMinutes + 1} دقيقة', style: const TextStyle(fontSize: 15, color: Colors.white70)),
                )),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.count(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, children: [
                  for (final s in calm)
                    Tile(s.title, s.emoji, kPurple, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => StoryReader(child: widget.child, story: s)));
                    }, size: 40),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Shown when the sleep timer ends: soft goodnight, then back home.
class GoodnightScreen extends StatefulWidget {
  final Child child;
  const GoodnightScreen({super.key, required this.child});
  @override
  State<GoodnightScreen> createState() => _GoodnightScreenState();
}

class _GoodnightScreenState extends State<GoodnightScreen> {
  @override
  void initState() {
    super.initState();
    app.bedtimeEnd = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => Audio.i.say(Say.goodnight));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0D1333), Color(0xFF1A237E)])),
        child: SafeArea(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('🌙', style: TextStyle(fontSize: 100)),
              const SizedBox(height: 10),
              Text('تصبح على خير يا ${widget.child.name}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white)),
              const Text('أحلاماً سعيدة', style: TextStyle(fontSize: 20, color: Colors.white70)),
              const SizedBox(height: 30),
              SizedBox(width: 240, child: BigBtn('إلى البيت', emoji: '🏠', color: kPurple, onTap: () => Navigator.of(context).popUntil((r) => r.isFirst))),
            ]),
          ),
        ),
      ),
    );
  }
}
