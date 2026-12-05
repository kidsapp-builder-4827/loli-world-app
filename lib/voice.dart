import 'dart:async';
import 'package:flutter/services.dart';

/// Voice answers. Off unless the parent turns it on. Fail closed: only Android's explicit on-device
/// recognizer is used (Android 13+ with the Arabic offline pack). Otherwise no audio is captured at all.
/// The app never records, stores or uploads audio.
class VoiceResult {
  final String text;
  final String? error; // 'permission', 'unavailable', 'nothing', or null
  const VoiceResult(this.text, [this.error]);
}

class Voice {
  static const _ch = MethodChannel('loli/voice');
  static String? _lang;

  /// 'ok' | 'old' (before Android 13) | 'nopack' (no on-device Arabic) | 'none' (no native support)
  static Future<String> status() async {
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('status');
      final s = (m?['state'] as String?) ?? 'none';
      _lang = m?['lang'] as String?;
      return (s == 'ok' && _lang != null) ? 'ok' : (s == 'ok' ? 'nopack' : s);
    } catch (_) {
      return 'none';
    }
  }

  /// Turns voice on: checks the on-device Arabic recognizer first, and only then asks for the microphone.
  static Future<bool> enable() async {
    if (await status() != 'ok') return false;
    try {
      return (await _ch.invokeMethod<bool>('requestMic')) == true;
    } catch (_) {
      return false;
    }
  }

  static Future<VoiceResult> listenOnce() async {
    if (_lang == null && await status() != 'ok') return const VoiceResult('', 'unavailable');
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('listen', {'lang': _lang}).timeout(const Duration(seconds: 15));
      final err = m?['error'] as String?;
      if (err != null) return VoiceResult('', err);
      final texts = List<String>.from(m?['texts'] ?? const []);
      final t = texts.isEmpty ? '' : texts.first;
      return VoiceResult(t, t.trim().isEmpty ? 'nothing' : null);
    } catch (_) {
      await cancel();
      return const VoiceResult('', 'nothing');
    }
  }

  static Future<void> cancel() async {
    try {
      await _ch.invokeMethod('cancel');
    } catch (_) {}
  }
}

final _tashkeel = RegExp('[\u064B-\u065F\u0670\u0640]');
const _numWords = {
  'صفر': '0', 'واحد': '1', 'واحدة': '1', 'اثنان': '2', 'اثنين': '2', 'اتنين': '2', 'ثلاثة': '3', 'ثلاثه': '3', 'تلاتة': '3', 'اربعة': '4', 'أربعة': '4', 'اربعه': '4',
  'خمسة': '5', 'خمسه': '5', 'ستة': '6', 'سته': '6', 'سبعة': '7', 'سبعه': '7', 'ثمانية': '8', 'تمانية': '8', 'ثمانيه': '8', 'تسعة': '9', 'تسعه': '9',
  'عشرة': '10', 'عشره': '10', 'احد عشر': '11', 'اثنا عشر': '12', 'ثلاثة عشر': '13', 'اربعة عشر': '14', 'خمسة عشر': '15', 'ستة عشر': '16', 'سبعة عشر': '17',
  'ثمانية عشر': '18', 'تسعة عشر': '19', 'عشرون': '20', 'عشرين': '20',
};

String normVoice(String t) {
  var s = t.replaceAll(_tashkeel, '').toLowerCase();
  const ar = '٠١٢٣٤٥٦٧٨٩';
  for (int i = 0; i < 10; i++) {
    s = s.replaceAll(ar[i], '$i');
  }
  s = s.replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي').replaceAll(RegExp(r'[^\p{L}\p{N} ]', unicode: true), ' ');
  final words = _numWords.map((k, v) => MapEntry(normVoice0(k), v));
  final keys = words.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  s = ' ${s.replaceAll(RegExp(r'\s+'), ' ').trim()} ';
  for (final k in keys) {
    s = s.replaceAll(' $k ', ' ${words[k]} ');
  }
  return s.trim();
}

String normVoice0(String t) => t.replaceAll(_tashkeel, '').replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي');

/// Index of the option the child said, or -1 when it is not exactly one of them.
int matchOption(String said, List<String> options) {
  if (normVoice(said).isEmpty) return -1;
  final hits = <int>[];
  for (int k = 0; k < options.length; k++) {
    if (matchAnswer(said, options[k])) hits.add(k);
  }
  return hits.length == 1 ? hits.first : -1;
}

/// A quiz can be answered by voice when every option is plain Arabic text or a number.
bool canAnswerByVoice(List<String> options, bool emojiOptions) {
  if (emojiOptions) return false;
  return options.every((o) => RegExp(r'^[\u0600-\u06FF0-9 \-−+×=؟?]+$').hasMatch(o));
}

/// Does what the child said match the riddle's answer (ignoring a leading "ال")?
bool matchAnswer(String said, String answer) {
  final s = ' ${normVoice(said)} ';
  var a = normVoice(answer);
  if (a.isEmpty) return false;
  final bare = a.startsWith('ال') ? a.substring(2) : a;
  return s.contains(' $a ') || s.contains(' $bare ') || s.contains(' ال$bare ');
}
