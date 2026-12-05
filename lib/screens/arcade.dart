import 'dart:async';
import 'dart:math';
import 'package:flutter/scheduler.dart';
import 'package:flutter/material.dart';
import '../main.dart';
import '../store.dart';
import '../spoken.dart';
import '../widgets.dart';

final _r = Random();

/// Shared end-of-game card with stars and a reward.
class _Done extends StatelessWidget {
  final String title;
  final int stars;
  final VoidCallback onAgain;
  const _Done(this.title, this.stars, this.onAgain);
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black38,
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.2, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text('⭐' * stars.clamp(1, 3) + '☆' * (3 - stars.clamp(1, 3)), style: const TextStyle(fontSize: 46)),
              const SizedBox(height: 12),
              SizedBox(width: 220, child: BigBtn('العب مرة أخرى', emoji: '🔁', onTap: onAgain)),
              const SizedBox(height: 8),
              SizedBox(width: 220, child: BigBtn('رجوع', color: kSky, onTap: () => Navigator.pop(context))),
            ]),
          ),
        ),
      ),
    );
  }
}

int _starsFor(int score, int a, int b) => score >= b ? 3 : (score >= a ? 2 : 1);

void _reward(Child c, int stars, [String? gameId]) {
  app.addPoints(c, 3 * stars);
  app.changed();
  Audio.i.sfx('win');
  final up = (gameId == null || gameId.isEmpty) ? 0 : app.gameLevelUp(c, gameId);
  if (up > 0) {
    Audio.i.say(Say.levelUp(up));
  } else {
    Audio.i.feedback(true, 'أحسنت يا بطل!');
  }
}

// ================= Honey catch =================
class HoneyCatch extends StatefulWidget {
  final Child child;
  final int lvl;
  final String gameId;
  const HoneyCatch({super.key, required this.child, this.lvl = 1, this.gameId = ''});
  @override
  State<HoneyCatch> createState() => _HoneyCatchState();
}

class _Drop {
  double x, y, v;
  bool good;
  String e;
  _Drop(this.x, this.y, this.v, this.good, this.e);
}

class _HoneyCatchState extends State<HoneyCatch> with SingleTickerProviderStateMixin {
  final drops = <_Drop>[];
  double beeX = 0.5;
  int score = 0, lives = 3, secs = 40;
  bool over = false;
  late Ticker t;
  Duration last = Duration.zero;
  double spawn = 0, clock = 0;
  String pop = '';

  @override
  void initState() {
    super.initState();
    t = createTicker(_tick)..start();
  }

  void _restart() {
    drops.clear();
    score = 0;
    lives = 3;
    secs = 40;
    over = false;
    clock = 0;
    setState(() {});
  }

  void _tick(Duration d) {
    final dt = last == Duration.zero ? 0.016 : (d - last).inMicroseconds / 1e6;
    last = d;
    if (over) return;
    spawn -= dt;
    clock += dt;
    if (clock >= 1) {
      clock -= 1;
      secs--;
      if (secs <= 0) {
        over = true;
        _reward(widget.child, _starsFor(score, 8, 16), widget.gameId);
      }
    }
    if (spawn <= 0) {
      spawn = [0.9, 0.8, 0.65, 0.55, 0.45][widget.lvl - 1];
      final good = _r.nextDouble() < 0.72;
      drops.add(_Drop(0.08 + _r.nextDouble() * 0.84, -0.05, [0.28, 0.34, 0.4, 0.46, 0.52][widget.lvl - 1] + _r.nextDouble() * 0.15, good, good ? (_r.nextInt(5) == 0 ? '🌸' : '🍯') : (_r.nextBool() ? '🪨' : '🌧️')));
    }
    for (final dr in drops) {
      dr.y += dr.v * dt;
    }
    for (final dr in List.of(drops)) {
      if (dr.y > 0.78 && dr.y < 0.92 && (dr.x - beeX).abs() < 0.11) {
        drops.remove(dr);
        if (dr.good) {
          score += dr.e == '🌸' ? 2 : 1;
          Audio.i.sfx('pop');
        } else {
          lives--;
          Audio.i.sfx('wrong');
          if (lives <= 0) {
            over = true;
            _reward(widget.child, _starsFor(score, 8, 16), widget.gameId);
          }
        }
      } else if (dr.y > 1.05) {
        drops.remove(dr);
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('اجمع العسل   🍯 $score   ${'❤️' * lives}   ⏱ $secs')),
      body: LayoutBuilder(builder: (ctx, c) {
        final w = c.maxWidth, h = c.maxHeight;
        return GestureDetector(
          onPanUpdate: (d) => beeX = (beeX + d.delta.dx / w).clamp(0.08, 0.92),
          onTapDown: (d) => beeX = (d.localPosition.dx / w).clamp(0.08, 0.92),
          child: Container(
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF81D4FA), Color(0xFFE8F5E9)])),
            child: Stack(children: [
              const Positioned(top: 10, right: 20, child: Text('☀️', style: TextStyle(fontSize: 50))),
              const Positioned(top: 40, left: 30, child: Text('☁️', style: TextStyle(fontSize: 56))),
              Positioned(bottom: 0, left: 0, right: 0, child: Container(height: h * 0.08, color: const Color(0xFF8BC34A))),
              for (final d in drops) Positioned(left: d.x * w - 20, top: d.y * h, child: Text(d.e, style: const TextStyle(fontSize: 38))),
              Positioned(left: beeX * w - 34, top: h * 0.8, child: const Text('🐝', style: TextStyle(fontSize: 64))),
              Positioned(bottom: 6, left: 0, right: 0, child: Center(child: Text(widget.lvl == 1 ? 'حرّك لولي والتقط العسل' : 'التقط العسل 🍯 وتجنب الحجارة 🪨 والمطر 🌧️', style: const TextStyle(fontWeight: FontWeight.bold)))),
              if (over) _Done(score >= 8 ? 'أحسنت! جمعت $score' : 'جمعت $score', _starsFor(score, 8, 16), _restart),
            ]),
          ),
        );
      }),
    );
  }
}

// ================= Whack the bee =================
class WhackBee extends StatefulWidget {
  final Child child;
  final int lvl;
  final String gameId;
  const WhackBee({super.key, required this.child, this.lvl = 1, this.gameId = ''});
  @override
  State<WhackBee> createState() => _WhackBeeState();
}

class _WhackBeeState extends State<WhackBee> {
  static const holes = 9;
  int up = -1, score = 0, secs = 30, misses = 0;
  bool over = false, bad = false, hit = false;
  Timer? tick, mover;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    tick?.cancel();
    mover?.cancel();
    score = 0;
    secs = 30;
    misses = 0;
    over = false;
    up = -1;
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      secs--;
      if (secs <= 0) {
        over = true;
        tick?.cancel();
        mover?.cancel();
        _reward(widget.child, _starsFor(score, 8, 15), widget.gameId);
      }
      setState(() {});
    });
    _move();
  }

  void _move() {
    mover?.cancel();
    final ms = [1100, 1000, 900, 800, 700][widget.lvl - 1];
    mover = Timer(Duration(milliseconds: ms - min(300, score * 12)), () {
      if (!mounted || over) return;
      up = _r.nextInt(holes);
      bad = _r.nextInt(5) == 0;
      hit = false;
      setState(() {});
      _move();
    });
  }

  void _tap(int i) {
    if (over || i != up || hit) {
      return;
    }
    hit = true;
    if (bad) {
      score = max(0, score - 2);
      Audio.i.sfx('wrong');
    } else {
      score++;
      Audio.i.sfx('pop');
    }
    up = -1;
    setState(() {});
  }

  @override
  void dispose() {
    tick?.cancel();
    mover?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('امسك النحلة   ⭐ $score   ⏱ $secs')),
      body: Stack(children: [
        Container(
          color: const Color(0xFFDCEDC8),
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            const Text('اضغط على النحلة 🐝 ولا تضغط على الدبور 🐞!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.count(crossAxisCount: 3, mainAxisSpacing: 12, crossAxisSpacing: 12, children: [
                for (int i = 0; i < holes; i++)
                  GestureDetector(
                    onTapDown: (_) => _tap(i),
                    child: Container(
                      decoration: BoxDecoration(color: const Color(0xFF795548), borderRadius: BorderRadius.circular(60)),
                      alignment: Alignment.center,
                      child: AnimatedScale(
                        scale: up == i ? 1 : 0,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutBack,
                        child: Text(bad ? '🐞' : '🐝', style: const TextStyle(fontSize: 52)),
                      ),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
        if (over) _Done('أمسكت $score', _starsFor(score, 8, 15), _start),
      ]),
    );
  }
}

// ================= Counting =================
class CountGame extends StatefulWidget {
  final Child child;
  final int lvl;
  final String gameId;
  const CountGame({super.key, required this.child, this.lvl = 1, this.gameId = ''});
  @override
  State<CountGame> createState() => _CountGameState();
}

class _CountGameState extends State<CountGame> {
  static const things = ['🍎', '⭐', '🐟', '🎈', '🚗', '🦋', '🍪', '🐥'];
  int round = 0, score = 0, n = 3, picked = -1;
  late String e;
  late List<int> opts;
  bool over = false;

  @override
  void initState() {
    super.initState();
    _make();
  }

  void _make() {
    final mx = [6, 9, 12, 16, 20][widget.lvl - 1];
    n = 1 + _r.nextInt(mx);
    e = things[_r.nextInt(things.length)];
    final s = <int>{n};
    while (s.length < 3) {
      final v = max(1, n + _r.nextInt(5) - 2);
      s.add(v);
    }
    opts = s.toList()..shuffle(_r);
    picked = -1;
    Audio.i.say(Say.howMany);
  }

  void _pick(int v) {
    if (picked >= 0) return;
    final ok = v == n;
    picked = v;
    if (ok) score++;
    app.recordAnswer(widget.child, 'math', ok);
    Audio.i.sfx(ok ? 'correct' : 'wrong');
    Audio.i.feedback(ok, ok ? 'أحسنت' : 'حاول مرة أخرى');
    setState(() {});
    Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      if (++round >= 8) {
        over = true;
        _reward(widget.child, _starsFor(score, 5, 8), widget.gameId);
      } else {
        _make();
      }
      setState(() {});
    });
  }

  void _again() {
    round = 0;
    score = 0;
    over = false;
    _make();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('عدّ معي   ${round + 1}/8')),
      body: Stack(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Expanded(
              child: Center(
                child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
                  for (int i = 0; i < n; i++)
                    TweenAnimationBuilder<double>(
                      key: ValueKey('$round-$i'),
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 250 + i * 90),
                      curve: Curves.bounceOut,
                      builder: (_, v, __) => Transform.scale(scale: v, child: Text(e, style: const TextStyle(fontSize: 54))),
                    ),
                ]),
              ),
            ),
            Row(children: [
              for (final o in opts)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: SizedBox(
                      height: 90,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: picked < 0 ? kSky : (o == n ? kGreen : (o == picked ? Colors.redAccent : Colors.grey.shade300))),
                        onPressed: () => _pick(o),
                        child: Text('$o', style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: Colors.white)),
                      ),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 10),
          ]),
        ),
        if (over) _Done('أحسنت! $score من 8', _starsFor(score, 5, 8), _again),
      ]),
    );
  }
}

// ================= Loli says (Simon) =================
class SimonGame extends StatefulWidget {
  final Child child;
  final int lvl;
  final String gameId;
  const SimonGame({super.key, required this.child, this.lvl = 1, this.gameId = ''});
  @override
  State<SimonGame> createState() => _SimonGameState();
}

class _SimonGameState extends State<SimonGame> {
  static const cols = [Color(0xFFEF5350), Color(0xFF42A5F5), Color(0xFF66BB6A), Color(0xFFFFCA28)];
  static const snd = ['tap', 'pop', 'correct', 'star'];
  final seq = <int>[];
  int idx = 0, lit = -1;
  bool showing = false, over = false, started = false;

  int get best => seq.length > 1 ? seq.length - 1 : 0;

  void _start() {
    seq.clear();
    over = false;
    started = true;
    _next();
  }

  Future<void> _next() async {
    seq.add(_r.nextInt(4));
    idx = 0;
    showing = true;
    setState(() {});
    await Future.delayed(const Duration(milliseconds: 700));
    for (final s in seq) {
      if (!mounted) return;
      lit = s;
      Audio.i.sfx(snd[s]);
      setState(() {});
      await Future.delayed(Duration(milliseconds: [450, 400, 350, 300, 250][widget.lvl - 1]));
      lit = -1;
      setState(() {});
      await Future.delayed(const Duration(milliseconds: 200));
    }
    showing = false;
    if (mounted) setState(() {});
  }

  Future<void> _tap(int i) async {
    if (showing || over || !started) return;
    lit = i;
    Audio.i.sfx(snd[i]);
    setState(() {});
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => lit = -1);
    });
    if (seq[idx] != i) {
      over = true;
      Audio.i.sfx('wrong');
      _reward(widget.child, _starsFor(best, 3, 6), widget.gameId);
      setState(() {});
      return;
    }
    idx++;
    if (idx == seq.length) {
      Audio.i.sfx('star');
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) _next();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('لولي تقول   🏆 $best')),
      body: Stack(children: [
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            Text(!started ? 'شاهد الألوان ثم كررها بنفس الترتيب' : (showing ? 'انتبه... 👀' : 'دورك! 👆'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.count(crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 14, children: [
                for (int i = 0; i < 4; i++)
                  GestureDetector(
                    onTap: () => _tap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      decoration: BoxDecoration(
                        color: lit == i ? cols[i] : cols[i].withOpacity(0.45),
                        borderRadius: BorderRadius.circular(34),
                        boxShadow: lit == i ? [BoxShadow(color: cols[i], blurRadius: 30, spreadRadius: 4)] : [],
                      ),
                      alignment: Alignment.center,
                      child: Text(lit == i ? '🐝' : '', style: const TextStyle(fontSize: 60)),
                    ),
                  ),
              ]),
            ),
            if (!started) BigBtn('ابدأ', emoji: '▶️', onTap: _start),
          ]),
        ),
        if (over) _Done('وصلت إلى $best', _starsFor(best, 3, 6), _start),
      ]),
    );
  }
}

// ================= Surprise chest (once per day) =================
class ChestScreen extends StatefulWidget {
  final Child child;
  const ChestScreen({super.key, required this.child});
  @override
  State<ChestScreen> createState() => _ChestScreenState();
}

class _ChestScreenState extends State<ChestScreen> with SingleTickerProviderStateMixin {
  static const gifts = ['🦄', '🐉', '🚀', '🏰', '🎠', '🦖', '🧸', '🌈', '👑', '🐬', '🎨', '🛸'];
  late final AnimationController shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  String? gift;
  int pts = 0;
  bool opened = false;

  String get key => 'chest_${dayKey()}';
  bool get doneToday => widget.child.bonus.containsKey(key);

  @override
  void dispose() {
    shake.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (doneToday || opened) return;
    Audio.i.sfx('tap');
    shake.repeat(reverse: true, period: const Duration(milliseconds: 120));
    await Future.delayed(const Duration(milliseconds: 900));
    shake.stop();
    gift = gifts[_r.nextInt(gifts.length)];
    pts = 5 + _r.nextInt(11);
    widget.child.bonus[key] = 1;
    app.addPoints(widget.child, pts);
    app.changed();
    Audio.i.sfx('win');
    Audio.i.say(Say.surprise(pts));
    opened = true;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('صندوق المفاجآت')),
      body: Container(
        width: double.infinity,
        color: const Color(0xFFF3E5F5),
        child: Stack(alignment: Alignment.center, children: [
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (opened) ...[
              TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 900), curve: Curves.elasticOut, builder: (_, v, __) => Transform.scale(scale: v, child: Text(gift!, style: const TextStyle(fontSize: 130)))),
              Text('+ $pts ⭐', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text('أحسنت! نلتقي غداً بمفاجأة جديدة', style: TextStyle(fontSize: 18)),
            ] else if (doneToday) ...[
              const Text('📦', style: TextStyle(fontSize: 110)),
              const Text('فتحت صندوق اليوم!\nعد غداً لمفاجأة جديدة 🎁', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ] else ...[
              GestureDetector(
                onTap: _open,
                child: AnimatedBuilder(animation: shake, builder: (_, child) => Transform.rotate(angle: (shake.value - 0.5) * 0.35, child: child), child: const Text('🎁', style: TextStyle(fontSize: 150))),
              ),
              const SizedBox(height: 10),
              const Text('اضغط على الصندوق!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            ],
            const SizedBox(height: 24),
            SizedBox(width: 200, child: BigBtn('رجوع', color: kSky, onTap: () => Navigator.pop(context))),
          ]),
          if (opened) const StarBurst(emoji: '🎉'),
        ]),
      ),
    );
  }
}

// ================= Weekly challenge =================
const _builtinWeekly = [
  {'g': 'g_honey', 'n': 3, 't': 'العب «اجمع العسل» 3 مرات', 'e': '🍯'},
  {'g': 'g_whack', 'n': 3, 't': 'العب «امسك النحلة» 3 مرات', 'e': '🐝'},
  {'g': 'g_simon', 'n': 3, 't': 'العب «لولي تقول» 3 مرات', 'e': '🎵'},
];

int weekId([DateTime? d]) => (d ?? DateTime.now()).difference(DateTime(2024, 1, 1)).inDays ~/ 7;

Map<String, dynamic> currentWeekly(List<Map<String, dynamic>> remote, [int? wk]) {
  final l = remote.isNotEmpty ? remote : _builtinWeekly;
  return l[(wk ?? weekId()) % l.length];
}

/// Card on top of the games list: play a game N times this week, then claim a bonus.
class WeeklyCard extends StatefulWidget {
  final Child child;
  final List<Map<String, dynamic>> remote;
  const WeeklyCard({super.key, required this.child, this.remote = const []});
  @override
  State<WeeklyCard> createState() => _WeeklyCardState();
}

class _WeeklyCardState extends State<WeeklyCard> {
  Timer? tm;
  late final int wk = weekId();
  late final Map<String, dynamic> w = currentWeekly(widget.remote, wk);

  String get baseKey => 'wkb_${wk}_${w['g']}';
  String get claimKey => 'wkc_$wk';

  @override
  void initState() {
    super.initState();
    final c = widget.child;
    c.bonus.putIfAbsent(baseKey, () => (c.played[w['g']] ?? 0) + 1);
    tm = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    tm?.cancel();
    super.dispose();
  }

  int get done => max(0, (widget.child.played[w['g']] ?? 0) - (widget.child.bonus[baseKey]! - 1));

  @override
  Widget build(BuildContext context) {
    final n = (w['n'] as num).toInt();
    final claimed = widget.child.bonus.containsKey(claimKey);
    final ready = done >= n && !claimed;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: ready ? const Color(0xFFFFF59D) : Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: kHoneyDark, width: 2)),
      child: Row(children: [
        Text(claimed ? '🏆' : (w['e'] as String? ?? '⭐'), style: const TextStyle(fontSize: 40)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('تحدي هذا الأسبوع', style: TextStyle(fontWeight: FontWeight.w900, color: kHoneyDark)),
            Text(w['t'] as String, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            if (!claimed) LinearProgressIndicator(value: min(1.0, done / n), minHeight: 8, color: kGreen, backgroundColor: Colors.grey.shade300) else const Text('أنجزت التحدي! عد الأسبوع القادم', style: TextStyle(color: kGreen, fontWeight: FontWeight.bold)),
          ]),
        ),
        if (ready)
          ElevatedButton(
            onPressed: () {
              widget.child.bonus[claimKey] = 1;
              app.addPoints(widget.child, 20);
              app.changed();
              Audio.i.sfx('win');
              Audio.i.say(Say.weeklyDone);
              setState(() {});
            },
            child: const Text('+20 ⭐'),
          ),
      ]),
    );
  }
}
