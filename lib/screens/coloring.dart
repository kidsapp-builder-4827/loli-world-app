import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import '../main.dart';
import '../store.dart';
import '../spoken.dart';
import '../widgets.dart';

/// One fillable region of a coloring picture, in a 100x100 coordinate space.
class PicPart {
  final String name;
  final Path Function() build;
  const PicPart(this.name, this.build);
}

Path _oval(double x, double y, double w, double h) => Path()..addOval(Rect.fromLTWH(x, y, w, h));
Path _circle(double cx, double cy, double r) => Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
Path _rect(double x, double y, double w, double h, [double r = 0]) => Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)));
Path _poly(List<List<double>> pts) {
  final p = Path()..moveTo(pts[0][0], pts[0][1]);
  for (int i = 1; i < pts.length; i++) {
    p.lineTo(pts[i][0], pts[i][1]);
  }
  return p..close();
}

class ColorPic {
  final String name, emoji;
  final List<PicPart> parts;
  const ColorPic(this.name, this.emoji, this.parts);
}

final colorPics = <ColorPic>[
  ColorPic('النحلة لولي', '🐝', [
    PicPart('الجناح الأيمن', () => _oval(52, 22, 30, 22)),
    PicPart('الجناح الأيسر', () => _oval(18, 22, 30, 22)),
    PicPart('الجسم', () => _oval(28, 38, 44, 40)),
    PicPart('الخط الأول', () => _rect(38, 40, 8, 36)),
    PicPart('الخط الثاني', () => _rect(54, 40, 8, 36)),
    PicPart('الرأس', () => _circle(50, 30, 14)),
  ]),
  ColorPic('الفراشة', '🦋', [
    PicPart('الجناح العلوي الأيمن', () => _oval(50, 18, 34, 30)),
    PicPart('الجناح العلوي الأيسر', () => _oval(16, 18, 34, 30)),
    PicPart('الجناح السفلي الأيمن', () => _oval(52, 50, 28, 26)),
    PicPart('الجناح السفلي الأيسر', () => _oval(20, 50, 28, 26)),
    PicPart('الجسم', () => _oval(44, 20, 12, 56)),
  ]),
  ColorPic('الزهرة', '🌸', [
    PicPart('بتلة فوق', () => _oval(40, 10, 20, 22)),
    PicPart('بتلة يمين', () => _oval(62, 26, 20, 22)),
    PicPart('بتلة يسار', () => _oval(18, 26, 20, 22)),
    PicPart('بتلة تحت يمين', () => _oval(54, 44, 20, 20)),
    PicPart('بتلة تحت يسار', () => _oval(26, 44, 20, 20)),
    PicPart('القلب', () => _circle(50, 38, 11)),
    PicPart('الساق', () => _rect(47, 60, 6, 30)),
    PicPart('الورقة', () => _oval(53, 72, 20, 12)),
  ]),
  ColorPic('القمر والنجمة', '🌙', [
    PicPart('القمر', () {
      final p = Path();
      p.addArc(Rect.fromCircle(center: const Offset(48, 45), radius: 30), pi / 2, 3 * pi / 2);
      p.addArc(Rect.fromCircle(center: const Offset(58, 45), radius: 24), 3 * pi / 4, -4 * pi / 4 + 2 * pi);
      return p..close();
    }),
    PicPart('النجمة', () => _poly(const [
      [78, 14], [82, 24], [92, 24], [84, 30], [87, 40], [78, 34], [69, 40], [72, 30], [64, 24], [74, 24],
    ])),
    PicPart('السحابة', () => _rect(18, 70, 64, 18, 9)),
  ]),
  ColorPic('الصاروخ', '🚀', [
    PicPart('الرأس', () => _poly(const [[50, 8], [62, 30], [38, 30]])),
    PicPart('الجسم', () => _rect(38, 30, 24, 36, 6)),
    PicPart('النافذة', () => _circle(50, 44, 7)),
    PicPart('الجناح الأيمن', () => _poly(const [[62, 50], [76, 72], [62, 72]])),
    PicPart('الجناح الأيسر', () => _poly(const [[38, 50], [24, 72], [38, 72]])),
    PicPart('اللهب', () => _poly(const [[44, 68], [56, 68], [50, 92]])),
  ]),
  ColorPic('القطة', '🐱', [
    PicPart('الأذن اليمنى', () => _poly(const [[58, 18], [72, 6], [74, 24]])),
    PicPart('الأذن اليسرى', () => _poly(const [[42, 18], [28, 6], [26, 24]])),
    PicPart('الرأس', () => _circle(50, 30, 20)),
    PicPart('الجسم', () => _oval(30, 48, 40, 40)),
    PicPart('الذيل', () => _rect(66, 60, 26, 8, 4)),
  ]),
  ColorPic('السمكة', '🐟', [
    PicPart('الذيل', () => _poly(const [[70, 50], [92, 32], [92, 68]])),
    PicPart('الجسم', () => _oval(14, 32, 60, 36)),
    PicPart('الزعنفة', () => _poly(const [[42, 32], [54, 18], [58, 32]])),
    PicPart('العين', () => _circle(28, 46, 5)),
  ]),
  ColorPic('السيارة', '🚗', [
    PicPart('الجزء العلوي', () => _rect(32, 22, 36, 20, 6)),
    PicPart('الجسم', () => _rect(14, 42, 72, 22, 8)),
    PicPart('العجلة اليمنى', () => _circle(68, 68, 9)),
    PicPart('العجلة اليسرى', () => _circle(32, 68, 9)),
    PicPart('النافذة', () => _rect(38, 26, 24, 12, 3)),
  ]),
];

const palette = <Color>[
  Color(0xFFE53935), Color(0xFFFB8C00), Color(0xFFFDD835), Color(0xFF43A047),
  Color(0xFF1E88E5), Color(0xFF8E24AA), Color(0xFFD81B60), Color(0xFF6D4C41),
  Color(0xFF00897B), Color(0xFF7CB342), Color(0xFFFFB300), Color(0xFF5E35B1),
];

class ColoringScreen extends StatefulWidget {
  final Child child;
  const ColoringScreen({super.key, required this.child});
  @override
  State<ColoringScreen> createState() => _ColoringScreenState();
}

class _ColoringScreenState extends State<ColoringScreen> {
  int pic = 0;
  int color = 4;
  late Map<int, Color> fills;
  final _boundary = GlobalKey();
  bool _spoken = false;

  @override
  void initState() {
    super.initState();
    fills = {};
  }

  void _pick(int i) {
    setState(() {
      pic = i;
      fills = {};
    });
  }

  void _tap(TapDownDetails d, Size size) {
    final p = colorPics[pic];
    final scale = min(size.width, size.height) / 100;
    final pt = Offset(d.localPosition.dx / scale, d.localPosition.dy / scale);
    for (int i = p.parts.length - 1; i >= 0; i--) {
      if (p.parts[i].build().contains(pt)) {
        setState(() => fills[i] = palette[color]);
        Audio.i.sfx('pop');
        return;
      }
    }
  }

  Future<void> _save() async {
    try {
      final boundary = _boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/colorings');
      await dir.create(recursive: true);
      final f = File('${dir.path}/${DateTime.now().millisecondsSinceEpoch}.png');
      await f.writeAsBytes(Uint8List.view(data.buffer));
      app.addPoints(widget.child, 5);
      Audio.i.say(Say.colorDone);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حُفظت اللوحة في معرض لوحاتك!', style: TextStyle(fontSize: 18))));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (!_spoken) {
      _spoken = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => Audio.i.say(Say.colorIntro));
    }
    final p = colorPics[pic];
    return Scaffold(
      appBar: AppBar(title: const Text('لوحة الألوان'), actions: [
        IconButton(icon: const Icon(Icons.photo_library, size: 28), tooltip: 'لوحاتي', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ColorGallery()))),
      ]),
      body: Column(children: [
        SizedBox(
          height: 64,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
            for (int i = 0; i < colorPics.length; i++)
              Padding(
                padding: const EdgeInsets.all(4),
                child: ChoiceChip(
                  label: Text('${colorPics[i].emoji} ${colorPics[i].name}', style: const TextStyle(fontSize: 18)),
                  selected: i == pic,
                  onSelected: (_) => _pick(i),
                ),
              ),
          ]),
        ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(builder: (context, cons) {
                final size = Size(cons.maxWidth, cons.maxHeight);
                return GestureDetector(
                  onTapDown: (d) => _tap(d, size),
                  child: RepaintBoundary(
                    key: _boundary,
                    child: CustomPaint(
                      size: size,
                      painter: _PicPainter(p, fills),
                      child: Container(color: Colors.white),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
            for (int i = 0; i < palette.length; i++)
              GestureDetector(
                onTap: () => setState(() => color = i),
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: palette[i], shape: BoxShape.circle,
                    border: Border.all(width: i == color ? 4 : 1, color: i == color ? kBrown : Colors.black26),
                  ),
                ),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(width: 220, child: BigBtn('احفظ لوحتي', emoji: '💾', color: kGreen, onTap: _save)),
        ),
      ]),
    );
  }
}

class _PicPainter extends CustomPainter {
  final ColorPic pic;
  final Map<int, Color> fills;
  _PicPainter(this.pic, this.fills);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = min(size.width, size.height) / 100;
    canvas.save();
    canvas.scale(scale);
    final outline = Paint()..color = Colors.black87..style = PaintingStyle.stroke..strokeWidth = 1.2;
    for (int i = 0; i < pic.parts.length; i++) {
      final path = pic.parts[i].build();
      canvas.drawPath(path, Paint()..color = fills[i] ?? Colors.white);
      canvas.drawPath(path, outline);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PicPainter old) => true;
}

/// Saved coloring pages, kept on the device inside the app's own folder.
class ColorGallery extends StatelessWidget {
  const ColorGallery({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('معرض لوحاتي')),
      body: FutureBuilder<Directory>(
        future: getApplicationDocumentsDirectory(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final dir = Directory('${snap.data!.path}/colorings');
          if (!dir.existsSync()) return const Center(child: Text('لا توجد لوحات محفوظة بعد', style: TextStyle(fontSize: 20)));
          final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.png')).toList()
            ..sort((a, b) => b.path.compareTo(a.path));
          if (files.isEmpty) return const Center(child: Text('لا توجد لوحات محفوظة بعد', style: TextStyle(fontSize: 20)));
          return GridView.count(
            crossAxisCount: 2, padding: const EdgeInsets.all(12), crossAxisSpacing: 10, mainAxisSpacing: 10,
            children: [for (final f in files) ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(f))],
          );
        },
      ),
    );
  }
}
