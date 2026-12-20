// تسجيل مراجع كاميرا الدروس (للأخصائي/شخص بيعرف لغة الإشارة الفلسطينية).
//
// لكل إشارة: بيعمل الإشارة مرة قدّام الكاميرا ← بنحفظ حركة اليد (نقاط بس، بلا صور).
// كاميرا الدرس عند الطفل بتقارن حركته بهالمرجع. المراجع بتنحفظ على الجهاز،
// و"نسخ المراجع" بيعطي JSON بينحط بـ assets/sign_refs/refs.json عشان يوصل لكل الأجهزة.
library;

import 'dart:async';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/child_progress.dart';
import '../services/hand_tracker.dart';
import '../services/sign_matcher.dart';
import '../theme/app_colors.dart';
import '../widgets/screen_header.dart';
import '../widgets/sign_video_player.dart';
import 'child_mode/kid_widgets.dart';
import 'child_mode/lesson_screen.dart' show signImage;
import 'child_mode/sign_item_view.dart';

/// مدة التسجيل حسب المرحلة (الجمل أطول لأنها كذا كلمة)
Duration recordDuration(JourneyUnit u) => switch (u) {
      JourneyUnit.letters || JourneyUnit.numbers => const Duration(milliseconds: 2000),
      JourneyUnit.colors => const Duration(milliseconds: 3000),
      JourneyUnit.sentences => const Duration(milliseconds: 4500),
    };

// ===================================================================
// القائمة: كل الإشارات حسب المرحلة، مع ✓ للمسجّلة
// ===================================================================

class SignRecorderListScreen extends StatefulWidget {
  const SignRecorderListScreen({super.key});

  @override
  State<SignRecorderListScreen> createState() => _SignRecorderListScreenState();
}

class _SignRecorderListScreenState extends State<SignRecorderListScreen> {
  final _refs = SignReferences.instance;

  @override
  void initState() {
    super.initState();
    _refs.load();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _refs.export()));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text('انتسخت المراجع (${_refs.count} إشارة)')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ValueListenableBuilder<int>(
        valueListenable: _refs.changed,
        builder: (context, _, _) => Column(
          children: [
            ScreenHeader(
              title: 'تسجيل إشارات الكاميرا',
              action: IconButton(
                key: const ValueKey('refs-copy'),
                tooltip: 'نسخ المراجع',
                onPressed: _copy,
                icon: const Icon(Icons.copy_rounded, color: AppColors.primaryDarker),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 24),
                children: [
                  _intro(),
                  for (final u in JourneyUnit.values) ...[
                    const SizedBox(height: 20),
                    Text(
                      '${unitTitle(u)} · ${journeyItems.where((l) => l.unit == u && _refs[l.id] != null).length} من ${journeyItems.where((l) => l.unit == u).length}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.neutral),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < journeyItems.length; i++)
                          if (journeyItems[i].unit == u) _tile(i),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _intro() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          'اعمل كل إشارة قدّام الكاميرا الأمامية بلغة الإشارة الفلسطينية. '
          'كاميرا الدرس عند الطفل بتقارن حركة إيده بأقرب تسجيل. '
          'كل إشارة بتاخد لحد $maxReferencesPerSign تسجيلات، والأحسن من أشخاص مختلفين.\n'
          'مسجّل ${_refs.count} من ${journeyItems.length} إشارة.',
          style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.primaryDarker),
        ),
      );

  Widget _tile(int i) {
    final l = journeyItems[i];
    final n = _refs.referenceCount(l.id);
    final done = n > 0;
    return Semantics(
      button: true,
      label: '${itemLabel(l)}، ${done ? 'مسجّلة $n ${n == 1 ? 'مرة' : 'مرات'}' : 'غير مسجّلة'}',
      excludeSemantics: true,
      child: Material(
        color: done ? AppColors.successLight : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey('ref-tile-${l.id}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SignRecordScreen(index: i))),
          child: Container(
            constraints: BoxConstraints(minWidth: 64, minHeight: 56, maxWidth: l.unit == JourneyUnit.sentences ? 170 : 100),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: done ? AppColors.success : AppColors.neutralLightActive),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: FittedBox(child: SignItemFace(l, size: 22, color: AppColors.primaryDarker))),
                if (done) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.success),
                  // عدد التسجيلات (كذا شخص) إذا أكتر من وحدة
                  if (n > 1)
                    Text(' $n',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.successDark)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ===================================================================
// تسجيل إشارة وحدة: فيديو للتذكير ← 3، 2، 1 ← تسجيل ← تجربة المطابقة
// ===================================================================

enum _Rec { idle, countdown, recording }

class SignRecordScreen extends StatefulWidget {
  const SignRecordScreen({super.key, required this.index});
  final int index;

  @override
  State<SignRecordScreen> createState() => _SignRecordScreenState();
}

class _SignRecordScreenState extends State<SignRecordScreen> {
  final _refs = SignReferences.instance;
  HandCamera? _cam;
  bool _noCamera = false;
  StreamSubscription<HandFrame>? _sub;
  HandFrame _frame = const [];

  _Rec _state = _Rec.idle;
  int _count = 3;
  Timer? _timer;
  final _raw = <(int, HandFrame)>[];
  int _startMs = 0;
  double _progress = 0;

  SignMatcher? _matcher;
  int _score = 0;

  SignLetter get _item => journeyItems[widget.index];
  Duration get _duration => recordDuration(_item.unit);

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    await _refs.load();
    final cam = await HandCamera.open();
    if (!mounted) {
      await cam?.dispose();
      return;
    }
    if (cam == null || cam.tracker == null) {
      await cam?.dispose();
      setState(() => _noCamera = true);
      return;
    }
    setState(() => _cam = cam);
    _useRefs();
    _sub = cam.tracker!.frames.listen(_onFrame);
  }

  /// المطابقة مع كل تسجيلات الإشارة (الأقرب منهم)
  void _useRefs() {
    final cam = _cam;
    _matcher = cam == null ? null : _refs.matcherFor(_item.id, aspect: cam.aspect);
    _score = 0;
  }

  void _onFrame(HandFrame f) {
    if (!mounted) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_state == _Rec.recording) {
      _raw.add((now, f));
      final p = (now - _startMs) / _duration.inMilliseconds;
      if (p >= 1) {
        _finish();
      } else {
        setState(() {
          _frame = f;
          _progress = p;
        });
      }
      return;
    }
    final m = _matcher;
    setState(() {
      _frame = f;
      if (m != null && _state == _Rec.idle) _score = (_score * 0.6 + m.add(f, now) * 0.4).round();
    });
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _state = _Rec.countdown;
      _count = 3;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_count > 1) {
        setState(() => _count--);
      } else {
        t.cancel();
        _raw.clear();
        setState(() {
          _state = _Rec.recording;
          _startMs = DateTime.now().millisecondsSinceEpoch;
          _progress = 0;
        });
      }
    });
  }

  Future<void> _finish() async {
    final cam = _cam;
    setState(() => _state = _Rec.idle);
    final ref = cam == null ? null : SignReference.fromRecording(List.of(_raw), aspect: cam.aspect);
    if (ref == null) {
      _say('ما بانت الإيد كفاية. خلّي إيدك جوّا الصورة وجرّب كمان مرة.');
      return;
    }
    await _refs.save(_item.id, ref);
    if (!mounted) return;
    setState(_useRefs);
    final n = _refs.referenceCount(_item.id);
    _say(n == 1
        ? 'انحفظت ✓ هلأ جرّب الإشارة وشوف نسبة المطابقة.'
        : 'انحفظ التسجيل رقم $n ✓ كل ما زادت التسجيلات (أشخاص مختلفين) بتصير المطابقة أدق.');
  }

  /// بيمسح آخر تسجيل (مش كل التسجيلات)
  Future<void> _delete() async {
    await _refs.removeLast(_item.id);
    if (!mounted) return;
    setState(_useRefs);
  }

  void _say(String s) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(s)));

  void _next() {
    if (widget.index + 1 >= journeyItems.length) return Navigator.pop(context);
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => SignRecordScreen(index: widget.index + 1)));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    _cam?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = _item;
    final n = _refs.referenceCount(l.id);
    final has = n > 0;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ScreenHeader(title: 'تسجيل: ${itemLabel(l)}', subtitle: '${unitTitle(l.unit)} · ${widget.index + 1} من ${journeyItems.length}'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 24),
              children: [
                if (l.unit == JourneyUnit.sentences)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('اعمل الجملة كاملة: ${l.words.join(' ← ')}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primaryDarker)),
                  ),
                // فيديو الإشارة للتذكير
                SizedBox(
                  height: 150,
                  child: SignVideoPlayer(
                    key: ValueKey('ref-video-${l.id}'),
                    assetPath: signVideo(signKey(l)),
                    fallbackImage: signImage(l),
                    semanticLabel: 'إشارة ${itemLabel(l)}',
                  ),
                ),
                const SizedBox(height: 12),
                _cameraCard(),
                const SizedBox(height: 12),
                Text(
                  switch (_state) {
                    _Rec.countdown => 'جهّز إيدك…',
                    _Rec.recording => 'اعمل الإشارة هلأ!',
                    _Rec.idle when _refs.isFull(l.id) =>
                      'مسجّلة $n مرات (الحد الأقصى) ✓ جرّب الإشارة وشوف المطابقة. لتسجيل جديد احذف آخر واحد.',
                    _Rec.idle when has =>
                      'مسجّلة ${n == 1 ? 'مرة' : '$n مرات'} ✓ جرّب الإشارة وشوف المطابقة. '
                          'تسجيل من شخص تاني بيخلّي المطابقة أدق.',
                    _Rec.idle => 'كبسة "سجّل" ← 3، 2، 1 ← اعمل الإشارة (${(_duration.inMilliseconds / 1000).toStringAsFixed(1)} ث).',
                  },
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: AppColors.neutral),
                ),
                const SizedBox(height: 14),
                KidButton(
                  text: has ? 'أضف تسجيل (${n + 1} من $maxReferencesPerSign)' : 'سجّل',
                  icon: Icons.fiber_manual_record_rounded,
                  color: AppColors.error,
                  onTap: _cam == null || _state != _Rec.idle || _refs.isFull(l.id) ? null : _start,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (_refs.isLocal(l.id)) ...[
                      Expanded(
                        child: KidButton(
                            text: 'احذف آخر تسجيل', outlined: true, color: AppColors.neutral, onTap: _delete),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: KidButton(
                        text: 'التالي',
                        icon: Icons.arrow_forward_rounded,
                        outlined: true,
                        onTap: _state == _Rec.idle ? _next : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cameraCard() {
    final cam = _cam;
    final has = _matcher != null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (cam != null && cam.controller.value.isInitialized)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: cam.controller.value.previewSize?.height ?? 300,
                  height: cam.controller.value.previewSize?.width ?? 400,
                  child: CameraPreview(cam.controller),
                ),
              )
            else
              ColoredBox(
                color: AppColors.primaryLight,
                child: Center(
                  child: _noCamera
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('تتبّع الإيد ما بيشتغل هون (بدّه جوال أندرويد مع كاميرا أمامية).',
                              textAlign: TextAlign.center, style: TextStyle(color: AppColors.primaryDarker)),
                        )
                      : const CircularProgressIndicator(),
                ),
              ),
            if (cam != null)
              Positioned.fill(
                child: CustomPaint(
                  painter: HandOverlayPainter(
                    frame: _frame,
                    aspect: cam.aspect,
                    mirrored: cam.mirrored,
                    color: _state == _Rec.recording ? AppColors.error : kidTeal,
                  ),
                ),
              ),
            if (_state == _Rec.countdown)
              Center(
                child: Text('$_count',
                    style: const TextStyle(fontSize: 96, fontWeight: FontWeight.w900, color: Colors.white, shadows: [
                      Shadow(blurRadius: 12, color: Colors.black54),
                    ])),
              ),
            if (_state == _Rec.recording)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: min(1, _progress),
                    minHeight: 10,
                    color: AppColors.error,
                    backgroundColor: Colors.white54,
                  ),
                ),
              ),
            if (has && _state == _Rec.idle)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text('المطابقة $_score%',
                      key: const ValueKey('ref-score'),
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: _score >= 80 ? AppColors.success : AppColors.primaryDarker)),
                ),
              ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  _frame.isEmpty ? 'ما في إيد' : (_frame.length == 1 ? 'إيد وحدة' : 'إيدين'),
                  style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
