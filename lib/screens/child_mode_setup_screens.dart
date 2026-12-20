import '../widgets/password_controller.dart';
import '../services/face_id.dart';
import '../services/pin_store.dart';
export '../services/pin_store.dart';
import '../widgets/face_camera.dart';
import '../widgets/photo.dart';
import 'dart:async';
import 'dart:collection' show MapBase;
import 'dart:math';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/child_progress.dart' show journeyOpenAll;
import '../theme/app_colors.dart';
import 'sign_recorder_screens.dart';
import '../services/auth_service.dart';
import '../widgets/app_ui.dart';
import '../widgets/child_avatar.dart';
import '../widgets/screen_header.dart';
import '../widgets/no_child_state.dart';
import 'add_child_screens.dart';
import 'child_mode/child_face_login_screen.dart';
import 'child_switcher_sheet.dart';
import 'main_shell.dart';

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _purple = AppColors.secondary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;

// الزر الرئيسي من الديزاين سيستم (Large 56)
Widget _primaryButton(String text, VoidCallback? onTap) =>
    AbberButton(text, onTap: onTap);

// ===================================================================
// Step 1 of 2 · Face Login
// ===================================================================

enum _ScanState { idle, scanning, done }

class FaceLoginScreen extends StatefulWidget {
  const FaceLoginScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  State<FaceLoginScreen> createState() => _FaceLoginScreenState();
}

class _FaceLoginScreenState extends State<FaceLoginScreen>
    with SingleTickerProviderStateMixin {
  late final _line = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  Timer? _timer;
  _ScanState _state = _ScanState.idle;

  ChildProfile get _c => widget.child;

  @override
  void dispose() {
    _timer?.cancel();
    _line.dispose();
    super.dispose();
  }

  /// "ابدأ مسح الوجه" ← بتفتح الكاميرا الأمامية، والمسح بيبلّش لما تشتغل
  void _startScan() => setState(() => _state = _ScanState.scanning);

  final _cam = GlobalKey<FaceCameraState>();

  /// الكاميرا اشتغلت ← بعد ثانية بنلقط 3 صور وبنسجّل بصمة الوجه على الجهاز
  void _onCameraReady() {
    if (!mounted || _state != _ScanState.scanning) return;
    _line.repeat(reverse: true);
    _timer = Timer(const Duration(milliseconds: 1200), _register);
  }

  Future<void> _register() async {
    final shots = <String>[];
    for (var i = 0; i < 3 && mounted; i++) {
      final p = await _cam.currentState?.capture();
      if (p != null) shots.add(p);
      if (i < 2) await Future<void>.delayed(const Duration(milliseconds: 600));
    }
    final ok = shots.isEmpty ? 0 : await faceId.register(_c.name, shots);
    if (!mounted) return;
    _line.stop();
    if (ok > 0) {
      setState(() => _state = _ScanState.done);
    } else {
      setState(() => _state = _ScanState.idle);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(
            content: Text('ما قدرنا نشوف الوجه منيح. قرّب الجوال، وخلّي الإضاءة أقوى، وجرّب كمان.')));
    }
  }

  void _onNoCamera() {
    if (!mounted) return;
    _line.stop();
    setState(() => _state = _ScanState.idle);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(
          content: Text('ما قدرنا نفتح الكاميرا. اسمح للتطبيق باستخدامها، أو تخطَّ واستخدم الرمز السري.')));
  }

  void _goToPin() {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final face = _state == _ScanState.done;
    // في PIN للحساب من قبل (طفل تاني)؟ بنتخطّى خطوة الـ PIN
    if (hasGuardianPin) {
      childModeSetup[_c.name] = face;
      _goToReady(context, _c);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => GuardianPinScreen(child: _c, faceRegistered: face)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _c.firstName;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ScreenHeader(title: 'إعداد وضع الطفل'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 8, AppSpacing.screen, 24),
              children: [
                const StepProgress(
                    label: 'الخطوة 1 من 2 · الدخول بالوجه',
                    trailing: '50%',
                    value: 0.5),
                const SizedBox(height: 22),
                Text('لنسجّل وجه $name',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 8),
                Text(
                  '${_c.gender == 'بنت' ? 'ستستخدم $name وجهها' : 'سيستخدم $name وجهه'} لفتح وضع الطفل. بيانات الوجه مشفّرة وتبقى على هذا الجهاز فقط.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, height: 1.45, color: _grey),
                ),
                const SizedBox(height: 22),
                Center(child: _scanFrame()),
                const SizedBox(height: 14),
                Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('● ${_c.name} • ${yearsLabel(_c.age)}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _tealDark)),
                  ),
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shield_outlined, size: 14, color: _purple),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text('حماية على مستوى الجهاز',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _purple)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Tip(Icons.wb_sunny_outlined, 'ابحث عن إضاءة أكثر',
                        AppColors.warningLightHover, AppColors.warningDark),
                    SizedBox(width: 8),
                    _Tip(Icons.smartphone_outlined, 'ارفع الهاتف',
                        AppColors.primaryLight, _tealDark),
                    SizedBox(width: 8),
                    _Tip(Icons.sentiment_satisfied_alt, 'اخلع القبعة',
                        AppColors.secondaryLight, _purple),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen, 8, AppSpacing.screen, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              switch (_state) {
                _ScanState.idle => _primaryButton('ابدأ مسح الوجه', _startScan),
                _ScanState.scanning => _primaryButton('جارٍ المسح…', null),
                _ScanState.done => _primaryButton('متابعة', _goToPin),
              },
              TextButton(
                onPressed: _state == _ScanState.scanning ? null : _goToPin,
                child: const Text('تخطٍّ الآن — استخدام الرمز السري فقط',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: _grey)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scanFrame() {
    const w = 200.0, h = 220.0;
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _CornersPainter())),
          // الكاميرا الأمامية وقت المسح (بدون تسجيل)، وإلا صورة الطفل
          if (_state == _ScanState.scanning)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: FaceCamera(
                    key: _cam,
                    placeholder: const ColoredBox(
                      color: AppColors.primaryLight,
                      child: Center(child: CircularProgressIndicator(color: _teal)),
                    ),
                    onReady: _onCameraReady,
                    onUnavailable: _onNoCamera,
                  ),
                ),
              ),
            )
          else
          Center(
            child: CircleAvatar(
              radius: 64,
              backgroundColor: AppColors.primaryLight,
              backgroundImage:
                  _c.photo == null ? null : photoProvider(_c.photo!),
              child: _c.photo == null
                  ? Text(_c.name[0].toUpperCase(),
                      style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w700,
                          color: _tealDark))
                  : null,
            ),
          ),
          if (_state == _ScanState.scanning)
            AnimatedBuilder(
              animation: _line,
              builder: (_, _) => Positioned(
                left: 16,
                right: 16,
                top: 16 + (h - 32) * _line.value,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: _teal,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [
                      BoxShadow(
                          color: _teal.withValues(alpha: 0.6), blurRadius: 10),
                    ],
                  ),
                ),
              ),
            ),
          if (_state == _ScanState.done)
            Positioned(
              left: 0,
              right: 0,
              bottom: 6,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.successLightHover,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('تم تسجيل الوجه ✓',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.successDark)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// زوايا سودا حوالين إطار المسح
class _CornersPainter extends CustomPainter {
  const _CornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.textDark
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 28.0;
    final w = size.width, h = size.height;
    // فوق يسار
    canvas.drawLine(Offset.zero, const Offset(l, 0), p);
    canvas.drawLine(Offset.zero, const Offset(0, l), p);
    // فوق يمين
    canvas.drawLine(Offset(w, 0), Offset(w - l, 0), p);
    canvas.drawLine(Offset(w, 0), Offset(w, l), p);
    // تحت يسار
    canvas.drawLine(Offset(0, h), Offset(l, h), p);
    canvas.drawLine(Offset(0, h), Offset(0, h - l), p);
    // تحت يمين
    canvas.drawLine(Offset(w, h), Offset(w - l, h), p);
    canvas.drawLine(Offset(w, h), Offset(w, h - l), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Tip extends StatelessWidget {
  const _Tip(this.icon, this.text, this.bg, this.fg);
  final IconData icon;
  final String text;
  final Color bg, fg;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.neutralLightActive),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: bg,
                child: Icon(icon, size: AppSpacing.icon, color: fg),
              ),
              const SizedBox(height: 8),
              Text(text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600, color: _ink)),
            ],
          ),
        ),
      );
}

// ===================================================================
// حالة Child Mode
// ===================================================================

// Guardian PIN واحد للحساب كله (لكل الأطفال): services/pin_store.dart
// (hash مع salt بالتخزين الآمن على الجهاز، مش الرقم نفسه).

/// الأطفال اللي خلّصوا Set Up Child Mode: الاسم ← الوجه مسجّل؟ (false = Skip).
/// بينحفظ على الجهاز (shared_preferences) لكل حساب حقيقي بمعرّف الطفل —
/// services/child_mode_store.dart. بيانات الوجه نفسها بتضل بـ face_id.
final childModeSetup = ChildModeSetupMap();

/// Map عادي، بس كل تغيير بيبلّغ [onChildModeSetupChanged] (عشان ينحفظ)
class ChildModeSetupMap extends MapBase<String, bool> {
  final _m = <String, bool>{};

  /// بتعيّنه خدمة الحفظ للحساب الحقيقي. null = بالذاكرة بس (ديمو / اختبارات)
  static void Function()? onChildModeSetupChanged;

  void _changed() => onChildModeSetupChanged?.call();

  @override
  bool? operator [](Object? key) => _m[key];

  @override
  void operator []=(String key, bool value) {
    _m[key] = value;
    _changed();
  }

  @override
  void clear() {
    _m.clear();
    _changed();
  }

  @override
  Iterable<String> get keys => _m.keys;

  @override
  bool? remove(Object? key) {
    final v = _m.remove(key);
    if (v != null) _changed();
    return v;
  }

  /// تحميل من الجهاز بدون ما يرجع ينحفظ
  void replaceSilently(Map<String, bool> m) => _m
    ..clear()
    ..addAll(m);
}

/// الدخول بالوجه: true = الكاميرا بتعرف أي طفل من العائلة وبتفتح ملفه،
/// false = بس الطفل اللي فتح له ولي الأمر وضع الطفل.
/// بينحفظ على الجهاز مع قائمة وضع الطفل (services/child_mode_store.dart)
bool faceLoginAnyChild = true;

bool isChildModeReady(ChildProfile child) =>
    hasGuardianPin && childModeSetup.containsKey(child.name);

/// زر "Enter Child Mode": طفل مش مجهّز ← Set Up Child Mode، مجهّز ← Child Mode مباشرة
void enterChildMode(BuildContext context, ChildProfile child) {
  if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => isChildModeReady(child)
          ? ChildFaceLoginScreen(child: child)
          : FaceLoginScreen(child: child),
    ),
  );
}

/// بعد ما تخلص الخطوات: Child Mode Ready، والرجوع ما بيرجع عالـ PIN pad
void _goToReady(BuildContext context, ChildProfile child) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => ChildModeReadyScreen(child: child)),
    (route) => route.isFirst,
  );
}

// ===================================================================
// Step 2 of 2 · Guardian PIN
// ===================================================================

class GuardianPinScreen extends StatefulWidget {
  const GuardianPinScreen({
    super.key,
    required this.child,
    this.faceRegistered = false,
  }) : changing = false;

  /// تغيير الـ PIN من Child Mode Settings (بعد التحقق من القديم)
  const GuardianPinScreen.change({super.key})
      : child = null,
        faceRegistered = false,
        changing = true;

  final ChildProfile? child;
  final bool faceRegistered;
  final bool changing;

  @override
  State<GuardianPinScreen> createState() => _GuardianPinScreenState();
}

class _GuardianPinScreenState extends State<GuardianPinScreen>
    with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  String _pin = '';
  String? _first; // أول إدخال (قبل التأكيد)
  String? _error;

  /// النقاط والتعليمة (بنمرّرلهم لما تتغيّر الخطوة)
  final _statusKey = GlobalKey();

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _tap(String d) {
    if (_pin.length >= 4) return;
    HapticFeedback.lightImpact();
    setState(() {
      _error = null;
      _pin += d;
    });
    if (_pin.length == 4) _complete();
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _complete() {
    if (_first == null) {
      setState(() {
        _first = _pin;
        _pin = '';
      });
      _revealStatus();
      return;
    }
    if (_pin != _first) {
      _shake.forward(from: 0);
      setState(() {
        _error = 'الرمزان غير متطابقين. حاول مرة أخرى.';
        _first = null;
        _pin = '';
      });
      _revealStatus();
      return;
    }
    setGuardianPin(_pin);
    if (widget.changing) {
      Navigator.pop(context, true);
      return;
    }
    childModeSetup[widget.child!.name] = widget.faceRegistered;
    _goToReady(context, widget.child!);
  }

  /// عالشاشات القصيرة: إذا النقاط طالعين فوق الشاشة بنرجّعهم، واللوحة بتضل ظاهرة تحتهم
  void _revealStatus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _statusKey.currentContext;
      if (ctx == null || !mounted) return;
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 250),
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
    });
  }

  @override
  Widget build(BuildContext context) {
    final confirming = _first != null;
    final c = widget.child;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ScreenHeader(
              title: widget.changing ? 'تغيير الرمز السري' : 'إعداد وضع الطفل'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 8, AppSpacing.screen, 24),
              children: [
                if (!widget.changing)
                  const StepProgress(
                      label: 'الخطوة 2 من 2 · الرمز السري',
                      trailing: '100%',
                      value: 1),
                if (widget.faceRegistered && c != null) ...[
                  const SizedBox(height: 18),
                  Center(child: _FaceRegisteredPill(child: c)),
                ],
                const SizedBox(height: 22),
                Text(
                    confirming
                        ? 'أكّد الرمز السري'
                        : widget.changing
                            ? 'أنشئ رمزاً سرياً جديداً'
                            : 'أنشئ الرمز السري لولي الأمر',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 8),
                Text(
                  confirming
                      ? 'أدخل الأرقام الأربعة نفسها مرة أخرى.'
                      : 'رمز واحد لحسابك، تستخدمه للخروج من وضع الطفل لكل أطفالك.',
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 13, height: 1.45, color: _grey),
                ),
                const SizedBox(height: 22),
                PinDots(
                    key: _statusKey, length: _pin.length, shake: _shake),
                SizedBox(
                  height: 34,
                  // الحالة فوق اللوحة مباشرة، عشان تبيّن حتى عالشاشات الصغيرة
                  // لما العنوان يطلع برّا الشاشة
                  child: Center(
                    child: Text(
                        _error ??
                            (confirming ? 'أدخل الرمز نفسه مرة أخرى' : ''),
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _error != null
                                ? AppColors.errorDark
                                : _tealDark)),
                  ),
                ),
                PinPad(onDigit: _tap, onBackspace: _backspace),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_outline,
                          size: AppSpacing.icon, color: _tealDark),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                            'تُعدّه مرة واحدة فقط، ويمكنك تغييره في أي وقت من الإعدادات.',
                            style: TextStyle(
                                fontSize: 12, height: 1.4, color: _tealDark)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// حبّة بنفسجية: ✓ + صورة الطفل + "`<name>`'s face registered"
class _FaceRegisteredPill extends StatelessWidget {
  const _FaceRegisteredPill({required this.child});
  final ChildProfile child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
        decoration: BoxDecoration(
          color: AppColors.secondaryLight,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 10,
              backgroundColor: AppColors.success,
              child: Icon(Icons.check, size: 13, color: Colors.white),
            ),
            const SizedBox(width: 6),
            ChildAvatar(radius: 11, name: child.name, photo: child.photo),
            const SizedBox(width: 6),
            Flexible(
              child: Text('تم تسجيل وجه ${child.firstName}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _purple)),
            ),
          ],
        ),
      );
}

/// النقاط الأربع، وبتهتز لما الـ PIN غلط
class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.length, required this.shake});
  final int length;
  final Animation<double> shake;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'تم إدخال $length من 4 أرقام',
        child: AnimatedBuilder(
          animation: shake,
          builder: (_, child) {
            final t = shake.value;
            final dx = shake.isAnimating ? sin(t * pi * 6) * 10 * (1 - t) : 0.0;
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 4; i++)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 9),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < length ? _teal : AppColors.surface,
                    border: Border.all(color: _teal, width: 2),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// لوحة أرقام دائرية (1–9 مع الحروف، 0، مسح)
class PinPad extends StatelessWidget {
  const PinPad({super.key, required this.onDigit, required this.onBackspace, this.filled = false});
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  /// شكل شاشة الخروج (15 Parent PIN): أزرار معبّاة أكبر وبلا حروف
  final bool filled;

  static const _letters = {
    '2': 'ABC',
    '3': 'DEF',
    '4': 'GHI',
    '5': 'JKL',
    '6': 'MNO',
    '7': 'PQRS',
    '8': 'TUV',
    '9': 'WXYZ',
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          // 3 أزرار بالسطر، أكبر شي 72 وأصغر شي 56
          // والشاشات القصيرة بتاخد أصغر حجم عشان النقاط والتعليمة يضلوا ظاهرين
          final width = min(c.maxWidth, 280.0);
          final maxSize = MediaQuery.sizeOf(context).height < 600 ? 56.0 : (filled ? 76.0 : 72.0);
          final size = ((width - 2 * 18) / 3).clamp(56.0, maxSize);

          Widget digit(String d) => _PadKey(
                size: size,
                label: d,
                filled: filled,
                onTap: () => onDigit(d),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(d,
                        style: TextStyle(
                            fontSize: filled ? 26 : 24,
                            height: 1.1,
                            fontWeight: filled ? FontWeight.w400 : FontWeight.w600,
                            color: _ink)),
                    if (!filled && _letters[d] != null)
                      Text(_letters[d]!,
                          style: const TextStyle(
                              fontSize: 9,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w600,
                              color: _grey)),
                  ],
                ),
              );

          Widget row(List<Widget> keys) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < keys.length; i++) ...[
                      if (i > 0) const SizedBox(width: 18),
                      keys[i],
                    ],
                  ],
                ),
              );

          // ترتيب لوحة الهاتف حتى بالعربي: 1 عاليسار والحذف تحت عاليمين (زي التصميم)
          return Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
            children: [
              for (final r in [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
              ])
                row([for (final d in r) digit(d)]),
              row([
                SizedBox(width: size, height: size),
                digit('0'),
                _PadKey(
                  size: size,
                  label: 'حذف',
                  outlined: false,
                  onTap: onBackspace,
                  child: const Icon(Icons.backspace_outlined,
                      size: AppSpacing.icon, color: _ink),
                ),
              ]),
            ],
            ),
          );
        },
      );
}

class _PadKey extends StatelessWidget {
  const _PadKey({
    required this.size,
    required this.label,
    required this.onTap,
    required this.child,
    this.outlined = true,
    this.filled = false,
  });

  final double size;
  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool outlined, filled;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: SizedBox(
          width: size,
          height: size,
          child: Material(
            color: !outlined
                ? Colors.transparent
                : (filled ? AppColors.primaryLight : AppColors.surface),
            shape: CircleBorder(
              side: outlined
                  ? BorderSide(color: AppColors.primaryLightActive, width: filled ? 1 : 1.5)
                  : BorderSide.none,
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Center(child: child),
            ),
          ),
        ),
      );
}

// ===================================================================
// Child Mode is ready!
// ===================================================================

class ChildModeReadyScreen extends StatelessWidget {
  const ChildModeReadyScreen({super.key, required this.child});
  final ChildProfile child;

  void _home(BuildContext context) {
    selectChild(child);
    goToHomeTab(context);
  }

  @override
  Widget build(BuildContext context) {
    final face = childModeSetup[child.name] ?? false;
    final name = child.firstName;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned.fill(child: IgnorePointer(child: _Confetti())),
          Column(
            children: [
              ScreenHeader(
                title: 'إعداد وضع الطفل',
                showBack: true,
                onBack: () => _home(context),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen, 12, AppSpacing.screen, 24),
                  children: [
                    Center(
                      child: SizedBox(
                        width: 124,
                        height: 124,
                        child: Stack(
                          children: [
                            Container(
                              width: 124,
                              height: 124,
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: AppColors.primaryLight,
                                shape: BoxShape.circle,
                              ),
                              child: ChildAvatar(
                                  radius: 54,
                                  name: child.name,
                                  photo: child.photo),
                            ),
                            const Positioned(
                              right: 4,
                              bottom: 4,
                              child: CircleAvatar(
                                radius: 16,
                                backgroundColor: AppColors.surface,
                                child: CircleAvatar(
                                  radius: 13,
                                  backgroundColor: _teal,
                                  child: Icon(Icons.check,
                                      size: 16, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text('وضع الطفل جاهز!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: _ink)),
                    const SizedBox(height: 8),
                    Text(
                      face
                          ? (child.gender == 'بنت'
                              ? 'يمكن ل$name الآن فتح رحلة تعلّمها بوجهها.'
                              : 'يمكن ل$name الآن فتح رحلة تعلّمه بوجهه.')
                          : 'يمكن ل$name الآن فتح رحلة التعلّم بمساعدة ولي الأمر.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 14, height: 1.45, color: _grey),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.neutralLightActive),
                      ),
                      child: Column(
                        children: [
                          _StatusRow(
                            icon: Icons.face_retouching_natural,
                            title: 'الدخول بالوجه',
                            subtitle: 'التعرّف على الجهاز نفسه',
                            status: face ? 'فعّال' : 'تم التخطي',
                            on: face,
                          ),
                          const Divider(
                              height: 1, color: AppColors.neutralLightActive),
                          const _StatusRow(
                            icon: Icons.lock_outline,
                            title: 'الرمز السري لولي الأمر',
                            subtitle: 'مطلوب للخروج من وضع الطفل',
                            status: 'تم الإعداد',
                            on: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline,
                              size: AppSpacing.icon, color: _purple),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Text(
                                    'يمكنك تعديل الدخول بالوجه أو الرمز السري في أي وقت من ',
                                    style: TextStyle(
                                        fontSize: 12,
                                        height: 1.4,
                                        color: _ink)),
                                Semantics(
                                  link: true,
                                  child: InkWell(
                                    onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const ChildModeSettingsScreen())),
                                    child: const Text('إعدادات وضع الطفل',
                                        style: TextStyle(
                                            fontSize: 12,
                                            height: 1.4,
                                            fontWeight: FontWeight.w700,
                                            color: _purple,
                                            decoration:
                                                TextDecoration.underline,
                                            decorationColor: _purple)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _primaryButton('افتح وضع الطفل الآن', () {
                      selectChild(child);
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ChildFaceLoginScreen(child: child)),
                        (route) => route.isFirst,
                      );
                    }),
                    const SizedBox(height: 12),
                    AbberButton.secondary('العودة للرئيسية', onTap: () => _home(context)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.on,
  });

  final IconData icon;
  final String title, subtitle, status;
  final bool on;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primaryLight,
              child: Icon(icon, size: AppSpacing.icon, color: _tealDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _ink)),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 12, color: _grey)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(on ? '● $status' : status,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: on ? AppColors.successDark : _grey)),
          ],
        ),
      );
}

/// نقاط ملوّنة ثابتة (كونفيتي)
class _Confetti extends StatelessWidget {
  const _Confetti();

  static const _pieces = [
    (0.08, 110.0, AppColors.primary, 8.0),
    (0.22, 150.0, AppColors.warning, 6.0),
    (0.3, 96.0, AppColors.secondary, 7.0),
    (0.7, 104.0, AppColors.error, 6.0),
    (0.8, 160.0, AppColors.primaryLightActive, 9.0),
    (0.9, 120.0, AppColors.secondaryLightActive, 6.0),
    (0.14, 210.0, AppColors.secondaryLightActive, 5.0),
    (0.86, 220.0, AppColors.warning, 5.0),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => Stack(
          children: [
            for (final p in _pieces)
              Positioned(
                left: c.maxWidth * p.$1,
                top: p.$2,
                child: CircleAvatar(radius: p.$4 / 2, backgroundColor: p.$3),
              ),
          ],
        ),
      );
}

// ===================================================================
// الـ Guardian PIN للخروج من Child Mode
// ===================================================================

/// بيطلب الـ Guardian PIN (true = صح). الطلعة من Child Mode دايماً بتمرق من هون.
/// نفس شكل شاشة إنشاء الـ PIN، بس للإدخال.
Future<bool> askGuardianPin(BuildContext context) async {
  final ok = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => const _ExitPinScreen()),
  );
  return ok == true;
}

class _ExitPinScreen extends StatefulWidget {
  const _ExitPinScreen();

  @override
  State<_ExitPinScreen> createState() => _ExitPinScreenState();
}

class _ExitPinScreenState extends State<_ExitPinScreen>
    with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  final _statusKey = GlobalKey();
  String _pin = '';
  String? _error;

  @override
  void dispose() {
    _lockTick?.cancel();
    _shake.dispose();
    super.dispose();
  }

  /// عدّاد الوقف بعد المحاولات الغلط
  Timer? _lockTick;

  @override
  void initState() {
    super.initState();
    if (pinLockRemaining > Duration.zero) _startLockTick();
  }

  void _startLockTick() {
    _lockTick?.cancel();
    _lockTick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (pinLockRemaining == Duration.zero) t.cancel();
      setState(() {});
    });
  }

  String _lockText() {
    final s = pinLockRemaining.inSeconds + 1;
    return s >= 60
        ? 'محاولات كثيرة. حاول بعد ${(s / 60).ceil()} دقيقة، أو استخدم «نسيت الرمز؟».'
        : 'محاولات كثيرة. حاول بعد $s ثانية، أو استخدم «نسيت الرمز؟».';
  }

  void _tap(String d) {
    if (pinLockRemaining > Duration.zero) {
      _shake.forward(from: 0);
      return;
    }
    if (_pin.length >= 4) return;
    HapticFeedback.lightImpact();
    setState(() {
      _error = null;
      _pin += d;
    });
    if (_pin.length < 4) return;
    final result = checkGuardianPin(_pin);
    if (result == PinCheck.ok) {
      Navigator.pop(context, true);
    } else {
      _shake.forward(from: 0);
      if (result == PinCheck.locked) _startLockTick();
      setState(() {
        _error = result == PinCheck.locked
            ? null
            : pinAttemptsLeft <= 2
                ? 'الرمز غير صحيح. باقي $pinAttemptsLeft ${pinAttemptsLeft == 1 ? 'محاولة' : 'محاولتان'} قبل الإيقاف المؤقت.'
                : 'الرمز غير صحيح. حاول مرة أخرى.';
        _pin = '';
      });
      // عالشاشات القصيرة بنرجّع النقاط والرسالة لجوّا الشاشة
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _statusKey.currentContext;
        if (ctx == null || !mounted) return;
        Scrollable.ensureVisible(ctx,
            duration: const Duration(milliseconds: 250),
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
      });
    }
  }

  /// نسي الـ PIN: بيأكد هويته بحسابه وبيعمل PIN جديد، وبيطلع من Child Mode
  Future<void> _forgot() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPinScreen()),
    );
    if (ok == true && mounted) Navigator.pop(context, true);
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // الرجوع = بيضل جوّا Child Mode
          // بالتصميم (15 Parent PIN): سهم رجوع بس، بلا عنوان
          ScreenHeader(
            title: '',
            showBack: true,
            onBack: () => Navigator.pop(context, false),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 8, AppSpacing.screen, 24),
              children: [
                const SizedBox(height: 40),
                const Text('أدخل الرمز السري',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w400, color: _ink)),
                const SizedBox(height: 8),
                const Text(
                  'أدخل الرمز السري لوليّ الأمر للخروج من وضع الطفل',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.45, color: _grey),
                ),
                const SizedBox(height: 22),
                PinDots(key: _statusKey, length: _pin.length, shake: _shake),
                Container(
                  constraints: const BoxConstraints(minHeight: 34),
                  alignment: Alignment.center,
                  child: Text(pinLockRemaining > Duration.zero ? _lockText() : _error ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.errorDark)),
                ),
                PinPad(onDigit: _tap, onBackspace: _backspace, filled: true),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: _forgot,
                    child: const Text('نسيت الرمز؟',
                        style: TextStyle(
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_outline,
                          size: AppSpacing.icon, color: _tealDark),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                            'هذا هو الرمز نفسه الذي أنشأته لحسابك، ويمكنك تغييره في أي وقت من الإعدادات.',
                            style: TextStyle(
                                fontSize: 12, height: 1.4, color: _tealDark)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ===================================================================
// Child Mode Settings (من Profile ومن شاشة Child Mode Ready)
// ===================================================================

class ChildModeSettingsScreen extends StatefulWidget {
  const ChildModeSettingsScreen({super.key});

  @override
  State<ChildModeSettingsScreen> createState() => _ChildModeSettingsScreenState();
}

class _ChildModeSettingsScreenState extends State<ChildModeSettingsScreen> {
  Future<void> _open(Widget screen) async {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  Future<void> _changePin() async {
    // لازم يعرف القديم قبل ما يغيّره
    final before = pinChangeCount;
    if (!await askGuardianPin(context) || !mounted) return;
    // نسي الـ PIN وعمل واحد جديد من Forgot PIN: خلص، ما في داعي نسأل مرة تانية
    if (pinChangeCount != before) return;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const GuardianPinScreen.change()),
    );
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث الرمز السري')));
    }
  }

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.neutralLightHover),
        ),
        child: child,
      );

  Widget _status(String text, bool on) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: on ? AppColors.successLightHover : AppColors.neutralLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: on ? AppColors.successDark : _grey)),
      );

  Widget _smallButton(String text, VoidCallback onTap, {bool filled = false}) => filled
      ? AbberButton(text, onTap: onTap, size: AbberButtonSize.medium, expand: false)
      : AbberButton.secondary(text, onTap: onTap, size: AbberButtonSize.medium, expand: false);

  @override
  Widget build(BuildContext context) {
    final pin = hasGuardianPin;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ScreenHeader(title: 'إعدادات وضع الطفل'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 24),
              children: [
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.primaryLight,
                            child: Icon(Icons.lock_outline, size: AppSpacing.icon, color: _tealDark),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('الرمز السري لولي الأمر',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
                                Text('رمز واحد للخروج من وضع الطفل لكل أطفالك',
                                    style: TextStyle(fontSize: 12, color: _grey)),
                              ],
                            ),
                          ),
                          _status(pin ? '● تم الإعداد' : 'غير مُعدّ', pin),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (pin)
                        SizedBox(width: double.infinity, child: _smallButton('تغيير الرمز', _changePin))
                      else
                        const Text('ستنشئه عند إعداد وضع الطفل لطفلك الأول.',
                            style: TextStyle(fontSize: 13, color: _grey)),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                // الدخول بالوجه: أي طفل من العائلة أو الطفل المختار بس
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.neutralLightActive),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('الدخول بالوجه',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
                      const SizedBox(height: 4),
                      const Text('مين بيقدر يدخل لما تفتح وضع الطفل؟',
                          style: TextStyle(fontSize: 13, color: _grey)),
                      RadioGroup<bool>(
                        groupValue: faceLoginAnyChild,
                        onChanged: (v) {
                          setState(() => faceLoginAnyChild = v ?? true);
                          ChildModeSetupMap.onChildModeSetupChanged?.call(); // بينحفظ مع القائمة
                        },
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(
                          children: [
                            for (final (any, title, sub) in const [
                              (true, 'أي طفل من العائلة', 'الكاميرا بتعرف مين قدّامها وبتفتح ملفه.'),
                              (false, 'الطفل اللي اخترته بس', 'ما بيفتح إلا إذا كان نفس الطفل.'),
                            ])
                              RadioListTile<bool>(
                                key: ValueKey('face-any-$any'),
                                value: any,
                                activeColor: _teal,
                                contentPadding: EdgeInsets.zero,
                                title: Text(title, style: const TextStyle(fontSize: 14, color: _ink)),
                                subtitle: Text(sub, style: const TextStyle(fontSize: 12, color: _grey)),
                              ),
                          ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text('أطفالك',
                    style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w600, color: _grey)),
                const SizedBox(height: 10),
                if (!hasChildren)
                  const NoChildState(
                    title: 'لا يوجد أطفال بعد',
                    message: 'أضف طفلك أولاً، ثم جهّز له وضع الطفل.',
                  ),
                for (final c in demoChildren) ...[
                  _childCard(c),
                  const SizedBox(height: 12),
                ],
                // للأخصائي: مراجع كاميرا الدروس (بحساب الديمو وبنسخة التطوير بس) — آخر الصفحة
                if (journeyOpenAll || kDebugMode) ...[
                  const SizedBox(height: 10),
                  _card(
                    child: InkWell(
                      key: const ValueKey('open-sign-recorder'),
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => const SignRecorderListScreen())),
                      child: const Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.secondaryLight,
                            child: Icon(Icons.back_hand_outlined, size: AppSpacing.icon, color: AppColors.secondary),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('تسجيل إشارات الكاميرا',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
                                Text('للأخصائي: سجّل كل إشارة مرة عشان كاميرا الدرس تقيّم الطفل',
                                    style: TextStyle(fontSize: 12, color: _grey)),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_left_rounded, color: _grey),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _childCard(ChildProfile c) {
    final ready = isChildModeReady(c);
    final face = childModeSetup[c.name] ?? false;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ChildAvatar(radius: 22, name: c.name, photo: c.photo),
              const SizedBox(width: 12),
              Expanded(
                child: Text(c.name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
              ),
              _status(ready ? '● جاهز' : 'غير مُعدّ', ready),
            ],
          ),
          if (ready) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(face ? Icons.face_retouching_natural : Icons.face_outlined,
                    size: 18, color: face ? _tealDark : _grey),
                const SizedBox(width: 6),
                Text(face ? 'الدخول بالوجه: مفعّل' : 'الدخول بالوجه: متوقف (بمساعدة ولي الأمر)',
                    style: const TextStyle(fontSize: 13, color: _ink)),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (!ready)
            SizedBox(
              width: double.infinity,
              child: _smallButton('إعداد وضع الطفل', () => _open(FaceLoginScreen(child: c)), filled: true),
            )
          else
            Row(
              children: [
                Expanded(
                  child: _smallButton(face ? 'إعادة تسجيل الوجه' : 'تفعيل الدخول بالوجه',
                      () => _open(FaceLoginScreen(child: c))),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _smallButton('فتح وضع الطفل',
                      () => _open(ChildFaceLoginScreen(child: c)), filled: true),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ===================================================================
// Forgot Guardian PIN: تأكيد الهوية بالحساب ← PIN جديد
// ===================================================================

class ForgotPinScreen extends StatefulWidget {
  const ForgotPinScreen({super.key});

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  final _password = PasswordController();
  bool _busy = false;
  bool _hide = true;
  String? _error;

  AuthService get _auth => AuthService.current;
  bool get _hasPassword => _auth.currentUser?.hasPassword ?? true;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy) return;
    if (_hasPassword && _password.text.isEmpty) {
      setState(() => _error = 'يرجى إدخال كلمة المرور');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.reauthenticate(password: _hasPassword ? _password.text : null);
      if (!mounted) return;
      final changed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const GuardianPinScreen.change()),
      );
      if (changed == true && mounted) {
        showAppSnack(context, 'تم تحديث الرمز السري');
        Navigator.pop(context, true);
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = _auth.currentUser?.email ?? '';
    return AppPage(
      title: 'نسيت الرمز السري',
      bottom: PrimaryButton(
        _hasPassword ? 'تأكيد وإنشاء رمز جديد' : 'المتابعة باستخدام Google',
        onTap: _verify,
        busy: _busy,
      ),
      children: [
        const Center(
          child: CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.primaryLight,
            child: Icon(Icons.lock_reset, size: 36, color: _tealDark),
          ),
        ),
        const Text('إعادة تعيين الرمز السري',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _ink)),
        Text(
          _hasPassword
              ? 'حفاظاً على أمان أطفالك، أكّد هويتك بكلمة مرور $email.'
              : 'حفاظاً على أمان أطفالك، أكّد هويتك بحساب Google ‏$email.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, height: 1.45, color: _grey),
        ),
        if (_hasPassword)
          PasswordTextField(
            controller: _password,
            obscure: _hide,
            onSubmitted: (_) => _verify(),
            decoration: InputDecoration(
              labelText: 'كلمة مرور الحساب',
              filled: true,
              fillColor: AppColors.surface,
              border: AppInputBorders.idle(),
              enabledBorder: AppInputBorders.idle(color: AppColors.neutralLightActive),
              focusedBorder: AppInputBorders.focused(),
              suffixIcon: IconButton(
                tooltip: _hide ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: AppColors.neutralDark),
                onPressed: () => setState(() => _hide = !_hide),
              ),
            ),
          ),
        if (_error != null)
          Text(_error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.errorDark)),
        const InfoNote(
            'رمزك الجديد يعمل لكل أطفالك. لا يستطيع الأطفال إعادة تعيينه، فقط صاحب الحساب.',
            icon: Icons.shield_outlined),
      ],
    );
  }
}
