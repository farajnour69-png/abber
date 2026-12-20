import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../theme/app_colors.dart';
import '../../widgets/child_avatar.dart';
import '../../services/face_id.dart';
import '../../widgets/face_camera.dart';
import '../child_mode_setup_screens.dart';
import '../child_switcher_sheet.dart';
import 'child_journey_screen.dart';
import 'kid_widgets.dart';
import 'sleep_screen.dart';

/// دخول الطفل لـ Child Mode بوجهه (أو "Tap to start" إذا الوجه ما تسجّل)
// TODO: تعرّف حقيقي على الوجه على الجهاز (google_mlkit_face_detection)،
// وبيانات الوجه ما بتطلع من الجهاز أبداً
class ChildFaceLoginScreen extends StatefulWidget {
  const ChildFaceLoginScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  State<ChildFaceLoginScreen> createState() => _ChildFaceLoginScreenState();
}

class _ChildFaceLoginScreenState extends State<ChildFaceLoginScreen>
    with SingleTickerProviderStateMixin {
  late final _line = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  final _timers = <Timer>[];
  bool _recognized = false;

  /// ما في كاميرا أو ما في إذن ← بعد التحية بندخل لحالنا
  bool _noCamera = false;

  /// جرّبنا كتير وما عرفنا الوجه ← بنضل نحاول وبنقول له يقرّب
  bool _noMatch = false;

  final _cam = GlobalKey<FaceCameraState>();

  /// بعد كم محاولة (كل وحدة ~1.2 ثانية) بنقول "قرّب وجهك"
  static const _hintAfter = 8;

  /// مدة التحية قبل ما ندخل لحالنا (وجه مش مسجّل أو ما في كاميرا)
  static const _greeting = Duration(milliseconds: 1800);
  late final ChildModeSleepWatcher _sleep;

  ChildProfile get _c => widget.child;

  /// الوجه متسجّل؟ (false = اختار Skip وقت الإعداد)
  bool get _face => childModeSetup[_c.name] ?? false;

  @override
  void initState() {
    super.initState();
    _sleep = ChildModeSleepWatcher(() {
      if (mounted) sendChildModeToSleep(context, _c);
    });
    // الوجه مش مسجّل (تخطّى وقت الإعداد) ← تحية وبعدين عالخريطة
    if (!_face) _timers.add(Timer(_greeting, _openMap));
  }

  /// الكاميرا اشتغلت ← بنبلّش المسح
  void _onCameraReady() {
    if (!_face || _recognized || !mounted) return;
    if (kidMotionOn(context) && !_line.isAnimating) _line.repeat(reverse: true);
    _tryMatch(0);
  }

  /// الطفل اللي عرفناه (ممكن يكون أخوه، مش اللي فتح وضع الطفل)
  ChildProfile? _found;

  /// مين ممكن يدخل: أطفال الحساب اللي وجوههم مسجّلة، أو بس الطفل المختار
  /// (حسب "الدخول بالوجه" بإعدادات وضع الطفل)
  List<String> get _candidates => faceLoginAnyChild
      ? [
          for (final c in demoChildren)
            if (childModeSetup[c.name] ?? false) c.name,
        ]
      : [_c.name];

  /// بنلقط صورة وبنشوف مين من أطفال الحساب (على الجهاز، والصورة بتنمسح)
  void _tryMatch(int attempt) {
    _timers.add(Timer(const Duration(milliseconds: 1200), () async {
      if (!mounted || _recognized) return;
      final path = await _cam.currentState?.capture();
      final id = path == null ? null : await faceId.identify(path, _candidates, preferred: _c.name);
      if (!mounted || _recognized) return;
      if (id != null) {
        final who = demoChildren.where((c) => c.name == id).firstOrNull ?? _c;
        if (who.name != _c.name) {
          // طفل تاني من نفس الحساب ← بنفتح ملفه هو
          final i = demoChildren.indexOf(who);
          if (i >= 0) currentChildIndex.value = i;
        }
        _found = who;
        setState(() => _recognized = true);
        _line.stop();
        _timers.add(Timer(const Duration(milliseconds: 1200), _openMap));
      } else {
        if (attempt + 1 >= _hintAfter && !_noMatch) setState(() => _noMatch = true);
        _tryMatch(attempt + 1);
      }
    }));
  }

  void _onNoCamera() {
    if (!mounted) return;
    _line.stop();
    setState(() => _noCamera = true);
    _timers.add(Timer(_greeting, _openMap));
  }

  /// بنمسح الوجه بالكاميرا (مسجّل والكاميرا متاحة)
  bool get _scan => _face && !_noCamera;

  @override
  void dispose() {
    _sleep.dispose();
    for (final t in _timers) {
      t.cancel();
    }
    _line.dispose();
    super.dispose();
  }

  void _openMap() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ChildJourneyScreen(child: _found ?? _c)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = (_found ?? _c).firstName;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) exitChildMode(context, _c);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            // تدرّج تيل خفيف من تحت + توهّج سحري فوق (من التصميم)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00D9D9D9), Color(0x3314A6A0)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -16,
              top: -31,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32),
                child: const DecoratedBox(
                  decoration: BoxDecoration(color: Color(0x2616B8B2), shape: BoxShape.circle),
                  child: SizedBox(width: 259, height: 278),
                ),
              ),
            ),
            const Positioned.fill(child: _Sparkles()),
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 24),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Semantics(
                      button: true,
                      label: 'رجوع لولي الأمر (يحتاج الرمز السري)',
                      excludeSemantics: true,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => exitChildMode(context, _c),
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(Icons.arrow_back_ios_new, size: AppSpacing.icon, color: kidInk),
                        ),
                      ),
                    ),
                  ),
                  const Align(alignment: AlignmentDirectional.centerStart, child: _SafePill()),
                  const SizedBox(height: 40),
                  Text(
                    _scan && !_recognized ? 'مرحبًا!' : 'مرحبًا يا $name!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 34, height: 1.25, letterSpacing: -0.85, color: kidInk),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    !_face
                        ? 'هل أنت مستعد للمغامرة؟'
                        : _noCamera
                            ? 'هيا نبدأ!'
                            : _recognized
                                ? 'عرفناك! هيا نبدأ'
                                : _noMatch
                                    ? 'قرّب وجهك من الشاشة، واجعل الضوء أمامك'
                                    : 'انظر إلى الشاشة لنكمل',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, height: 1.5, color: kidTeal),
                  ),
                  const SizedBox(height: 32),
                  Center(child: _hero()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// حجم إطار المسح: أكبر حسب عرض الشاشة (256 على الضيقة لحد 330)
  double get _frame => (MediaQuery.sizeOf(context).width - 48).clamp(256.0, 330.0);

  /// إطار الـ Face ID: هالة، حلقتين، مربع زجاجي فيه شبكة نقاط وخط مسح ووجه مبتسم
  Widget _hero() => Semantics(
        label: !_scan
            ? 'صورة ${_c.firstName}'
            : _recognized
                ? 'تم التعرّف على الوجه'
                : 'نتعرّف على وجهك',
        child: SizedBox.square(
          dimension: _frame,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // هالة ملونة ناعمة
              Positioned.fill(
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.bottomLeft,
                        end: Alignment.topRight,
                        colors: [Color(0x3318B5AE), Color(0x404DE1D9), Color(0x337448D8)],
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: Padding(padding: EdgeInsets.all(8), child: CustomPaint(painter: _DashedCirclePainter())),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x407A4DDB)),
                    ),
                  ),
                ),
              ),
              Container(
                width: _frame * 0.75,
                height: _frame * 0.75,
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(44),
                  border: Border.all(color: AppColors.surface.withValues(alpha: 0.85)),
                  boxShadow: const [
                    BoxShadow(color: Color(0x1F18B5AE), blurRadius: 36, spreadRadius: -10, offset: Offset(0, 16)),
                    BoxShadow(color: Color(0x147448D8), blurRadius: 16, spreadRadius: -4, offset: Offset(0, 4)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(44),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
                      // وجه الطفل من الكاميرا الأمامية (بدون تسجيل)
                      if (_scan)
                        Positioned.fill(
                          child: FaceCamera(
                            key: _cam,
                            placeholder: const SizedBox.shrink(),
                            onReady: _onCameraReady,
                            onUnavailable: _onNoCamera,
                          ),
                        )
                      else
                        ChildAvatar(radius: _frame * 0.235, name: _c.name, photo: _c.photo),
                      // خط المسح: بيرقص حوالين النص ±30% (كل ثانيتين)
                      if (_scan && !_recognized)
                        AnimatedBuilder(
                          animation: _line,
                          builder: (_, _) => Positioned(
                            left: 16,
                            right: 16,
                            top: _frame * 0.375 - 2 + _frame * 0.22 * (2 * Curves.easeInOut.transform(_line.value) - 1),
                            child: Container(
                              height: 4,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                gradient: const LinearGradient(
                                    colors: [Color(0x0018B5AE), Color(0xFF18B5AE), Color(0x0018B5AE)]),
                                boxShadow: const [
                                  BoxShadow(color: Color(0xFF18B5AE), blurRadius: 12),
                                  BoxShadow(color: Color(0x804DE1D9), blurRadius: 24),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // علامة ✓ خضرا لما ينعرف الوجه
              if (_recognized)
                Positioned(
                  right: _frame * 0.125 + 19,
                  bottom: _frame * 0.125 + 8,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Color(0x4010B981), blurRadius: 6, offset: Offset(0, 4)),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: SvgPicture.asset('assets/images/kid_nav/check_white.svg', width: 16, height: 16),
                  ),
                ),
              // نجمة على المدار
              Positioned(
                right: 12,
                top: -4,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x337A4DDB)),
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.asset('assets/images/kid_nav/sparkle_ui_2.svg', width: 24, height: 24),
                ),
              ),
            ],
          ),
        ),
      );
}

/// "● وضع الأمان لمنطقة الأطفال"
class _SafePill extends StatelessWidget {
  const _SafePill();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0x4016B8B2)),
          gradient: const LinearGradient(colors: [Color(0x1F18B5AE), Color(0x1A7448D8)]),
          boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 2, offset: Offset(0, 1))],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('وضع الأمان لمنطقة الأطفال',
                style: TextStyle(fontSize: 12, height: 1.33, fontWeight: FontWeight.w600, color: kidTeal)),
            SizedBox(width: 8),
            CircleAvatar(radius: 4, backgroundColor: AppColors.success),
          ],
        ),
      );
}

/// النجوم الصغيرة حوالين الشاشة (أماكنها من التصميم على 390×852)
class _Sparkles extends StatelessWidget {
  const _Sparkles();

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: LayoutBuilder(
          builder: (_, c) {
            final w = c.maxWidth, h = c.maxHeight;
            Widget at(double x, double y, String svg, double s) => Positioned(
                  left: w * x / 390,
                  top: h * y / 852,
                  child: SvgPicture.asset('assets/images/kid_nav/$svg.svg', width: s, height: s),
                );
            return Stack(
              children: [
                at(70, 139, 'sparkle_cluster', 21),
                at(334, 170, 'sparkle_ui_1', 24),
                at(70, 648, 'sparkle_ui_2', 20),
                at(352, 441, 'dot_ui', 14),
                at(330, 690, 'sparkle_ui_3', 20),
              ],
            );
          },
        ),
      );
}

/// شبكة نقاط 4×4 (تيل وبنفسجي بالتناوب، شفافية 20%)
class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const teal = Color(0x3316B8B2), purple = Color(0x337A4DDB);
    final step = (size.width - 48) / 3;
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        final p = Paint()..color = (r + c).isEven ? teal : purple;
        canvas.drawCircle(Offset(24 + 3 + c * step, 24 + 3 + r * step), 3, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// دائرة مقطّعة حوالين المربع
class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x5916B8B2)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final r = size.shortestSide / 2 - 2;
    final c = size.center(Offset.zero);
    const n = 40;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * 3.14159265 / n;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), a, 0.08, false, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
