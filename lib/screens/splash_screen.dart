import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';

import '../theme/app_colors.dart';

/// شاشة السبلاش + الترحيب (عَبِّر)
///
/// تسلسل الأنيميشن (حسب الفيديو):
///  1. شاشة بيضاء
///  2. يظهر الطفل (الشكل الأخضر الصغير) بالنص مع تكبير ناعم
///  3. تظهر صورة الخلفية تدريجياً + يدخل الأب (بنفسجي) والأم (أخضر) من الجنبين
///  4. اللوجو بيطلع لفوق شوي وبتظهر كلمة Abber تحته
///  5. اللوجو بيختفي والبوتوم شيت (welcome to Abber) بيطلع من تحت
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.onSignIn, this.onSignUp});

  final VoidCallback? onSignIn;
  final VoidCallback? onSignUp;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // مسارات الصور (لازم تكون موجودة بـ assets/images)
  static const _bg = 'assets/images/splash_bg.png';
  static const _logoChild = 'assets/images/logo_child.png';
  static const _logoLeft = 'assets/images/logo_parent_purple.png';
  static const _logoRight = 'assets/images/logo_parent_green.png';

  static const double _logoSize = 120;

  // صور اللوجو مقاسها 996×632، والرسمة نفسها مش بنص الصورة بالضبط
  // (مزاحة شوي لليسار). هدول الرقمين بيخلّوا الرسمة بنص الشاشة فوق الكلمة.
  static const double _logoAspect = 996 / 632;
  static const double _logoArtShift = 0.042; // نسبة من عرض اللوجو

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5000), // مدة الأنيميشن كاملة
  );

  // كل مرحلة إلها جزء من الـ 5 ثواني (0.0 → 1.0)
  late final Animation<double> _childIn = _step(0.08, 0.22, Curves.easeOutBack);
  late final Animation<double> _bgIn = _step(0.22, 0.42, Curves.easeInOut);
  late final Animation<double> _parentsIn = _step(
    0.30,
    0.48,
    Curves.easeOutCubic,
  );
  // الكلمة بتبلّش تطلع أول ما يوصلوا الأب والأم، بنفس منحنى حركتهم
  late final Animation<double> _nameIn = _step(0.46, 0.62, Curves.easeOutCubic);
  late final Animation<double> _logoOut = _step(0.80, 0.90, Curves.easeIn);
  late final Animation<double> _sheetIn = _step(
    0.80,
    0.97,
    Curves.easeOutCubic,
  );

  Animation<double> _step(double begin, double end, Curve curve) =>
      CurvedAnimation(
        parent: _c,
        curve: Interval(begin, end, curve: curve),
      );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // نحمّل الصور قبل ما يبلّش الأنيميشن عشان ما يصير تقطيع
    Future.wait([
      precacheImage(const AssetImage(_bg), context),
      precacheImage(const AssetImage(_logoChild), context),
      precacheImage(const AssetImage(_logoLeft), context),
      precacheImage(const AssetImage(_logoRight), context),
    ]).whenComplete(() {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return Stack(
            fit: StackFit.expand,
            children: [
              // ===== 1) الخلفية: صورة + تدرّج أخضر من تحت =====
              Opacity(
                opacity: _bgIn.value,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(_bg, fit: BoxFit.cover),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.45, 1.0],
                          colors: [
                            AppColors.primary.withValues(alpha: 0.0),
                            AppColors.primary.withValues(alpha: 0.85),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ===== 2) اللوجو + كلمة Abber =====
              Align(
                alignment: const Alignment(0, -0.02),
                child: Opacity(
                  opacity: 1 - _logoOut.value,
                  // اللوجو والكلمة مجموعة وحدة بنص الشاشة: الكلمة بتنكشف من تحت
                  // اللوجو، واللوجو بيطلع لفوق بنفس اللحظة وبنفس المقدار.
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildLogo(),
                      ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: _nameIn.value.clamp(0.0, 1.0),
                          child: Opacity(
                            opacity: _nameIn.value.clamp(0.0, 1.0),
                            child: const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Text(
                                'عَبِّر',
                                style: TextStyle(
                                  fontSize: 22,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.logoText,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ===== 3) البوتوم شيت =====
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionalTranslation(
                  translation: Offset(0, 1 - _sheetIn.value),
                  child: Opacity(
                    opacity: _sheetIn.value.clamp(0.0, 1.0),
                    child: _WelcomeSheet(
                      minHeight: size.height * 0.40,
                      onSignIn: widget.onSignIn,
                      onSignUp: widget.onSignUp,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// اللوجو مقسوم 3 قطع، كل قطعة PNG بنفس مقاس اللوجو الكامل
  /// (خلفية شفافة)، فبنحطهم فوق بعض وبيركبوا مزبوط.
  Widget _buildLogo() {
    final child = _childIn.value;
    final parents = _parentsIn.value;
    const slide = 28.0; // قديش بيدخلوا من الجنب

    // ارتفاع الصندوق على قد الصورة (بدون فراغ فوق وتحت)، والإزاحة لليمين
    // عشان الرسمة تيجي بنص الشاشة.
    const logoHeight = _logoSize / _logoAspect;

    return Transform.translate(
      offset: const Offset(_logoSize * _logoArtShift, 0),
      child: SizedBox(
        width: _logoSize,
        height: logoHeight,
        child: Stack(
          children: [
            // الأب (بنفسجي) من الشمال
            Opacity(
              opacity: parents,
              child: Transform.translate(
                offset: Offset(-slide * (1 - parents), 0),
                child: Image.asset(
                  _logoLeft,
                  width: _logoSize,
                  height: logoHeight,
                ),
              ),
            ),
            // الأم (أخضر) من اليمين
            Opacity(
              opacity: parents,
              child: Transform.translate(
                offset: Offset(slide * (1 - parents), 0),
                child: Image.asset(
                  _logoRight,
                  width: _logoSize,
                  height: logoHeight,
                ),
              ),
            ),
            // الطفل بالنص
            Opacity(
              opacity: child.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: 0.6 + 0.4 * child, // easeOutBack بيعطي نطّة خفيفة
                // التكبير من مركز رسمة الطفل نفسها مش من مركز الصورة
                alignment: const Alignment(-0.07, 0.19),
                child: Image.asset(
                  _logoChild,
                  width: _logoSize,
                  height: logoHeight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// البوتوم شيت: welcome to Abber + SignIn + Signup
class _WelcomeSheet extends StatelessWidget {
  const _WelcomeSheet({required this.minHeight, this.onSignIn, this.onSignUp});

  // حد أدنى مش ارتفاع ثابت، عشان الشيت يكبر عالشاشات القصيرة بدل الـ overflow
  final double minHeight;
  final VoidCallback? onSignIn;
  final VoidCallback? onSignUp;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
      decoration: const BoxDecoration(
        color: AppColors.sheetBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // المقبض الصغير فوق
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textDark,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 18),
            Text.rich(
              const TextSpan(
                children: [
                  TextSpan(text: 'أهلاً بك في '),
                  TextSpan(
                    text: 'عَبِّر',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w400,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'سجّل الدخول لتكمل رحلتك مع عَبِّر',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textBody),
            ),
            const SizedBox(height: 28),

            // زر SignIn (إطار)
            // Figma 05/06: Secondary Large 56
            AbberButton.secondary('تسجيل الدخول', onTap: onSignIn),
            const SizedBox(height: 16),

            // زر Signup: Primary Large 56
            AbberButton('إنشاء حساب', onTap: onSignUp),
          ],
        ),
      ),
    );
  }
}
