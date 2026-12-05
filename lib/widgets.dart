import 'dart:io';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'spoken.dart';

const kHoney = Color(0xFFFFC107);
const kHoneyDark = Color(0xFFFF8F00);
const kSky = Color(0xFF4FC3F7);
const kPink = Color(0xFFFF6F9C);
const kGreen = Color(0xFF66BB6A);
const kPurple = Color(0xFF9575CD);
const kBg = Color(0xFFFFF8E1);
const kBrown = Color(0xFF4E342E);

class Audio {
  static final Audio i = Audio._();
  Audio._();
  final FlutterTts tts = FlutterTts();
  final List<AudioPlayer> _pool = [];
  int _k = 0;
  bool soundOn = true, voiceOn = true, ttsReady = false;
  String lang = '';

  Future<void> init() async {
    try {
      for (int i = 0; i < 3; i++) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        _pool.add(p);
      }
    } catch (_) {}
    try {
      await tts.setSpeechRate(0.38);
      await tts.setPitch(1.25);
      ttsReady = true;
    } catch (_) {}
  }

  Future<void> sfx(String n) async {
    if (!soundOn || _pool.isEmpty) return;
    try {
      final p = _pool[_k++ % _pool.length];
      await p.stop();
      await p.play(AssetSource('sfx/$n.wav'), volume: 0.8);
    } catch (_) {}
  }

  /// Speaks a line: the recorded clip for that exact text when there is one, else the phone voice.
  /// [clip] is the text the clip was recorded from, when it differs from what is shown (names, emoji).
  Future<void> say(String text, {String l = 'ar', String? clip}) async {
    if (!voiceOn) return;
    final k = spokenKey(clip ?? text);
    if (_missing.contains(k)) return _tts(text, l: l);
    return playClip(k, text, l: l, seconds: 6);
  }

  final Set<String> _missing = {};

  Future<void> _tts(String text, {String l = 'ar'}) async {
    if (!voiceOn || !ttsReady) return;
    try {
      await _voice?.stop();
    } catch (_) {}
    try {
      if (lang != l) {
        await tts.setLanguage(l);
        lang = l;
      }
      await tts.stop();
      await tts.speak(text);
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await tts.stop();
    } catch (_) {}
    try {
      await _voice?.stop();
    } catch (_) {}
  }

  static const clipBase = 'https://raw.githubusercontent.com/kidsapp-builder-4827/loli-world-content/main/audio/';
  /// Bump when the narration clips are re-recorded, so devices drop the cached old voice.
  static const clipVersion = 'leda1';
  AudioPlayer? _voice;
  final Map<String, String> _clipFiles = {};
  int _token = 0;

  /// Plays a pre-recorded narration clip (downloaded once, then cached on the device).
  /// If the clip is missing or there is no internet, falls back to the phone voice.
  Future<void> playClip(String? name, String fallbackText, {String l = 'ar', int seconds = 12}) async {
    if (!voiceOn) return;
    if (name == null) return _tts(fallbackText, l: l);
    final my = ++_token;
    try {
      await tts.stop();
    } catch (_) {}
    try {
      var path = _clipFiles[name];
      if (path == null) {
        final dir = await getApplicationSupportDirectory();
        final f = File('${dir.path}/audio_$clipVersion/$name.mp3');
        if (!await f.exists()) {
          final r = await http.get(Uri.parse('$clipBase$name.mp3')).timeout(Duration(seconds: seconds));
          if (r.statusCode == 404) _missing.add(name);
          if (r.statusCode != 200 || r.bodyBytes.length < 500) throw Exception('no clip');
          await f.parent.create(recursive: true);
          await f.writeAsBytes(r.bodyBytes);
        }
        path = f.path;
        _clipFiles[name] = path;
      }
      if (my != _token) return;
      _voice ??= AudioPlayer();
      await _voice!.stop();
      await _voice!.play(DeviceFileSource(path), volume: 1.0);
    } catch (_) {
      if (my == _token) await _tts(fallbackText, l: l);
    }
  }

  final _r = Random();

  /// Spoken feedback after an answer, from the recorded praise / retry clips.
  Future<void> feedback(bool ok, String fallbackText) =>
      playClip(ok ? 'ui_praise_${1 + _r.nextInt(6)}' : 'ui_retry_${1 + _r.nextInt(4)}', fallbackText);
}

class BeePainter extends CustomPainter {
  final bool bow;
  final double wing;
  BeePainter({this.bow = true, this.wing = 0});

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, cx = w * 0.5;
    Paint f(Color col) => Paint()..color = col;
    final wy = h * 0.40 - wing * h * 0.04;
    for (final sgn in [-1, 1]) {
      final r = Rect.fromCenter(center: Offset(cx + sgn * w * 0.30, wy), width: w * 0.30, height: h * 0.34 + wing * h * 0.04);
      c.save();
      c.translate(r.center.dx, r.center.dy);
      c.rotate(sgn * (0.5 + wing * 0.25));
      c.translate(-r.center.dx, -r.center.dy);
      c.drawOval(r, f(const Color(0xCCE3F6FF)));
      c.drawOval(r, Paint()..color = const Color(0xFF90CAF9)..style = PaintingStyle.stroke..strokeWidth = w * 0.01);
      c.restore();
    }
    final body = Rect.fromCenter(center: Offset(cx, h * 0.76), width: w * 0.52, height: h * 0.42);
    c.drawOval(body, f(const Color(0xFFFFCA28)));
    c.save();
    c.clipPath(Path()..addOval(body));
    for (final yy in [0.70, 0.82, 0.94]) {
      c.drawRect(Rect.fromLTWH(0, h * yy - h * 0.035, w, h * 0.07), f(const Color(0xFF3E2723)));
    }
    c.restore();
    final arm = f(const Color(0xFF3E2723));
    c.drawOval(Rect.fromCenter(center: Offset(cx - w * 0.22, h * 0.72), width: w * 0.12, height: h * 0.10), arm);
    c.drawOval(Rect.fromCenter(center: Offset(cx + w * 0.22, h * 0.72), width: w * 0.12, height: h * 0.10), arm);
    c.drawOval(Rect.fromCenter(center: Offset(cx - w * 0.10, h * 0.97), width: w * 0.12, height: h * 0.07), arm);
    c.drawOval(Rect.fromCenter(center: Offset(cx + w * 0.10, h * 0.97), width: w * 0.12, height: h * 0.07), arm);
    final ap = Paint()..color = const Color(0xFF3E2723)..style = PaintingStyle.stroke..strokeWidth = w * 0.025..strokeCap = StrokeCap.round;
    c.drawLine(Offset(cx - w * 0.14, h * 0.17), Offset(cx - w * 0.24, h * 0.03), ap);
    c.drawLine(Offset(cx + w * 0.14, h * 0.17), Offset(cx + w * 0.24, h * 0.03), ap);
    c.drawCircle(Offset(cx - w * 0.24, h * 0.03), w * 0.035, f(kHoney));
    c.drawCircle(Offset(cx + w * 0.24, h * 0.03), w * 0.035, f(kHoney));
    final head = Rect.fromCenter(center: Offset(cx, h * 0.42), width: w * 0.72, height: h * 0.60);
    c.drawOval(head, f(const Color(0xFFFFD54F)));
    c.drawArc(Rect.fromCenter(center: Offset(cx, h * 0.17), width: w * 0.5, height: h * 0.2), pi, pi, false, f(const Color(0xFF4E342E)));
    for (final sgn in [-1, 1]) {
      final ec = Offset(cx + sgn * w * 0.15, h * 0.42);
      c.drawOval(Rect.fromCenter(center: ec, width: w * 0.22, height: h * 0.25), f(Colors.white));
      c.drawCircle(ec.translate(0, h * 0.01), w * 0.085, f(const Color(0xFF29B6F6)));
      c.drawCircle(ec.translate(0, h * 0.01), w * 0.05, f(const Color(0xFF0D47A1)));
      c.drawCircle(ec.translate(-w * 0.025, -h * 0.025), w * 0.03, f(Colors.white));
      final lp = Paint()..color = const Color(0xFF3E2723)..style = PaintingStyle.stroke..strokeWidth = w * 0.012..strokeCap = StrokeCap.round;
      c.drawLine(ec.translate(sgn * w * 0.10, -h * 0.07), ec.translate(sgn * w * 0.14, -h * 0.095), lp);
    }
    for (final sgn in [-1, 1]) {
      c.drawOval(Rect.fromCenter(center: Offset(cx + sgn * w * 0.27, h * 0.56), width: w * 0.13, height: h * 0.07), f(const Color(0x66FF6F91)));
    }
    final sp = Paint()..color = const Color(0xFF5D4037)..style = PaintingStyle.stroke..strokeWidth = w * 0.02..strokeCap = StrokeCap.round;
    c.drawPath(Path()..moveTo(cx - w * 0.08, h * 0.60)..quadraticBezierTo(cx, h * 0.68, cx + w * 0.08, h * 0.60), sp);
    if (bow) {
      final bc = Offset(cx - w * 0.22, h * 0.17);
      final p = Path()
        ..moveTo(bc.dx, bc.dy)
        ..quadraticBezierTo(bc.dx - w * 0.14, bc.dy - h * 0.12, bc.dx - w * 0.14, bc.dy + h * 0.02)
        ..quadraticBezierTo(bc.dx - w * 0.10, bc.dy + h * 0.10, bc.dx, bc.dy)
        ..moveTo(bc.dx, bc.dy)
        ..quadraticBezierTo(bc.dx + w * 0.14, bc.dy - h * 0.12, bc.dx + w * 0.14, bc.dy + h * 0.02)
        ..quadraticBezierTo(bc.dx + w * 0.10, bc.dy + h * 0.10, bc.dx, bc.dy);
      c.drawPath(p, f(const Color(0xFFFF5C8D)));
      c.drawCircle(bc, w * 0.03, f(const Color(0xFFD81B60)));
    }
  }

  @override
  bool shouldRepaint(BeePainter o) => o.wing != wing || o.bow != bow;
}

class Bee extends StatefulWidget {
  final double size;
  final bool bow;
  const Bee({super.key, this.size = 120, this.bow = true});
  @override
  State<Bee> createState() => _BeeState();
}

class _BeeState extends State<Bee> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, -_c.value * widget.size * 0.06),
        child: SizedBox(width: widget.size, height: widget.size, child: CustomPaint(painter: BeePainter(bow: widget.bow, wing: _c.value))),
      ),
    );
  }
}

class BigBtn extends StatelessWidget {
  final String label;
  final String? emoji;
  final Color color;
  final VoidCallback? onTap;
  final double height, font;
  const BigBtn(this.label, {super.key, this.emoji, this.color = kHoneyDark, this.onTap, this.height = 64, this.font = 22});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: onTap == null ? Colors.grey.shade400 : color,
      borderRadius: BorderRadius.circular(24),
      elevation: 4,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap == null ? null : () {
          Audio.i.sfx('tap');
          onTap!();
        },
        child: Container(
          height: height,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
            if (emoji != null) Text(emoji!, style: TextStyle(fontSize: font + 8)),
            if (emoji != null) const SizedBox(width: 8),
            Flexible(child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: font, fontWeight: FontWeight.bold))),
          ]),
        ),
      ),
    );
  }
}

class Tile extends StatelessWidget {
  final String title, emoji;
  final Color color;
  final VoidCallback onTap;
  final String? badge;
  final double size;
  const Tile(this.title, this.emoji, this.color, this.onTap, {super.key, this.badge, this.size = 40});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(26),
      elevation: 5,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () {
          Audio.i.sfx('tap');
          onTap();
        },
        child: Stack(children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(emoji, style: TextStyle(fontSize: size)),
                const SizedBox(height: 6),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 150), child: Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold))),
              ])),
            ),
          ),
          if (badge != null)
            Positioned(
              top: 6, left: 8,
              child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)), child: Text(badge!, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold))),
            ),
        ]),
      ),
    );
  }
}

class StarBurst extends StatefulWidget {
  final String emoji;
  const StarBurst({super.key, this.emoji = '⭐'});
  @override
  State<StarBurst> createState() => _StarBurstState();
}

class _StarBurstState extends State<StarBurst> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: c,
        builder: (_, __) => Stack(alignment: Alignment.center, children: [
          for (int i = 0; i < 10; i++)
            Transform.translate(
              offset: Offset(cos(i * pi / 5) * 140 * c.value, sin(i * pi / 5) * 140 * c.value),
              child: Opacity(opacity: 1 - c.value, child: Text(i.isEven ? widget.emoji : '✨', style: TextStyle(fontSize: 28 + 10 * c.value))),
            ),
        ]),
      ),
    );
  }
}

Color hexColor(String h) => Color(int.parse('FF${h.substring(1)}', radix: 16));

String beeLine(String name, bool ok, Random r) {
  final good = ['أحسنت يا $name!', 'رائع جداً!', 'ممتاز!', 'أنت بطل!', 'عمل جميل!', 'برافو!'];
  final bad = ['لا بأس، حاول مرة أخرى', 'اقتربت كثيراً!', 'تعلّمنا شيئاً جديداً', 'المرة القادمة ستنجح'];
  return ok ? good[r.nextInt(good.length)] : bad[r.nextInt(bad.length)];
}
