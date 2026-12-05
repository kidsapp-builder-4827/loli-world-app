import 'package:flutter/material.dart';
import '../content.dart';
import '../main.dart';
import '../store.dart';
import '../widgets.dart';

/// Child view: the surahs the parent chose, with progress. Text only, no verse audio.
/// The parent marks verses memorized from the parent section.
class ChildQuranScreen extends StatelessWidget {
  final Child child;
  const ChildQuranScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<QuranChapter>>(
      future: loadQuran(),
      builder: (context, snap) {
        final chapters = snap.data ?? const <QuranChapter>[];
        final plan = chapters.where((c) => child.quranSurahs.contains(c.n)).toList();
        final done = app.quranPlanDone(child, chapters);
        final total = app.quranPlanTotal(child, chapters);
        return Scaffold(
          appBar: AppBar(title: const Text('القرآن الكريم'), backgroundColor: const Color(0xFF2E7D32)),
          body: Container(
            color: const Color(0xFFF1F8E9),
            child: plan.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('لم يختر والداك سوراً بعد.\nاطلب منهما فتح قسم ولي الأمر واختيار السور.',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 20, color: kBrown)),
                    ),
                  )
                : ListView(padding: const EdgeInsets.all(16), children: [
                    if (total > 0)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(children: [
                            Text('حفظت $done من $total آية', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(value: done / total, minHeight: 12, backgroundColor: Colors.grey.shade300),
                            if (child.quranPrize != null) ...[
                              const SizedBox(height: 8),
                              Text('🎁 جائزتك عند الإتمام: ${child.quranPrize}', style: const TextStyle(fontSize: 16)),
                            ],
                          ]),
                        ),
                      ),
                    for (final ch in plan)
                      Card(
                        child: ListTile(
                          leading: Text(app.quranMemCount(child, ch.n) >= ch.verses.length ? '✅' : '📖',
                              style: const TextStyle(fontSize: 28)),
                          title: Text('سورة ${ch.nameAr}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          subtitle: Text('حفظت ${app.quranMemCount(child, ch.n)} من ${ch.verses.length}'),
                          onTap: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => SurahReadScreen(child: child, chapter: ch))),
                        ),
                      ),
                  ]),
          ),
        );
      },
    );
  }
}

/// Read a surah verse by verse. Text from the verified bundled copy; no audio, no recording.
class SurahReadScreen extends StatelessWidget {
  final Child child;
  final QuranChapter chapter;
  const SurahReadScreen({super.key, required this.child, required this.chapter});

  @override
  Widget build(BuildContext context) {
    final mem = child.quranMem['${chapter.n}'] ?? [];
    return Scaffold(
      appBar: AppBar(title: Text('سورة ${chapter.nameAr}'), backgroundColor: const Color(0xFF2E7D32)),
      body: Container(
        color: const Color(0xFFF1F8E9),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: chapter.verses.length + (chapter.n == 1 ? 0 : 1),
          itemBuilder: (context, i) {
            if (chapter.n != 1 && i == 0) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(quranBasmala() ?? '',
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
              );
            }
            final ay = chapter.n == 1 ? i + 1 : i;
            final done = mem.contains(ay);
            return Card(
              color: done ? const Color(0xFFC8E6C9) : Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CircleAvatar(radius: 16, backgroundColor: const Color(0xFF2E7D32), child: Text('$ay', style: const TextStyle(color: Colors.white))),
                  const SizedBox(width: 10),
                  Expanded(child: Text(chapter.verses[ay - 1], style: const TextStyle(fontSize: 22, height: 1.8))),
                  if (done) const Text('⭐', style: TextStyle(fontSize: 20)),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Parent view: choose the surah plan, set the promised reward, mark verses memorized.
class ParentQuranScreen extends StatefulWidget {
  final Child child;
  const ParentQuranScreen({super.key, required this.child});

  @override
  State<ParentQuranScreen> createState() => _ParentQuranScreenState();
}

class _ParentQuranScreenState extends State<ParentQuranScreen> {
  late final TextEditingController _prize;

  @override
  void initState() {
    super.initState();
    _prize = TextEditingController(text: widget.child.quranPrize ?? '');
  }

  @override
  void dispose() {
    _prize.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.child;
    return FutureBuilder<List<QuranChapter>>(
      future: loadQuran(),
      builder: (context, snap) {
        final chapters = snap.data ?? const <QuranChapter>[];
        return Scaffold(
          appBar: AppBar(title: Text('حفظ القرآن - ${c.name}')),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            const Text('السور المختارة (الفاتحة وقصار السور):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final ch in chapters)
                FilterChip(
                  label: Text(ch.nameAr),
                  selected: c.quranSurahs.contains(ch.n),
                  onSelected: (v) {
                    setState(() {
                      final s = List<int>.from(c.quranSurahs);
                      v ? s.add(ch.n) : s.remove(ch.n);
                      app.setQuranPlan(c, s, _prize.text);
                    });
                  },
                ),
            ]),
            const SizedBox(height: 12),
            TextField(
              controller: _prize,
              decoration: const InputDecoration(
                labelText: 'الجائزة الموعودة عند الإتمام (اختياري)',
                hintText: 'مثال: لعبة جديدة أو نزهة عائلية',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => app.setQuranPlan(c, c.quranSurahs, v),
            ),
            const SizedBox(height: 6),
            const Text('التطبيق يتابع التقدم ويحتفل فقط. الجائزة يقدمها الوالدان، ولا يُسجَّل صوت الطفل أبداً.',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
            const Divider(height: 30),
            for (final ch in chapters.where((x) => c.quranSurahs.contains(x.n)))
              Card(
                child: ExpansionTile(
                  leading: Text(app.quranMemCount(c, ch.n) >= ch.verses.length ? '✅' : '📖', style: const TextStyle(fontSize: 24)),
                  title: Text('سورة ${ch.nameAr} (${app.quranMemCount(c, ch.n)}/${ch.verses.length})'),
                  children: [
                    for (var ay = 1; ay <= ch.verses.length; ay++)
                      CheckboxListTile(
                        dense: true,
                        value: (c.quranMem['${ch.n}'] ?? []).contains(ay),
                        title: Text(ch.verses[ay - 1], style: const TextStyle(fontSize: 17, height: 1.6)),
                        secondary: Text('$ay'),
                        onChanged: (_) => setState(() => app.toggleQuranVerse(c, ch, ay)),
                      ),
                  ],
                ),
              ),
          ]),
        );
      },
    );
  }
}
