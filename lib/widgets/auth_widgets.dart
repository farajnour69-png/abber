import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'password_controller.dart';

export 'password_controller.dart' show PasswordController, PasswordRules, PasswordTextField;

/// ويدجتس مشتركة بين شاشات SignIn و Signup

/// اللوجو الكامل (نفس القطع التلاتة تبع السبلاش)
class AbberLogo extends StatelessWidget {
  const AbberLogo({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    // الرسمة مزاحة شوي لليسار جوّا الصور، فبنزيح اللوجو لليمين ليصير بالنص
    return Transform.translate(
      offset: Offset(size * 0.042, 0),
      child: SizedBox(
        width: size,
        height: size * 0.66,
        child: Stack(
          fit: StackFit.expand,
          children: const [
            Image(image: AssetImage('assets/images/logo_parent_purple.png')),
            Image(image: AssetImage('assets/images/logo_parent_green.png')),
            Image(image: AssetImage('assets/images/logo_child.png')),
          ],
        ),
      ),
    );
  }
}

/// خانة إدخال بيضاء مع ظل خفيف
class AuthInputField extends StatelessWidget {
  const AuthInputField({
    super.key,
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    // كلمة سر بـ PasswordController ← خانة نص عادية (عربي وإنجليزي وأرقام)
    // والكونترولر بيرسمها نقاط
    final c = controller;
    final masked = c is PasswordController;
    if (masked) c.obscure = obscure;
    // الإيميل وكلمة السر: إنجليزي بس، من اليسار لليمين (الاسم بيضل حر)
    final english = masked || obscure || keyboardType == TextInputType.emailAddress;
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure && !masked,
        keyboardType: masked ? TextInputType.visiblePassword : keyboardType,
        inputFormatters: english ? [englishOnly] : null,
        textDirection: english ? TextDirection.ltr : null,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        onSubmitted: onSubmitted,
        // الضغط برا الخانة بيسكّر الكيبورد
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        autocorrect: false,
        enableSuggestions: !obscure && !masked,
        // كلمة السر ما بتنحفظ بذاكرة الكيبورد، وما بتنسخ وهي مخفية
        enableIMEPersonalizedLearning: !masked,
        enableInteractiveSelection: !(masked && obscure),
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          // التلميح عربي فبيضل من اليمين حتى لو الكتابة إنجليزي
          hintTextDirection: TextDirection.rtl,
          hintStyle: const TextStyle(fontSize: 14, color: AppColors.neutralDark),
          // Default بدون حدود، ولما تنكبس الخانة بيطلع إطار Primary
          border: AppInputBorders.idle(),
          enabledBorder: AppInputBorders.idle(),
          focusedBorder: AppInputBorders.focused(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          suffixIcon: suffix,
        ),
      ),
    );
  }
}

/// زر دائري أبيض للسوشال
class SocialButton extends StatelessWidget {
  const SocialButton({super.key, required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: Colors.black38,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 48, height: 48, child: Center(child: child)),
      ),
    );
  }
}

/// حرف G ملوّن بدل أيقونة جوجل
class GoogleG extends StatelessWidget {
  const GoogleG({super.key});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (rect) => const SweepGradient(
        colors: [
          Color(0xFF4285F4),
          Color(0xFF34A853),
          Color(0xFFFBBC05),
          Color(0xFFEA4335),
          Color(0xFF4285F4),
        ],
      ).createShader(rect),
      child: const Text(
        'G',
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white),
      ),
    );
  }
}

/// سبينر صغير بيطلع داخل الزر وقت الانتظار
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key, this.color = Colors.white});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CircularProgressIndicator(strokeWidth: 2.5, color: color),
    );
  }
}

/// زر الدخول بجوجل المشترك بين SignIn و Signup (Apple و Facebook انشالوا)
class SocialSignInRow extends StatelessWidget {
  const SocialSignInRow({super.key, required this.onGoogle});

  final VoidCallback onGoogle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        button: true,
        label: 'المتابعة باستخدام Google',
        child: SocialButton(onTap: onGoogle, child: const GoogleG()),
      ),
    );
  }
}
