import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../store.dart';
import '../spoken.dart';
import '../widgets.dart';

/// A printable certificate for finishing a level. Parent saves or prints it via the share sheet.
class CertScreen extends StatefulWidget {
  final Child child;
  final String title; // subject or game name
  final int level;
  const CertScreen({super.key, required this.child, required this.title, required this.level});
  @override
  State<CertScreen> createState() => _CertScreenState();
}

class _CertScreenState extends State<CertScreen> {
  final _boundary = GlobalKey();
  bool _busy = false, _spoken = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final boundary = _boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data != null) {
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/certificate_${widget.child.id}_${widget.level}.png');
        await f.writeAsBytes(Uint8List.view(data.buffer));
        await Share.shareXFiles([XFile(f.path)], text: 'شهادة ${widget.child.name} - عالم لولي');
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_spoken) {
      _spoken = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => Audio.i.say(Say.certCongrats));
    }
    final now = DateTime.now();
    final date = '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(title: const Text('شهادة إنجاز')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            RepaintBoundary(
              key: _boundary,
              child: Container(
                width: 640,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  border: Border.all(color: kHoneyDark, width: 8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('🐝', style: TextStyle(fontSize: 72)),
                  const Text('شهادة إنجاز', style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: kBrown)),
                  const Text('عالم لولي', style: TextStyle(fontSize: 22, color: kBrown)),
                  const SizedBox(height: 18),
                  const Text('تشهد لولي النحلة بأن البطل', style: TextStyle(fontSize: 24, color: kBrown)),
                  Text(widget.child.name, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: kHoneyDark)),
                  Text('أتمّ المستوى ${widget.level} في ${widget.title}', style: const TextStyle(fontSize: 26, color: kBrown), textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  Text('بتاريخ $date', style: const TextStyle(fontSize: 18, color: kBrown)),
                  const SizedBox(height: 10),
                  const Text('⭐⭐⭐', style: TextStyle(fontSize: 36)),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(width: 280, child: BigBtn(_busy ? 'جاري التحضير...' : 'حفظ أو طباعة', emoji: '🖨️', color: kGreen, onTap: _share)),
          ]),
        ),
      ),
    );
  }
}
