import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';

import '../services/auth_service.dart';
import '../widgets/password_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/screen_header.dart';

const _teal = AppColors.primary;
const _grey = AppColors.neutralDark;
const _cardBg = AppColors.primaryLight;
const _bg = AppColors.background;

class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.child,
    this.subtitle,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      // العنوان بالنص وعلى بعد 66 من أعلى الشاشة (ScreenHeader بدل AppBar)
      body: Column(
        children: [
          ScreenHeader(title: title, subtitle: subtitle),
          Expanded(child: SafeArea(top: false, child: child)),
        ],
      ),
      bottomNavigationBar: bottom,
    );
  }
}

// الزر الرئيسي تحت الشاشة (Large 56 من الديزاين سيستم)
Widget _primaryButton(String text, VoidCallback onTap, {IconData? icon}) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 16),
        child: AbberButton(text, onTap: onTap, icon: icon),
      ),
    );

void _snack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.onForgotPassword});
  final VoidCallback? onForgotPassword;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = PasswordController();
  final _new = PasswordController();
  final _confirm = PasswordController();
  final _obscure = [true, true, true];

  @override
  void initState() {
    super.initState();
    _new.addListener(() => setState(() {})); // تحديث الشروط مع الكتابة
  }

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String get _p => _new.text;
  // إنجليزي (زي التصميم): 8 أحرف، حرف كبير، حرف صغير، رقم
  bool get _len => PasswordRules(_p).length;
  bool get _upper => PasswordRules(_p).upper;
  bool get _lower => PasswordRules(_p).lower;
  bool get _digit => PasswordRules(_p).digit;

  bool _busy = false;

  Future<void> _update() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (_current.text.isEmpty) {
      return _snack(context, 'يرجى إدخال كلمة المرور الحالية');
    }
    if (!(_len && _upper && _lower && _digit)) {
      return _snack(context, 'كلمة المرور الجديدة لا تستوفي الشروط');
    }
    if (_new.text != _confirm.text) {
      return _snack(context, 'كلمتا المرور غير متطابقتين');
    }
    if (_new.text == _current.text) {
      return _snack(context, 'يجب أن تختلف كلمة المرور الجديدة عن الحالية');
    }
    setState(() => _busy = true);
    try {
      // تأكيد كلمة السر الحالية، وبعدين الجديدة (قبل كانت بس رسالة)
      await AuthService.current.reauthenticate(password: _current.text);
      await AuthService.current.updatePassword(_new.text);
      if (!mounted) return;
      _snack(context, 'تم تحديث كلمة المرور');
      Navigator.pop(context);
    } on AuthFailure catch (e) {
      if (mounted) {
        _snack(
          context,
          e.message == 'البريد الإلكتروني أو كلمة المرور غير صحيحة.'
              ? 'كلمة المرور الحالية غير صحيحة'
              : e.message,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String label, PasswordController c, int i) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26000000),
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: PasswordTextField(
          controller: c,
          obscure: _obscure[i],
          decoration: InputDecoration(
            border: AppInputBorders.idle(),
            enabledBorder: AppInputBorders.idle(),
            focusedBorder: AppInputBorders.focused(),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _obscure[i]
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _grey,
              ),
              onPressed: () => setState(() => _obscure[i] = !_obscure[i]),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _rule(String text, bool ok) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        Icon(
          ok ? Icons.check_circle : Icons.radio_button_unchecked,
          size: AppSpacing.icon,
          color: ok ? _teal : AppColors.neutral,
        ),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 15)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'تغيير كلمة المرور',
      subtitle: 'أنشئ كلمة مرور قوية لحماية حساب وليّ الأمر.',
      bottom: _primaryButton('تحديث كلمة المرور', _update),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          8,
          AppSpacing.screen,
          16,
        ),
        children: [
          _field('كلمة المرور الحالية', _current, 0),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed:
                  widget.onForgotPassword ??
                  () => _snack(
                    context,
                    'استخدم «نسيت كلمة المرور؟» في شاشة تسجيل الدخول',
                  ),
              child: const Text(
                'نسيت كلمة المرور؟',
                style: TextStyle(fontSize: 15),
              ),
            ),
          ),
          _field('كلمة المرور الجديدة', _new, 1),
          const SizedBox(height: 22),
          _field('تأكيد كلمة المرور الجديدة', _confirm, 2),
          const SizedBox(height: 36),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'شروط كلمة المرور',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                _rule('8 أحرف على الأقل', _len),
                _rule('حرف كبير واحد', _upper),
                _rule('حرف صغير واحد', _lower),
                _rule('رقم واحد', _digit),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'بعد تغيير كلمة المرور، قد يتم تسجيل خروجك من أجهزتك الأخرى.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15),
          ),
        ],
      ),
    );
  }
}
