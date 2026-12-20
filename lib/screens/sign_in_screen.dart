import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';
import '../models/therapist.dart';
import 'therapist_portal_screens.dart';

/// شاشة تسجيل الدخول (Welcome back)
class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.auth,
    this.onCreateAccount,
    this.onForgotPassword,
    this.onSignedIn,
  });

  final AuthService auth;
  final VoidCallback? onCreateAccount;
  final VoidCallback? onForgotPassword;

  /// بتنادى بعد ما تسجيل الدخول ينجح (بالإيميل أو بجوجل)
  final VoidCallback? onSignedIn;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = PasswordController();
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signIn() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    if (email.isEmpty || _passwordController.text.isEmpty) {
      _showMessage('يرجى إدخال البريد الإلكتروني وكلمة المرور');
      return;
    }
    if (!isValidEmail(email)) {
      _showMessage('يرجى إدخال بريد إلكتروني صحيح');
      return;
    }
    setState(() => _busy = true);
    // نفس شاشة الدخول للكل: حساب أخصائي (عمله فريق عبر) ← شاشات الأخصائي
    final therapist = therapistByEmail(email);
    final password = _passwordController.text;
    try {
      await widget.auth.signIn(email: email, password: password);
      // الدور من Firestore (users/{uid}) ← أخصائي أو ولي أمر
      final profile = widget.auth.profile ?? await widget.auth.loadProfile();
      if (!mounted) return;
      final account = therapistForAccount(email, profile) ?? therapist;
      if (account != null) {
        // أول دخول: كلمة سر جديدة ← الخطة ← تطبيق الأخصائي
        await continueTherapistOnboarding(context, widget.auth, account);
        return;
      }
      widget.onSignedIn?.call();
    } on AuthFailure catch (e) {
      if (mounted) _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      // false = المستخدم سكّر نافذة جوجل بدون ما يختار حساب
      final signedIn = await widget.auth.signInWithGoogle();
      if (!mounted || !signedIn) return;
      final profile = widget.auth.profile ?? await widget.auth.loadProfile();
      if (!mounted) return;
      final therapist = therapistForAccount(widget.auth.currentUser?.email ?? '', profile);
      if (therapist != null) {
        await continueTherapistOnboarding(context, widget.auth, therapist);
        return;
      }
      widget.onSignedIn?.call();
    } on AuthFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // خلفية متدرجة: أبيض من فوق → أخضر فاتح من تحت
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.surface, AppColors.primaryLightHover],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      // زر الرجوع
                      // بعد Log out ما في شاشة وراها، فالسهم بيختفي (ومكانه بيضل)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Visibility(
                          visible: Navigator.canPop(context),
                          maintainSize: true,
                          maintainAnimation: true,
                          maintainState: true,
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back_ios_new,
                                size: AppSpacing.icon),
                            color: AppColors.textDark,
                            onPressed: () => Navigator.maybePop(context),
                          ),
                        ),
                      ),

                      // اللوجو
                      const AbberLogo(size: 110),
                      const SizedBox(height: 4),

                      const Text(
                        'مرحبًا بعودتك',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'يرجى إدخال بياناتك لتسجيل الدخول.',
                        style: TextStyle(fontSize: 14, color: AppColors.textDark),
                      ),
                      const SizedBox(height: 42),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                        child: Column(
                          children: [
                            AuthInputField(
                              controller: _emailController,
                              hint: 'أدخل بريدك الإلكتروني',
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                            ),
                            const SizedBox(height: 24),
                            AuthInputField(
                              controller: _passwordController,
                              hint: 'أدخل كلمة المرور',
                              obscure: _obscure,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) => _signIn(),
                              suffix: IconButton(
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: AppColors.neutralDark,
                                ),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                            const SizedBox(height: 56),

                            // زر SignIn
                            // Figma 07: Primary Medium 48 جوّا الفورم
                            AbberButton('تسجيل الدخول',
                                onTap: _signIn,
                                busy: _busy,
                                size: AbberButtonSize.medium),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      TextButton(
                        onPressed: widget.onForgotPassword,
                        child: const Text(
                          'هل نسيت كلمة المرور؟',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryHover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'ليس لديك حساب؟ ',
                            style: TextStyle(fontSize: 14, color: AppColors.textDark),
                          ),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.onCreateAccount,
                            // بادينغ عمودي عشان مساحة الضغط تكون أكبر
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                'إنشاء حساب',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryHover,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      // Figma 07: الدخول موحّد (ولي الأمر والأخصائي والأدمن) بدون رابط «أنا أخصائي»
                      const Spacer(),
                      const SizedBox(height: 32),

                      // ---- OR ----
                      const Row(
                        children: [
                          Expanded(
                            child: Divider(
                                color: AppColors.neutralLightActive,
                                thickness: 1,
                                indent: AppSpacing.screen),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text('أو',
                                style: TextStyle(fontSize: 14, color: AppColors.textDark)),
                          ),
                          Expanded(
                            child: Divider(
                                color: AppColors.neutralLightActive,
                                thickness: 1,
                                endIndent: AppSpacing.screen),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // أزرار السوشال
                      SocialSignInRow(onGoogle: _signInWithGoogle),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
