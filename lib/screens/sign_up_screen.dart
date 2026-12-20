import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../utils/validators.dart';
import 'terms_screen.dart';
import 'therapist_portal_screens.dart' show openTherapistJoin;
import '../widgets/auth_widgets.dart';

/// شاشة إنشاء حساب (Create Account)
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({
    super.key,
    required this.auth,
    this.onLogIn,
    this.onSignedUp,
    this.onSignedIn,
  });

  final AuthService auth;
  final VoidCallback? onLogIn;

  /// بتنادى بعد الدخول بجوجل (حساب جوجل ما بيحتاج تأكيد إيميل)
  final VoidCallback? onSignedIn;

  /// بتنادى بعد ما الحساب ينشأ ورابط التأكيد ينبعت، ومعها إيميل المستخدم
  final ValueChanged<String>? onSignedUp;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = PasswordController();
  final _confirmController = PasswordController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _agree = true;
  bool _busy = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (_nameController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تعبئة جميع الحقول')),
      );
      return;
    }
    if (!isValidEmail(_emailController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال بريد إلكتروني صحيح')),
      );
      return;
    }
    if (!_agree) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى الموافقة على الشروط والأحكام')),
      );
      return;
    }
    if (!PasswordRules(_passwordController.text).ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('كلمة المرور: 8 أحرف إنجليزية على الأقل، فيها حرف كبير وحرف صغير ورقم')),
      );
      return;
    }
    if (_passwordController.text != _confirmController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('كلمتا المرور غير متطابقتين')),
      );
      return;
    }
    final email = _emailController.text.trim();
    setState(() => _busy = true);
    try {
      await widget.auth.signUp(
        name: _nameController.text.trim(),
        email: email,
        password: _passwordController.text,
      );
      if (!mounted) return;
      widget.onSignedUp?.call(email);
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
  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      // false = المستخدم سكّر نافذة جوجل بدون ما يختار حساب
      final signedIn = await widget.auth.signInWithGoogle();
      if (!mounted || !signedIn) return;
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

  /// بتفتح الشروط، ولو المستخدم كبس Accept & Continue بتتعلّم الموافقة
  Future<void> _openTerms() async {
    final accepted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const TermsScreen()),
    );
    if (accepted == true && mounted) setState(() => _agree = true);
  }

  Widget _eye(bool obscure, VoidCallback onTap) => IconButton(
        icon: Icon(
          obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          // نفس لون أيقونات الخانات التانية (الشخص، الإيميل)
          color: AppColors.neutralDark,
        ),
        onPressed: onTap,
      );

  @override
  Widget build(BuildContext context) {
    // 66 من أعلى الشاشة؛ الـ SafeArea بتنزّل المحتوى تحت شريط الساعة،
    // فبنطرح ارتفاعه
    final statusBar = MediaQuery.paddingOf(context).top;
    final logoTop = (66 - statusBar).clamp(0.0, 66.0);

    return Scaffold(
      body: Container(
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
                      Stack(
                        children: [
                          // الشعار على بعد 66 من أعلى الشاشة (من ضمنها شريط الساعة)
                          Padding(
                            padding: EdgeInsets.only(top: logoTop),
                            child: const Align(
                              alignment: Alignment.topCenter,
                              child: AbberLogo(size: 90),
                            ),
                          ),
                          // بدون شاشة وراها (بعد Log out) السهم بيختفي
                          Align(
                              alignment: AlignmentDirectional.topStart,
                              child: Visibility(
                                visible: Navigator.canPop(context),
                                child: IconButton(
                                  icon: const Icon(Icons.arrow_back_ios_new,
                                      size: AppSpacing.icon),
                                  color: AppColors.textDark,
                                  onPressed: () => Navigator.maybePop(context),
                                ),
                              ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'إنشاء حساب',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'انضم إلينا لتبدأ المتابعة والتحسّن.',
                        style: TextStyle(fontSize: 14, color: AppColors.textDark),
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                        child: Column(
                          children: [
                            AuthInputField(
                              controller: _nameController,
                              hint: 'الاسم الكامل',
                              suffix: const Icon(Icons.person_outline, color: AppColors.neutralDark),
                              keyboardType: TextInputType.name,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                            ),
                            const SizedBox(height: 16),
                            AuthInputField(
                              controller: _emailController,
                              hint: 'البريد الإلكتروني',
                              suffix: const Icon(Icons.mail_outline, color: AppColors.neutralDark),
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                            ),
                            const SizedBox(height: 16),
                            AuthInputField(
                              controller: _passwordController,
                              hint: 'أدخل كلمة المرور',
                              obscure: _obscure1,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.newPassword],
                              suffix: _eye(_obscure1,
                                  () => setState(() => _obscure1 = !_obscure1)),
                            ),
                            const SizedBox(height: 16),
                            AuthInputField(
                              controller: _confirmController,
                              hint: 'أعد إدخال كلمة المرور',
                              obscure: _obscure2,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.newPassword],
                              onSubmitted: (_) => _signUp(),
                              suffix: _eye(_obscure2,
                                  () => setState(() => _obscure2 = !_obscure2)),
                            ),
                            // المسافات من التصميم: 16 بين الخانات، 24 للموافقة وللزر
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: Checkbox(
                                    value: _agree,
                                    activeColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    onChanged: (v) => setState(() => _agree = v ?? false),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                // Wrap عشان النص ينزل سطر عالشاشات الضيقة بدل الـ overflow
                                Expanded(
                                  child: Wrap(
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      const Text(
                                        'أوافق على ',
                                        style: TextStyle(
                                            fontSize: 17, color: AppColors.textDark),
                                      ),
                                      GestureDetector(
                                        onTap: _openTerms,
                                        child: const Text(
                                          'الشروط والأحكام',
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            // Figma 08: Primary Medium 48 جوّا الفورم
                            AbberButton('إنشاء حساب',
                                onTap: _signUp,
                                busy: _busy,
                                size: AbberButtonSize.medium),
                          ],
                        ),
                      ),
                      // 14 + بادينغ الرابط (10) = 24 بين الزر وسطر Already have an account
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'لديك حساب؟ ',
                            style: TextStyle(fontSize: 14, color: AppColors.textDark),
                          ),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.onLogIn ?? () => Navigator.maybePop(context),
                            // بادينغ عمودي عشان مساحة الضغط تكون أكبر
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                'سجّل الدخول',
                                style: TextStyle(fontSize: 14, color: AppColors.primaryActive),
                              ),
                            ),
                          ),
                        ],
                      ),
                      // بنفس ستايل «لديك حساب؟» ← أول شاشة بطلب الانضمام
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'هل تريد الانضمام لعبّر كمستشار؟ ',
                              style: TextStyle(fontSize: 14, color: AppColors.textDark),
                            ),
                            GestureDetector(
                              key: const ValueKey('signup-join-therapist'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => openTherapistJoin(context),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Text(
                                  'قدّم طلبك',
                                  style: TextStyle(fontSize: 14, color: AppColors.primaryActive),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 24),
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
