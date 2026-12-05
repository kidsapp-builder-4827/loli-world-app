import 'dart:async';
import 'package:flutter/scheduler.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import '../content.dart';
import '../main.dart';
import '../store.dart';
import '../spoken.dart';
import '../voice.dart';
import '../widgets.dart';
import 'arcade.dart';
import 'magic.dart';
import 'coloring.dart';
import '../packs.dart';

final _rng = Random();

void openGame(BuildContext context, Child child, GameDef g, {bool replace = false}) {
  child.played[g.id] = (child.played[g.id] ?? 0) + 1;
  app.like(child, g.tags);
  final lvl = app.gameLvl(child, g.id);
  Widget w;
  switch (g.type) {
    case 'memory':
      w = MemoryGame(child: child, lvl: lvl, gameId: g.id);
      break;
    case 'bubbles':
      w = BubblesGame(child: child, lvl: lvl, gameId: g.id);
      break;
    case 'odd':
      w = OddGame(child: child, lvl: lvl, gameId: g.id);
      break;
    case 'order':
      w = OrderGame(child: child, lvl: lvl, gameId: g.id);
      break;
    case 'honey':
      w = HoneyCatch(child: child, lvl: lvl, gameId: g.id);
      break;
    case 'whack':
      w = WhackBee(child: child, lvl: lvl, gameId: g.id);
      break;
    case 'count':
      w = CountGame(child: child, lvl: lvl, gameId: g.id);
      break;
    case 'simon':
      w = SimonGame(child: child, lvl: lvl, gameId: g.id);
      break;
    case 'chest':
      w = ChestScreen(child: child);
      break;
    case 'coloring':
      w = ColoringScreen(child: child);
      break;
    case 'magic':
      w = MagicScreen(child: child);
      break;
    default:
      w = QuizRunner(child: child, title: g.title, subject: g.subject, questions: app.drawQuestions(child, g.subject, child.lvl(g.subject), 6));
  }
  final page = MaterialPageRoute(builder: (_) => _RestartWrap(child: child, game: g, inner: w));
  if (replace) {
    Navigator.pushReplacement(context, page);
  } else {
    Navigator.push(context, page);
  }
}

/// Puts a "start over from level 1" button on top of every game.
class _RestartWrap extends StatelessWidget {
  final Child child;
  final GameDef game;
  final Widget inner;
  const _RestartWrap({required this.child, required this.game, required this.inner});
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Stack(children: [
      inner,
      Positioned(
        top: top + 4, left: 4,
        child: Material(
          color: Colors.transparent,
          child: IconButton(
            key: const ValueKey('restart-game'),
            tooltip: 'ابدأ اللعبة من البداية',
            icon: const CircleAvatar(radius: 18, backgroundColor: Colors.white70, child: Icon(Icons.restart_alt, color: Colors.black87, size: 24)),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (d) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: AlertDialog(
                    title: const Text('نبدأ من البداية؟'),
                    content: const Text('هترجع اللعبة للمستوى الأول من جديد.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('لا')),
                      TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('أيوه، من الأول')),
                    ],
                  ),
                ),
              );
              if (ok == true && context.mounted) {
                app.resetGame(child, game.subject);
                openGame(context, child, game, replace: true);
              }
            },
          ),
        ),
      ),
    ]);
  }
}

class GameList extends StatelessWidget {
  final Child child;
  const GameList({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final list = games.where((g) => g.type != 'quiz' ? child.subjects.contains(g.subject) : child.subjects.contains(g.subject) && (g.subject != 'religion' || app.religion)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('الألعاب')),
      body: Column(children: [
        WeeklyCard(child: child, remote: Packs.weekly),
        Expanded(child: GridView.count(
        padding: const EdgeInsets.all(14), crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12,
        children: [
          for (int i = 0; i < list.length; i++)
            Tile(list[i].title, list[i].emoji, Colors.primaries[(i * 2 + 1) % Colors.primaries.length].shade400, () => openGame(context, child, list[i]),
                badge: list[i].type == 'quiz' ? 'مستوى ${child.lvl(list[i].subject)}' : null, size: 46),
        ],
      )),
      ]),
    );
  }
}

/// Runs a list of multiple-choice questions. Pops with the number of correct answers.
class QuizRunner extends StatefulWidget {
  final Child child;
  final String title, subject;
  final List<Q> questions;
  final bool record;
  const QuizRunner({super.key, required this.child, required this.title, required this.subject, required this.questions, this.record = true});
  @override
  State<QuizRunner> createState() => _QuizRunnerState();
}

class _QuizRunnerState extends State<QuizRunner> {
  int i = 0, ok = 0;
  int? picked;
  String msg = '';
  bool done = false, burst = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _speak());
  }

  void _speak() {
    if (widget.questions.isEmpty || i >= widget.questions.length) return;
    final q = widget.questions[i];
    Audio.i.say(q.speak ?? q.prompt, l: q.speakLang ?? 'ar', clip: q.speak ?? q.clipPrompt());
  }

  bool listening = false;

  Future<void> _voice() async {
    if (picked != null || listening) return;
    await Audio.i.stop();
    setState(() => listening = true);
    final r = await Voice.listenOnce();
    if (!mounted) return;
    setState(() => listening = false);
    if (picked != null) return;
    final q = widget.questions[i];
    final k = r.error == null ? matchOption(r.text, q.options) : -1;
    if (k >= 0) {
      pick(k);
    } else {
      setState(() => msg = r.error == 'permission'
          ? 'محتاجين إذن الميكروفون من ولي الأمر'
          : (r.error == 'unavailable' || r.error == 'offline')
              ? 'الصوت مش متاح على الجهاز ده دلوقتي، اضغط الإجابة'
              : 'ما سمعتش كويس، جرّب تاني');
    }
  }

  void pick(int k) {
    if (picked != null) return;
    final q = widget.questions[i];
    final good = k == q.answer;
    setState(() {
      picked = k;
      msg = beeLine(widget.child.name, good, _rng);
      burst = good;
      if (good) ok++;
    });
    Audio.i.sfx(good ? 'correct' : 'wrong');
    Audio.i.feedback(good, msg);
    if (widget.record) app.recordAnswer(widget.child, q.subject, good);
    Timer(const Duration(milliseconds: 1700), () {
      if (!mounted) return;
      if (i + 1 >= widget.questions.length) {
        Audio.i.sfx('win');
        setState(() => done = true);
      } else {
        setState(() {
          i++;
          picked = null;
          msg = '';
          burst = false;
        });
        _speak();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.child;
    if (widget.questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Bee(size: 120),
          const Text('الأسئلة غير متاحة الآن. جرّب مرة أخرى بعد قليل', style: TextStyle(fontSize: 20)),
          const SizedBox(height: 16),
          SizedBox(width: 240, child: BigBtn('رجوع', onTap: () => Navigator.pop(context, 0))),
        ])),
      );
    }
    if (done) {
      final stars = ok >= widget.questions.length - 1 ? 3 : (ok >= widget.questions.length / 2 ? 2 : 1);
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Bee(size: 150, bow: c.gender == 'f'),
            Text('⭐' * stars, style: const TextStyle(fontSize: 54)),
            Text('أجبت $ok من ${widget.questions.length} بشكل صحيح', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            SizedBox(width: 240, child: BigBtn('رجوع', onTap: () => Navigator.pop(context, ok))),
          ]),
        ),
      );
    }
    final q = widget.questions[i];
    final cols = q.options.length > 3 ? 2 : 1;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: [Padding(padding: const EdgeInsets.all(12), child: Text('${i + 1}/${widget.questions.length}', style: const TextStyle(fontSize: 18)))]),
      body: Stack(alignment: Alignment.center, children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(children: [
            Row(children: [
              Bee(size: 70, bow: c.gender == 'f'),
              Expanded(child: Text(msg.isEmpty ? q.prompt : msg, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kBrown))),
              IconButton(onPressed: _speak, icon: const Icon(Icons.volume_up, size: 34, color: kHoneyDark)),
            ]),
            if (msg.isNotEmpty) Text(q.prompt, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 6),
            if (q.visual != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                child: q.visual!.startsWith('#')
                    ? Center(child: Container(width: 90, height: 90, decoration: BoxDecoration(color: hexColor(q.visual!), shape: BoxShape.circle)))
                    : Text(q.visual!, textAlign: TextAlign.center, style: TextStyle(fontSize: q.visual!.length > 8 ? 34 : 70)),
              ),
            if (app.voiceAnswers && canAnswerByVoice(q.options, q.emojiOptions))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SizedBox(width: 260, child: BigBtn(listening ? 'بسمعك...' : 'قل الإجابة', emoji: '🎤', color: listening ? Colors.redAccent : kSky, onTap: listening ? null : _voice)),
              ),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.count(
                crossAxisCount: cols, childAspectRatio: cols == 1 ? 4.4 : 2.2, mainAxisSpacing: 10, crossAxisSpacing: 10,
                children: [
                  for (int k = 0; k < q.options.length; k++)
                    Material(
                      color: picked == null ? Colors.primaries[(k * 3 + 2) % Colors.primaries.length].shade400 : (k == q.answer ? kGreen : (k == picked ? Colors.red.shade300 : Colors.grey.shade400)),
                      borderRadius: BorderRadius.circular(22),
                      elevation: 4,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () => pick(k),
                        child: Center(child: Padding(padding: const EdgeInsets.all(6), child: Text(q.options[k], textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: q.emojiOptions ? 44 : 24, fontWeight: FontWeight.bold)))),
                      ),
                    ),
                ],
              ),
            ),
          ]),
        ),
        if (burst) const StarBurst(),
      ]),
    );
  }
}

// ---------------- Memory ----------------
class MemoryGame extends StatefulWidget {
  final Child child;
  final int lvl;
  final String gameId;
  const MemoryGame({super.key, required this.child, this.lvl = 1, this.gameId = ''});
  @override
  State<MemoryGame> createState() => _MemoryGameState();
}

class _MemoryGameState extends State<MemoryGame> {
  late List<String> cards;
  late List<bool> open, matched;
  int? first;
  bool lock = false;
  int moves = 0;

  @override
  void initState() {
    super.initState();
    final tops = app.topInterests(widget.child).where(emojiPools.containsKey).toList();
    final pool = List<String>.from(emojiPools[tops.isNotEmpty ? tops.first : 'animals']!)..shuffle(_rng);
    final pairs = [4, 6, 8, 10, 12][widget.lvl - 1];
    cards = [...pool.take(pairs), ...pool.take(pairs)]..shuffle(_rng);
    open = List.filled(cards.length, false);
    matched = List.filled(cards.length, false);
  }

  void tap(int k) {
    if (lock || open[k] || matched[k]) return;
    Audio.i.sfx('tap');
    setState(() => open[k] = true);
    if (first == null) {
      first = k;
      return;
    }
    moves++;
    final a = first!;
    first = null;
    if (cards[a] == cards[k]) {
      matched[a] = matched[k] = true;
      Audio.i.sfx('star');
      if (matched.every((m) => m)) {
        app.recordAnswer(widget.child, 'logic', true);
        app.addPoints(widget.child, 20);
        Audio.i.sfx('win');
        final up = app.gameLevelUp(widget.child, widget.gameId);
        Audio.i.say(up > 0 ? Say.levelUp(up) : Say.pairsDone);
      }
      setState(() {});
    } else {
      lock = true;
      Timer(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        setState(() {
          open[a] = open[k] = false;
          lock = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = matched.every((m) => m);
    return Scaffold(
      appBar: AppBar(title: const Text('لعبة الذاكرة')),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Text(all ? '🎉 أحسنت! بعدد $moves محاولة' : 'ابحث عن الصور المتشابهة', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Expanded(
            child: GridView.count(
              crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10,
              children: [
                for (int k = 0; k < cards.length; k++)
                  Material(
                    color: open[k] || matched[k] ? Colors.white : kHoneyDark,
                    borderRadius: BorderRadius.circular(18),
                    elevation: 3,
                    child: InkWell(onTap: () => tap(k), child: Center(child: Text(open[k] || matched[k] ? cards[k] : '🐝', style: const TextStyle(fontSize: 44)))),
                  ),
              ],
            ),
          ),
          if (all) BigBtn('العب مرة أخرى', onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MemoryGame(child: widget.child, lvl: app.gameLvl(widget.child, widget.gameId), gameId: widget.gameId)))),
        ]),
      ),
    );
  }
}

// ---------------- Balloon pop ----------------
class BubblesGame extends StatefulWidget {
  final Child child;
  final int lvl;
  final String gameId;
  const BubblesGame({super.key, required this.child, this.lvl = 1, this.gameId = ''});
  @override
  State<BubblesGame> createState() => _BubblesGameState();
}

class _Balloon {
  String label;
  double x, y, speed;
  Color color;
  bool target;
  _Balloon(this.label, this.x, this.y, this.speed, this.color, this.target);
}

class _BubblesGameState extends State<BubblesGame> with SingleTickerProviderStateMixin {
  late final Ticker _tick;
  final List<_Balloon> bs = [];
  String target = '';
  int score = 0, miss = 0;
  int get goal => [8, 10, 12, 14, 16][widget.lvl - 1];
  Duration _last = Duration.zero;
  double spawn = 0;
  bool numbers = false, over = false;
  static const _letters = ['أ', 'ب', 'ت', 'ث', 'ج', 'ح', 'د', 'ر', 'س', 'ش', 'ع', 'م', 'ن', 'ه', 'و'];

  @override
  void initState() {
    super.initState();
    numbers = widget.child.band == 1 ? _rng.nextBool() : false;
    _newTarget();
    _tick = createTicker(_onTick)..start();
  }

  void _newTarget() {
    if (numbers) {
      target = '${1 + _rng.nextInt(9)}';
    } else {
      target = _letters[_rng.nextInt(_letters.length)];
    }
    Audio.i.say(numbers ? Say.pressNumber(target) : Say.pressLetter(target));
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  void _onTick(Duration d) {
    final dt = (d - _last).inMilliseconds / 1000.0;
    _last = d;
    if (over || dt > 0.5) return;
    spawn -= dt;
    if (spawn <= 0) {
      spawn = [1.0, 0.85, 0.7, 0.55, 0.45][widget.lvl - 1];
      final pool = numbers ? List.generate(9, (i) => '${i + 1}') : _letters;
      final isT = _rng.nextInt(3) == 0;
      final lab = isT ? target : pool[_rng.nextInt(pool.length)];
      bs.add(_Balloon(lab, 0.08 + _rng.nextDouble() * 0.76, 1.05, [0.16, 0.2, 0.24, 0.3, 0.36][widget.lvl - 1] + _rng.nextDouble() * 0.08, Colors.primaries[_rng.nextInt(Colors.primaries.length)].shade300, lab == target));
    }
    for (final b in bs) {
      b.y -= b.speed * dt;
    }
    bs.removeWhere((b) => b.y < -0.2);
    setState(() {});
  }

  void popB(_Balloon b) {
    Audio.i.sfx('pop');
    bs.remove(b);
    if (b.label == target) {
      score++;
      app.recordAnswer(widget.child, numbers ? 'math' : 'arabic', true);
      if (score >= goal) {
        over = true;
        Audio.i.sfx('win');
        final up = app.gameLevelUp(widget.child, widget.gameId);
        Audio.i.say(up > 0 ? Say.levelUp(up) : Say.champion);
      } else if (score % 3 == 0) {
        _newTarget();
      }
    } else {
      miss++;
      app.recordAnswer(widget.child, numbers ? 'math' : 'arabic', false);
      Audio.i.sfx('wrong');
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('فرقعة البالونات   $score/$goal')),
      body: LayoutBuilder(builder: (ctx, cons) {
        final w = cons.maxWidth, h = cons.maxHeight;
        return Container(
          color: const Color(0xFFE1F5FE),
          child: Stack(children: [
            Positioned(top: 8, left: 0, right: 0, child: Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)), child: Text(numbers ? 'اضغط الرقم  $target' : 'اضغط الحرف  $target', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900))))),
            for (final b in bs)
              Positioned(
                left: b.x * (w - 90), top: b.y * h,
                child: GestureDetector(onTap: () => popB(b), child: Container(width: [86.0, 80.0, 74.0, 68.0, 62.0][widget.lvl - 1], height: [100.0, 93.0, 86.0, 79.0, 72.0][widget.lvl - 1], alignment: Alignment.center, decoration: BoxDecoration(color: b.color, borderRadius: BorderRadius.circular(50)), child: Text(b.label, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white)))),
              ),
            if (over)
              Center(child: Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)), child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('🎉', style: TextStyle(fontSize: 70)),
                const Text('أحسنت!', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                SizedBox(width: 200, child: BigBtn('رجوع', onTap: () => Navigator.pop(context))),
              ]))),
          ]),
        );
      }),
    );
  }
}

// ---------------- Odd one out ----------------
class OddGame extends StatefulWidget {
  final Child child;
  final int lvl;
  final String gameId;
  const OddGame({super.key, required this.child, this.lvl = 1, this.gameId = ''});
  @override
  State<OddGame> createState() => _OddGameState();
}

class _OddGameState extends State<OddGame> {
  int round = 0, score = 0, odd = 0;
  late List<String> grid;
  bool burst = false;

  @override
  void initState() {
    super.initState();
    _make();
  }

  void _make() {
    final keys = emojiPools.keys.toList();
    final tops = app.topInterests(widget.child).where(emojiPools.containsKey).toList();
    final k = tops.isNotEmpty && _rng.nextBool() ? tops[_rng.nextInt(tops.length)] : keys[_rng.nextInt(keys.length)];
    final pool = List<String>.from(emojiPools[k]!)..shuffle(_rng);
    final n = [6, 9, 12, 16, 20][widget.lvl - 1];
    grid = List.filled(n, pool[0]);
    odd = _rng.nextInt(n);
    grid[odd] = pool[1];
    burst = false;
    Audio.i.say(Say.oddPrompt);
  }

  void tap(int k) {
    if (burst) return;
    final ok = k == odd;
    Audio.i.sfx(ok ? 'correct' : 'wrong');
    app.recordAnswer(widget.child, 'logic', ok);
    if (ok) {
      score++;
      setState(() => burst = true);
      Timer(const Duration(milliseconds: 1000), () {
        if (!mounted) return;
        if (++round >= 5) {
          final up = app.gameLevelUp(widget.child, widget.gameId);
          if (up > 0) Audio.i.say(Say.levelUp(up));
          Navigator.pop(context);
        } else {
          setState(_make);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('اكتشف المختلف   ${round + 1}/5')),
      body: Stack(alignment: Alignment.center, children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: GridView.count(
            crossAxisCount: grid.length > 12 ? 4 : 3, mainAxisSpacing: 10, crossAxisSpacing: 10,
            children: [for (int k = 0; k < grid.length; k++) Material(color: Colors.white, borderRadius: BorderRadius.circular(18), elevation: 2, child: InkWell(onTap: () => tap(k), child: Center(child: Text(grid[k], style: TextStyle(fontSize: grid.length > 12 ? 32 : 46)))))],
          ),
        ),
        if (burst) const StarBurst(),
      ]),
    );
  }
}

// ---------------- Order the events ----------------
class OrderGame extends StatefulWidget {
  final Child child;
  final int lvl;
  final String gameId;
  const OrderGame({super.key, required this.child, this.lvl = 1, this.gameId = ''});
  @override
  State<OrderGame> createState() => _OrderGameState();
}

class _OrderGameState extends State<OrderGame> {
  late List<int> shuffled;
  late List<String> set;
  final List<int> chosen = [];
  int round = 0;

  @override
  void initState() {
    super.initState();
    _make();
  }

  int get steps => set.length ~/ 2;

  void _make() {
    set = (widget.lvl >= 5 ? orderSets5 : widget.lvl >= 3 ? orderSets4 : orderSets)[_rng.nextInt(widget.lvl >= 5 ? orderSets5.length : widget.lvl >= 3 ? orderSets4.length : orderSets.length)];
    shuffled = [for (var i = 0; i < steps; i++) i]..shuffle(_rng);
    chosen.clear();
    Audio.i.say(Say.orderPrompt);
  }

  void tap(int k) {
    if (chosen.contains(k)) return;
    Audio.i.sfx('tap');
    if (k == chosen.length) {
      setState(() => chosen.add(k));
      app.recordAnswer(widget.child, 'logic', true);
      if (chosen.length == steps) {
        Audio.i.sfx('win');
        Timer(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          if (++round >= 3) {
            final up = app.gameLevelUp(widget.child, widget.gameId);
            if (up > 0) Audio.i.say(Say.levelUp(up));
            Navigator.pop(context);
          } else {
            setState(_make);
          }
        });
      }
    } else {
      Audio.i.sfx('wrong');
      app.recordAnswer(widget.child, 'logic', false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('رتّب الأحداث   ${round + 1}/3')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          const Text('اضغط الأحداث بالترتيب الصحيح', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(children: [for (int s = 0; s < steps; s++) Expanded(child: Container(margin: const EdgeInsets.all(4), height: 90, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kHoneyDark, width: 2)), child: Center(child: Text(s < chosen.length ? set[chosen[s] * 2 + 1] : '${s + 1}', style: TextStyle(fontSize: steps > 3 ? 28 : 40)))))]),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(children: [
              for (final k in shuffled)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: BigBtn(set[k * 2], emoji: set[k * 2 + 1], color: chosen.contains(k) ? Colors.grey : Colors.primaries[(k * 5 + 3) % Colors.primaries.length].shade400, height: 74, font: 22, onTap: () => tap(k)),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
