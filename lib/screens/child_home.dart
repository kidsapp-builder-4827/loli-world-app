import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../content.dart';
import '../persona.dart';
import '../main.dart';
import '../store.dart';
import '../widgets.dart';
import 'companion.dart';
import 'contests.dart';
import 'games.dart';
import 'stories.dart';
import 'bedtime.dart';
import 'cert.dart';
import 'quran.dart';
import '../packs.dart';
import '../spoken.dart';
import '../voice.dart';

Child? childById(String id) {
  for (final c in app.children) {
    if (c.id == id) return c;
  }
  return null;
}

class ChildGate extends StatefulWidget {
  final String childId;
  const ChildGate({super.key, required this.childId});
  @override
  State<ChildGate> createState() => _ChildGateState();
}

class _ChildGateState extends State<ChildGate> with WidgetsBindingObserver {
  Timer? _t;
  bool _fg = true;
  String? _block;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final c = childById(widget.childId)!;
    Persona.use(c.name, c.gender);
    _block = app.blockReason(c);
    _t = Timer.periodic(const Duration(seconds: 5), (_) {
      final ch = childById(widget.childId);
      if (ch == null || !mounted) return;
      final b = app.blockReason(ch);
      if (b == null && _fg) app.tick(ch, 5);
      if (b != _block) setState(() => _block = b);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) => _fg = s == AppLifecycleState.resumed;

  @override
  void dispose() {
    _t?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    Audio.i.stop();
    super.dispose();
  }

  void unlock() {
    final c = childById(widget.childId)!;
    final pin = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رمز ولي الأمر'),
        content: TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, maxLength: 4),
        actions: [
          TextButton(
            onPressed: () {
              if (app.checkPin(pin.text)) {
                c.bonus[dayKey()] = (c.bonus[dayKey()] ?? 0) + 900;
                app.changed();
                Navigator.pop(ctx);
                setState(() => _block = app.blockReason(c));
                if (_block != null) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('التطبيق ما زال في وقت الراحة. عدّل أوقات القفل من قسم ولي الأمر.')));
                }
              }
            },
            child: const Text('زيادة 15 دقيقة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = childById(widget.childId);
    if (c == null) return const Scaffold();
    if (_block != null) {
      return Scaffold(
        body: Container(
          color: const Color(0xFF283593),
          child: SafeArea(
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('😴', style: TextStyle(fontSize: 90)),
                Padding(padding: const EdgeInsets.all(16), child: Text(_block!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold))),
                const Text('إلى اللقاء يا بطل! سنلعب غداً', style: TextStyle(color: Colors.white70, fontSize: 18)),
                const SizedBox(height: 30),
                SizedBox(width: 260, child: BigBtn('ولي الأمر', emoji: '🔒', color: kBrown, onTap: unlock)),
                const SizedBox(height: 12),
                TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('خروج', style: TextStyle(color: Colors.white, fontSize: 18))),
              ]),
            ),
          ),
        ),
      );
    }
    return ChildHome(child: c);
  }
}

class ChildHome extends StatelessWidget {
  final Child child;
  const ChildHome({super.key, required this.child});

  Widget _recommended(BuildContext context) {
    final tops = app.topInterests(child);
    final allowed = child.subjects.where((s) => s != 'religion' || app.religion).toSet();
    final st = app.visibleStories.where((s) => allowed.contains(s.subject) && s.tags.any(tops.contains)).toList();
    final gm = games.where((g) => allowed.contains(g.subject) && g.tags.any(tops.contains)).toList();
    if (tops.isEmpty || (st.isEmpty && gm.isEmpty)) return const SizedBox();
    final r = Random(DateTime.now().day + child.points ~/ 50);
    final items = <Widget>[];
    if (st.isNotEmpty) {
      final s = st[r.nextInt(st.length)];
      items.add(Expanded(child: SizedBox(height: 110, child: Tile(s.title, s.emoji, kPurple, () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoryReader(child: child, story: s))), size: 34))));
    }
    if (gm.isNotEmpty) {
      final g = gm[r.nextInt(gm.length)];
      if (items.isNotEmpty) items.add(const SizedBox(width: 10));
      items.add(Expanded(child: SizedBox(height: 110, child: Tile(g.title, g.emoji, kGreen, () => openGame(context, child, g), size: 34))));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(child.band == 1 ? '⭐ اخترنا لك' : '⭐ مقترح لك حسب اهتماماتك', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kBrown)),
      const SizedBox(height: 6),
      Row(children: items),
      const SizedBox(height: 12),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final young = child.band == 1;
        final season = currentSeason(Packs.season);
        final quranHit = app.consumeQuranCelebration();
        if (quranHit != null && quranHit > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final line = quranHit == 3 ? Say.quranPlanDone : (quranHit == 2 ? Say.quranSurahDone : Say.quranPraise);
            Audio.i.say(line);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              duration: const Duration(seconds: 4),
              content: Text('🕌 $line', style: const TextStyle(fontSize: 18)),
            ));
          });
        }
        final streakHit = app.consumeStreakCelebration();
        if (streakHit != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Audio.i.say(Say.streakLine(streakHit));
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              duration: const Duration(seconds: 4),
              content: Text('${stickerMilestones[streakHit]![0]} ${Say.streakLine(streakHit)}', style: const TextStyle(fontSize: 18)),
            ));
          });
        }
        final bg = young ? const [Color(0xFFFFF176), Color(0xFFFFCCBC)] : const [Color(0xFFB3E5FC), Color(0xFFFFF8E1)];
        void go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
        final tiles = <Widget>[
          Tile('القصص', '📖', kPurple, () => go(StoryList(child: child)), size: young ? 56 : 44),
          Tile('الألعاب', '🎮', kGreen, () => go(GameList(child: child)), size: young ? 56 : 44),
          Tile('المسابقات', '🏆', kHoneyDark, () => go(ContestsScreen(child: child)), size: young ? 56 : 44),
          if (child.companionOn) Tile('لولي صديقي', '🐝', kPink, () => go(CompanionScreen(child: child)), size: young ? 56 : 44),
          Tile('إنجازاتي', '🏅', kSky, () => go(ProgressScreen(child: child)), size: young ? 56 : 44),
          if (!young) Tile('المواد', '📚', Colors.teal, () => go(SubjectsScreen(child: child)), size: 44),
          Tile('وقت النوم', '🌙', const Color(0xFF3949AB), () => go(BedtimeScreen(child: child)), size: young ? 56 : 44),
          if (app.religion) Tile('القرآن', '🕌', const Color(0xFF2E7D32), () => go(ChildQuranScreen(child: child)), size: young ? 56 : 44),
        ];
        return Scaffold(
          body: Container(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: bg)),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Bee(size: young ? 100 : 80, bow: child.gender == 'f'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(young ? 'أهلاً ${child.name}!' : 'مرحباً ${child.name}', style: TextStyle(fontSize: young ? 30 : 24, fontWeight: FontWeight.w900, color: kBrown)),
                        Text(young ? 'لولي الصغير' : 'لولي المستكشف', style: const TextStyle(fontSize: 15, color: kBrown)),
                        Row(children: [
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                            child: Text('⭐ ${child.points}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          ),
                          if (child.streak > 0) ...[
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => go(StickersScreen(child: child)),
                              child: Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                                child: Text('🔥 ${child.streak}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ]),
                      ]),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.logout, size: 30, color: kBrown),
                      tooltip: 'خروج',
                    ),
                  ]),
                  if (child.overAge)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.orange.shade100, borderRadius: BorderRadius.circular(12)),
                      child: const Text('تجاوزت الفئة العمرية 3-8. سنعرض لولي الأمر ملاحظة.', style: TextStyle(fontSize: 13)),
                    ),
                  if (season != null)
                    GestureDetector(
                      onTap: () {
                        Audio.i.say(season.id == 'ramadan' ? Say.ramadanGreet : Say.eidGreet);
                        go(StoryList(child: child));
                      },
                      child: Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: const Color(0xFF2E7D32), borderRadius: BorderRadius.circular(12)),
                        child: Text('${season.emoji} ${season.title}', style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  const SizedBox(height: 10),
                  _recommended(context),
                  Expanded(child: GridView.count(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, children: tiles)),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

class SubjectsScreen extends StatelessWidget {
  final Child child;
  const SubjectsScreen({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final subs = child.subjects.where((s) => s != 'religion' || app.religion).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('المواد')),
      body: GridView.count(
        padding: const EdgeInsets.all(14), crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12,
        children: [
          for (final s in subs)
            Tile(subjectNames[s]!, subjectEmoji[s]!, Colors.primaries[subs.indexOf(s) % Colors.primaries.length].shade400, () {
              final g = games.firstWhere((g) => g.subject == s && g.type == 'quiz');
              openGame(context, child, g);
            }, badge: 'مستوى ${child.lvl(s)}', size: 44),
        ],
      ),
    );
  }
}

class ProgressScreen extends StatelessWidget {
  final Child child;
  const ProgressScreen({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إنجازاتي')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: Bee(size: 110, bow: child.gender == 'f')),
        Center(child: Text('⭐ ${child.points} نقطة', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900))),
        const SizedBox(height: 10),
        const Text('شاراتي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        if (child.badges.isEmpty) const Text('العب وتعلّم لتحصل على شارات جميلة!', style: TextStyle(fontSize: 16)),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final b in child.badges)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(badgeNames[b]?[0] ?? '🏅', style: const TextStyle(fontSize: 40)),
                Text(badgeNames[b]?[1] ?? b, style: const TextStyle(fontSize: 13)),
              ]),
            ),
        ]),
        const SizedBox(height: 16),
        const Text('مستوياتي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        for (final s in child.subjects.where((s) => s != 'religion' || app.religion))
          ListTile(
            leading: Text(subjectEmoji[s]!, style: const TextStyle(fontSize: 30)),
            title: Text(subjectNames[s]!),
            subtitle: LinearProgressIndicator(value: child.lvl(s) / 3, minHeight: 10, borderRadius: BorderRadius.circular(6), color: kGreen),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${child.lvl(s)}/3', style: const TextStyle(fontSize: 18)),
              if (child.lvl(s) >= 2)
                IconButton(
                  icon: const Text('🎓', style: TextStyle(fontSize: 24)),
                  tooltip: 'شهادة',
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CertScreen(child: child, title: subjectNames[s]!, level: child.lvl(s)))),
                ),
            ]),
          ),
        Text('قصص قرأتها: ${child.storiesRead.length}', style: const TextStyle(fontSize: 16)),
      ]),
    );
  }
}


/// The sticker album: streak stickers, earned in color, locked in grey.
class StickersScreen extends StatelessWidget {
  final Child child;
  const StickersScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final days = stickerMilestones.keys.toList()..sort();
    return Scaffold(
      appBar: AppBar(title: const Text('ألبوم الملصقات')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: Text('🔥 ${child.streak} يوم متتالٍ', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900))),
        const SizedBox(height: 6),
        const Center(child: Text('العب كل يوم لتجمع كل الملصقات!', style: TextStyle(fontSize: 16))),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.1,
          children: [
            for (final d in days)
              Builder(builder: (context) {
                final earned = child.stickers.contains('streak_$d');
                final m = stickerMilestones[d]!;
                return Container(
                  decoration: BoxDecoration(
                    color: earned ? Colors.amber.shade50 : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: earned ? kHoneyDark : Colors.grey.shade400, width: 2),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(m[0], style: TextStyle(fontSize: 52, color: earned ? null : Colors.grey)),
                    Text(m[1], style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: earned ? kBrown : Colors.grey)),
                    Text('$d أيام متتالية', style: TextStyle(fontSize: 13, color: earned ? kBrown : Colors.grey)),
                  ]),
                );
              }),
          ],
        ),
      ]),
    );
  }
}
