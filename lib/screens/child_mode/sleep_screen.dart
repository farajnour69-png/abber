import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../widgets/abber_mascot.dart';
import '../../widgets/mascot_image.dart';
import '../child_mode_setup_screens.dart';
import '../child_switcher_sheet.dart';
import '../main_shell.dart';
import 'child_face_login_screen.dart';
import 'kid_widgets.dart';

// ===================================================================
// وضع السكون: الطفل طلع من التطبيق (أو راح لتطبيق تاني) ورجع
// ← عبر نايم على غيمة. الطفل بيصحّيه ← مسح الوجه.
// ولي الأمر ← الأيقونة الصغيرة ← PIN ← شاشة ولي الأمر.
// ===================================================================

/// بيراقب التطبيق وقت Child Mode: إذا راح للخلفية ورجع ← [onReturn]
class ChildModeSleepWatcher with WidgetsBindingObserver {
  ChildModeSleepWatcher(this.onReturn) {
    WidgetsBinding.instance.addObserver(this);
  }

  final VoidCallback onReturn;
  bool _away = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      // hidden/paused = التطبيق مش ظاهر (مش بس نافذة الإذن أو الإشعارات فوقه)
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _away = true;
      case AppLifecycleState.resumed when _away:
        _away = false;
        onReturn();
      default:
    }
  }

  void dispose() => WidgetsBinding.instance.removeObserver(this);
}

/// بيسكّر كل شاشات Child Mode (والشيتات) وبيفتح شاشة السكون فوق شاشة ولي الأمر
void sendChildModeToSleep(BuildContext context, ChildProfile child) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => ChildSleepScreen(child: child)),
    (route) => route.isFirst,
  );
}

// ألوان التصميم (Child 00 – Idle / 00.1 – Waking Up)
const _sleepTop = Color(0xFFEFEAFF);
const _sleepBottom = Color(0xFFCBBEFF);
const _sleepTitle = Color(0xFF5C3AA4);
const _sleepBody = Color(0xFF7A4DDB);
const _wakeTop = Color(0xFFFFF7E3);
const _wakeBottom = Color(0xFFFFDCC4);
const _wakeText = Color(0xFF59461B);
const _pill = Color(0xD9FFFFFF); // أبيض 85%

class ChildSleepScreen extends StatefulWidget {
  const ChildSleepScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  State<ChildSleepScreen> createState() => _ChildSleepScreenState();
}

class _ChildSleepScreenState extends State<ChildSleepScreen>
    with SingleTickerProviderStateMixin {
  late final _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  bool _awake = false;
  Timer? _wakeTimer;

  @override
  void initState() {
    super.initState();
    // نايم قاعد على غيمة (مش نايم واقف)
    abber.hold(AbberGesture.sleepCloud);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (kidMotionOn(context) && !_float.isAnimating) {
      _float.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _wakeTimer?.cancel();
    _float.dispose();
    super.dispose();
  }

  /// الطفل كبس على عبر ← بيفتح عيونه، بيتمطّى وبيسلّم وهو قاعد عالغيمة ← مسح الوجه
  void _wakeUp() {
    if (_awake) return;
    setState(() => _awake = true);
    _wakeTimer = Timer(const Duration(milliseconds: 2800), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ChildFaceLoginScreen(child: widget.child)),
      );
    });
  }

  /// ولي الأمر ← PIN ← شاشة ولي الأمر (نفس طلعة Child Mode)
  Future<void> _guardian() async {
    if (_awake) return;
    final ok = await askGuardianPin(context);
    if (ok && mounted) {
      abber.stop();
      selectChild(widget.child);
      goToHomeTab(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titleColor = _awake ? _wakeText : _sleepTitle;
    final bodyColor = _awake ? _wakeText : _sleepBody;
    return PopScope(
      // زر الرجوع ما بيطلّع من Child Mode
      canPop: false,
      child: Scaffold(
        backgroundColor: _awake ? _wakeTop : _sleepTop,
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 450),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _awake ? const [_wakeTop, _wakeBottom] : const [_sleepTop, _sleepBottom],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(child: _Sparkles(gold: _awake)),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, c) {
                    // بالتصميم عبر 300×310 على شاشة 852؛ بيصغر عالشاشات القصيرة
                    final mascot = (c.maxHeight * 0.42).clamp(150.0, 310.0);
                    return Column(
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(0, 12, 24, 0),
                            child: _guardianButton(),
                          ),
                        ),
                        SizedBox(height: c.maxHeight < 600 ? 8 : 28),
                        Text(
                          _awake ? 'أيقظتني!' : 'عبّر نائم…',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 24, height: 1.25, color: titleColor),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _awake ? 'لنتأكّد أنه أنت…' : 'اضغط عليه ليستيقظ',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, height: 1.35, color: bodyColor),
                        ),
                        const Spacer(),
                        _sleepingAbber(mascot),
                        const SizedBox(height: 24),
                        // تلميح "اكبس على عبر" (بس وهو نايم)
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 250),
                          opacity: _awake ? 0 : 1,
                          child: _tapHint(),
                        ),
                        const Spacer(flex: 2),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tapHint() => Semantics(
        button: true,
        label: 'اضغط على عبّر',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: _wakeUp,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: _pill, borderRadius: BorderRadius.circular(999)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('اضغط على عبّر', style: TextStyle(fontSize: 15, height: 1.35, color: _sleepBody)),
                const SizedBox(width: 8),
                SvgPicture.asset('assets/images/kid_nav/hand_pointer.svg', width: 24, height: 24),
              ],
            ),
          ),
        ),
      );

  Widget _guardianButton() => Semantics(
        button: true,
        label: 'للكبار: أدخلوا الرمز السري',
        excludeSemantics: true,
        child: Material(
          color: _pill,
          shape: const CircleBorder(),
          child: InkWell(
            key: const ValueKey('sleep-guardian'),
            customBorder: const CircleBorder(),
            onTap: _guardian,
            // 40 بالتصميم؛ 48 مساحة الضغط
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: SvgPicture.asset(
                  _awake ? 'assets/images/kid_nav/lock_gold.svg' : 'assets/images/kid_nav/lock_purple.svg',
                  width: 24,
                  height: 24,
                ),
              ),
            ),
          ),
        ),
      );

  /// الحركة شغّالة (مش "تقليل الحركة" بالجهاز، ومش بالاختبارات)
  bool get _animated => kidMotionOn(context);

  /// صورة التصميم الثابتة: نايم عالغيمة (مع القمر والـ zzz) / صاحي ومتمطّي
  Widget _still(double size) => Image.asset(
        _awake ? 'assets/images/mascot/abber_wake.png' : 'assets/images/mascot/abber_sleep.png',
        key: ValueKey('sleep-still-$_awake'),
        width: size,
        height: size,
        fit: BoxFit.contain,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(1, 720),
        gaplessPlayback: true,
      );

  Widget _sleepingAbber(double size) {
    return Semantics(
      button: true,
      label: _awake ? 'عبّر مستيقظ' : 'أيقظ عبّر',
      excludeSemantics: true,
      child: GestureDetector(
        key: const ValueKey('sleep-abber'),
        behavior: HitTestBehavior.opaque,
        onTap: _wakeUp,
        child: AnimatedBuilder(
          animation: _float,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, -8 * Curves.easeInOut.transform(_float.value)),
            child: child,
          ),
          child: SizedBox.square(
            dimension: size,
            // عبر متحرك (نايم عالغيمة بيتنفّس ← صاحي وقاعد عالغيمة)
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, a) => ScaleTransition(
                scale: Tween(begin: 0.92, end: 1.0).animate(a),
                child: FadeTransition(opacity: a, child: child),
              ),
              child: _animated
                  ? MascotGif(
                      _awake ? 'sit_cloud' : 'sleep_cloud',
                      key: ValueKey('sleep-anim-$_awake'),
                      size: size,
                      fallback: _still(size),
                    )
                  : _still(size),
            ),
          ),
        ),
      ),
    );
  }
}

/// النجوم الصغيرة (أماكنها من التصميم على شاشة 393×852): بيضا وهو نايم، دهبية وهو صاحي
class _Sparkles extends StatelessWidget {
  const _Sparkles({required this.gold});
  final bool gold;

  // (x من اليسار، y من فوق، الحجم) كنسبة من الشاشة
  static const _spots = [
    (60 / 393, 210 / 852, 14.0),
    (318 / 393, 236 / 852, 18.0),
    (96 / 393, 590 / 852, 12.0),
    (300 / 393, 560 / 852, 10.0),
    (180 / 393, 120 / 852, 10.0),
    (340 / 393, 140 / 852, 12.0),
  ];

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: LayoutBuilder(
          builder: (_, c) => Stack(
            children: [
              for (final (x, y, s) in _spots)
                Positioned(
                  left: c.maxWidth * x,
                  top: c.maxHeight * y,
                  child: SvgPicture.asset(
                    gold ? 'assets/images/kid_nav/sparkle_gold.svg' : 'assets/images/kid_nav/sparkle_purple.svg',
                    width: s,
                    height: s,
                  ),
                ),
            ],
          ),
        ),
      );
}
