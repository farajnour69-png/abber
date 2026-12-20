import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/screen_header.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';

/// شاشة نسيت كلمة السر
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.auth});

  final AuthService auth;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (_emailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال بريدك الإلكتروني')),
      );
      return;
    }
    if (!isValidEmail(_emailController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال بريد إلكتروني صحيح')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.auth.sendPasswordReset(_emailController.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال رابط إعادة التعيين! تحقق من بريدك.')),
      );
    } on AuthFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // expand عشان التدرّج يغطي الشاشة كلها حتى لو المحتوى قصير
        constraints: const BoxConstraints.expand(),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.6, 1.0],
            colors: [AppColors.surface, AppColors.neutralLight, AppColors.primaryLightHover],
          ),
        ),
        // العنوان بالنص وعلى بعد 66 من أعلى الشاشة (ScreenHeader)
        child: Column(
          children: [
            const ScreenHeader(
              title: 'نسيت كلمة المرور',
              titleStyle: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
            Expanded(
        child: SafeArea(
          top: false,
          // scroll عشان الكيبورد ما يعمل overflow عالشاشات القصيرة
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                const Text(
                  'أدخل البريد الإلكتروني المرتبط بحسابك، وسنرسل لك رابطاً لإعادة تعيين كلمة المرور.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'البريد الإلكتروني',
                  style: TextStyle(fontSize: 13, color: AppColors.textDark),
                ),
                const SizedBox(height: 8),
                AuthInputField(
                  controller: _emailController,
                  hint: 'مثال: name@example.com',
                  suffix: const Icon(Icons.mail_outline, color: AppColors.neutralDark),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.email],
                  onSubmitted: (_) => _sendCode(),
                ),
                const SizedBox(height: 28),

                // زر الإرسال
                // Figma 09: Primary Medium 48
                AbberButton('إرسال رابط إعادة التعيين',
                    onTap: _sendCode, busy: _busy, size: AbberButtonSize.medium),
                const SizedBox(height: 32),

                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'العودة إلى ',
                        style: TextStyle(fontSize: 13, color: AppColors.textDark),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.maybePop(context),
                        // بادينغ عمودي عشان مساحة الضغط تكون أكبر
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            'تسجيل الدخول',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
            ),
          ],
        ),
      ),
    );
  }
}
