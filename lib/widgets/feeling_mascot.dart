import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'mascot_image.dart';
import 'mascot_view.dart';

// ===================================================================
// رفيقي (عبر) بيعيش الشعور: بيتحرك حسب الشعور
// - الشعور اللي إله حركة جاهزة (WebP متحرك) ← بتشتغل
// - إذا الحركة مطفية أو ملفها مش موجود ← صورة الشعور + حركة بالكود:
//   الغضب بيهتز، الخوف بيرجف، الهدوء بيتنفّس على مهل
// كل ما يتغيّر الشعور (أو [replay]) الحركة بتعيد من الأول.
// ===================================================================

/// الحركة الجاهزة لكل شعور (null = حركة بالكود)
String? feelingAnimation(String feeling) => switch (feeling) {
      'happy' => 'laugh',
      'sad' => 'wipe_tears',
      'worried' => 'worried',
      'shy' => 'shy',
      'love' => 'love',
      'tired' => 'lie_down', // تعبان ← بيتمدّد يرتاح
      'angry' => 'angry',
      'scared' => 'surprised',
      'calm' => 'breathe',
      _ => null,
    };

enum _Motion { shake, tremble, breathe, bounce }

_Motion _motionFor(String feeling) => switch (feeling) {
      'angry' => _Motion.shake,
      'scared' => _Motion.tremble,
      'calm' => _Motion.breathe,
      _ => _Motion.bounce,
    };

class FeelingMascot extends StatefulWidget {
  const FeelingMascot({super.key, required this.feeling, this.size = 160, this.replay = 0});

  /// 'happy' / 'sad' / 'angry' / 'worried' / 'scared' / 'calm' / 'tired' / 'love' / 'shy'
  /// أو 'wave' (ترحيب قبل ما يختار)
  final String feeling;
  final double size;

  /// زيدها عشان تعيد الحركة لنفس الشعور (مثلاً كبس على نفس الكرت)
  final int replay;

  @override
  State<FeelingMascot> createState() => _FeelingMascotState();
}

class _FeelingMascotState extends State<FeelingMascot> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: _duration);

  Duration get _duration => switch (_motionFor(widget.feeling)) {
        _Motion.breathe => const Duration(milliseconds: 3200),
        _Motion.tremble => const Duration(milliseconds: 1400),
        _ => const Duration(milliseconds: 900),
      };

  /// الحركة شغّالة؟ (الاختبارات بتطفيها عشان pumpAndSettle يخلص)
  bool get _animate => MascotView.animationsEnabled;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    if (!_animate) return;
    _c.duration = _duration;
    // الهدوء بيضل يتنفّس، والباقي مرّة وحدة كل ما يتغيّر الشعور
    _motionFor(widget.feeling) == _Motion.breathe ? _c.repeat() : _c.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant FeelingMascot old) {
    super.didUpdateWidget(old);
    if (old.feeling != widget.feeling || old.replay != widget.replay) {
      _c.stop();
      _start();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String get _still => feelingBody(widget.feeling);

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final still = MascotImage(_still, size: s);
    final gif = widget.feeling == 'wave' ? 'wave' : feelingAnimation(widget.feeling);
    final Widget body;
    if (gif != null && _animate) {
      // key جديد ← الحركة بتبلّش من أولها
      body = MascotGif(gif, key: ValueKey('$gif-${widget.replay}'), size: s, fallback: still);
    } else {
      body = AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final t = _c.value;
          return switch (_motionFor(widget.feeling)) {
            // يمين وشمال بسرعة وبتخف
            _Motion.shake => Transform.translate(
                offset: Offset(math.sin(t * math.pi * 10) * 8 * (1 - t), 0),
                child: Transform.rotate(angle: math.sin(t * math.pi * 10) * 0.05 * (1 - t), child: child),
              ),
            // رجفة صغيرة سريعة
            _Motion.tremble => Transform.translate(
                offset: Offset(math.sin(t * math.pi * 24) * 3 * (1 - t), math.cos(t * math.pi * 18) * 2 * (1 - t)),
                child: child,
              ),
            // شهيق وزفير على مهل
            _Motion.breathe => Transform.scale(scale: 1 + 0.05 * math.sin(t * math.pi * 2), child: child),
            // نطّة صغيرة
            _Motion.bounce => Transform.translate(offset: Offset(0, -14 * math.sin(t * math.pi)), child: child),
          };
        },
        child: still,
      );
    }
    return Semantics(label: 'رفيقي يشعر', image: true, child: SizedBox.square(dimension: s, child: body));
  }
}
