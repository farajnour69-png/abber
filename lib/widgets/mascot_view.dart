import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'abber_mascot.dart';
import 'mascot_image.dart';

enum MascotMood { idle, happy, thinking, cheer, wave, gentle, hug, trophy, sleepy }

/// الشخصية (المسكوت) بالتطبيق.
///
/// - عادي: عبر ثابت (صورة PNG/WebP حسب [mood]) بلا حركة.
/// - [live]: المسكوت الأساسي بالشاشة: بيتحرك بـ GIF، والصورة بتتبدّل حسب أوامر
///   [abber] (cheer, encourage, hug ...).
class MascotView extends StatefulWidget {
  const MascotView({
    super.key,
    this.size = 120,
    this.mood = MascotMood.idle,
    this.live = false,
    this.gesture,
    this.holdGesture = false,
    this.background,
    this.gif,
  });

  /// حركة GIF بدل الحركة حسب المزاج (مثلاً 'balloons' للاحتفالات)، بس لـ [live]
  final String? gif;

  final double size;
  final MascotMood mood;
  final bool live;

  /// أول حركة لما يطلع (null = حسب [mood])
  final AbberGesture? gesture;

  /// (من أيام الـ 3D، ما إلهم تأثير هلأ — خلّيناهم عشان الشاشات اللي بتمرّرهم)
  final bool holdGesture;
  final Color? background;

  /// حركة واجهة الأطفال (kidMotionOn). الاختبارات بتطفيها، لأنه الحركة
  /// المتكررة بتمنع pumpAndSettle يخلص.
  static bool animationsEnabled = true;

  @override
  State<MascotView> createState() => _MascotViewState();
}

class _MascotViewState extends State<MascotView> {
  /// ردّة فعل مؤقتة على أمر من [abber] (بلا Unity)
  MascotMood? _reaction;
  AbberGesture? _reactionGesture;
  Timer? _reactionTimer;

  MascotMood get _mood => _reaction ?? widget.mood;

  @override
  void initState() {
    super.initState();
    if (widget.live) abber.cue.addListener(_onCue);
  }

  void _onCue() {
    // أمر وصل والشجرة عم تنبني (مثلاً من initState شاشة) ← بعد الفريم
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _onCue());
      return;
    }
    final cue = abber.cue.value;
    _reactionTimer?.cancel();
    final g = cue.gesture;
    _setReaction(g);
    if (g != null && !cue.held) {
      _reactionTimer = Timer(const Duration(milliseconds: 1800), () => _setReaction(null));
    }
  }

  void _setReaction(AbberGesture? g) {
    final m = g == null ? null : moodForGesture(g);
    if (!mounted || (m == _reaction && g == _reactionGesture)) return;
    setState(() {
      _reaction = m;
      _reactionGesture = g;
    });
  }

  @override
  void didUpdateWidget(covariant MascotView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.live != widget.live) {
      widget.live ? abber.cue.addListener(_onCue) : abber.cue.removeListener(_onCue);
    }
  }

  @override
  void dispose() {
    if (widget.live) abber.cue.removeListener(_onCue);
    _reactionTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    // عبر الثابت: صورة PNG/WebP حسب المزاج، بلا حركة ولا إطار
    final still = MascotImage(mascotImageForMood(_mood, head: s < 70), size: s);
    // عبر الأساسي بالشاشة بيتحرك بـ GIF (ردّة الفعل أولًا، بعدين المطلوب)
    // الترتيب: GIF الحركة المطلوبة ← GIF مزاجها ← GIF الشاشة ← GIF المزاج الأساسي
    final g = _reactionGesture ?? widget.gesture;
    final gif = widget.live && MascotView.animationsEnabled && s >= 70
        ? (g != null ? mascotGifForGesture(g) : null) ??
            (_reaction != null ? mascotGifForMood(_reaction!) : null) ??
            widget.gif ??
            mascotGifForMood(widget.mood)
        : null;
    return Semantics(
      label: 'شخصية عَبِّر',
      image: true,
      child: gif == null ? still : MascotGif(gif, size: s, fallback: still),
    );
  }
}
