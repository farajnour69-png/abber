import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/auth_widgets.dart';

/// شاشة تأكيد الإيميل برابط (بعد Signup)
///
/// المستخدم بيكبس الرابط اللي وصله عالإيميل وبيرجع يكبس الزر هون.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.auth,
    required this.email,
    this.onVerified,
  });

  final AuthService auth;
  final String email;

  /// بتنادى لما يتأكد الإيميل
  final VoidCallback? onVerified;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  Timer? _timer;
  int _seconds = 60;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    // الشاشة هي اللي بتبعت الرابط أول ما تفتح: بعد Signup، وكمان لما حساب
    // مش مؤكَّد يعمل SignIn (قبل كان ما ينبعت شي بهالحالة)
    WidgetsBinding.instance.addPostFrameCallback((_) => _send(first: true));
  }

  Future<void> _send({bool first = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.auth.sendEmailVerification();
      if (!mounted) return;
      _startTimer();
      if (!first) _showMessage('تم إرسال رابط التأكيد مرة أخرى');
    } on AuthFailure catch (e) {
      if (!mounted) return;
      // فشل الإرسال: بنبيّن السبب وبنخلّي Resend متاح فوراً
      _timer?.cancel();
      setState(() => _seconds = 0);
      _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_seconds == 0) {
        t.cancel();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _resend() => _send();

  Future<void> _checkVerified() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final verified = await widget.auth.reloadEmailVerified();
      if (!mounted) return;
      if (verified) {
        widget.onVerified?.call();
      } else {
        _showMessage('لم يتم تأكيد البريد بعد. اضغط على الرابط الذي أرسلناه.');
      }
    } on AuthFailure catch (e) {
      if (mounted) _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _timeText =>
      '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                  child: Column(
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.arrow_back_ios_new, size: AppSpacing.icon),
                          onPressed: () => Navigator.maybePop(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const AbberLogo(size: 100),
                      const SizedBox(height: 12),
                      const Text(
                        'تأكيد البريد الإلكتروني',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'أرسلنا رابط التأكيد إلى',
                        style: TextStyle(fontSize: 14, color: AppColors.neutralDark),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.email,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 15, color: AppColors.textDark),
                      ),
                      const SizedBox(height: 28),

                      // أيقونة الإيميل (مكان مربعات الكود)
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.neutralLightActive),
                        ),
                        child: const Icon(Icons.mark_email_unread_outlined,
                            size: 40, color: AppColors.primary),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'افتح الرسالة واضغط على الرابط لتفعيل حسابك، ثم عُد إلى هنا.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 14, height: 1.4, color: AppColors.textDark),
                      ),
                      const SizedBox(height: 28),

                      // العدّاد
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.access_time,
                              size: 16, color: AppColors.neutralDark),
                          const SizedBox(width: 6),
                          if (_seconds > 0) ...[
                            const Text('إعادة الإرسال بعد ',
                                style: TextStyle(
                                    fontSize: 14, color: AppColors.neutralDark)),
                            Text(_timeText,
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w700)),
                          ] else
                            GestureDetector(
                              onTap: _resend,
                              child: const Text('إعادة إرسال الرابط',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () => Navigator.maybePop(context),
                        child: const Text(
                          'تغيير البريد الإلكتروني',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),

                      const Spacer(),
                      const SizedBox(height: 24),

                      // الزر الرئيسي تحت الشاشة: Large 56
                      AbberButton('لقد أكّدت بريدي',
                          onTap: _checkVerified, busy: _busy),
                      const SizedBox(height: 16),

                      // ملاحظة البنفسجي
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.secondaryLightActive),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryLightActive,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(Icons.mail_outline,
                                  size: 16, color: AppColors.purple),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'لم تجد الرسالة؟ ',
                                      style:
                                          TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                    TextSpan(
                                        text:
                                            'تحقق من مجلد الرسائل غير المرغوب فيها أو اطلب رابطاً جديداً.'),
                                  ],
                                ),
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.textDark),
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
          ),
        ),
      ),
    );
  }
}
