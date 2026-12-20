import '../widgets/password_controller.dart';
import '../services/face_id.dart';
import '../services/pin_store.dart' show clearGuardianPin;
import '../services/child_mode_store.dart' show clearChildModeStore;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/care_plan_data.dart';
import '../models/notifications.dart';
import '../models/therapist.dart';
import '../models/therapist_workspace.dart' show therapistChildren, resetTherapistWorkspace;
import '../services/account_data.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import 'child_switcher_sheet.dart';

// ===================================================================
// حذف الحساب (ولي الأمر أو الأخصائي): شو رح ينحذف، الخطط الفعّالة،
// تنزيل البيانات أولاً، سبب اختياري، "أفهم إنه نهائي"، تأكيد الهوية ← حذف.
// TODO: Cloud Function بتحذف كل بيانات الحساب من Firestore وStorage
// ===================================================================

/// بعد الحذف: بنمسح كل اللي على الجهاز (البيانات + الإعدادات المحفوظة)
Future<void> wipeLocalAccountData() async {
  clearGuardianPin(); // الرمز السري لوضع الطفل (التخزين الآمن)
  await clearChildModeStore(); // قائمة الأطفال اللي جهّزنالهم وضع الطفل
  resetAccountData();
  resetTherapistWorkspace();
  try {
    await faceId.forgetAll(); // بصمات وجوه الأطفال على الجهاز
  } catch (_) {}
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  } catch (_) {
    // التخزين مش متاح (مثلاً الاختبارات): البيانات بالذاكرة انمسحت وهاد المهم
  }
}

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key, this.therapist, this.onDeleted});

  /// null = حساب ولي أمر
  final Therapist? therapist;

  /// بعد الحذف (بيرجع لشاشة الدخول)
  final VoidCallback? onDeleted;

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  static const _reasons = ['ما عدت أستخدم التطبيق', 'مشكلة تقنية', 'مخاوف بخصوص الخصوصية', 'سبب آخر'];
  String? _reason;
  bool _understood = false;
  bool _busy = false;

  AuthService get _auth => AuthService.current;
  bool get _isTherapist => widget.therapist != null;

  Future<void> _downloadFirst() async {
    final email = _auth.currentUser?.email ?? 'بريدك الإلكتروني';
    // TODO: Cloud Function بتجهّز ملف البيانات وبتبعته بالإيميل
    notify(NoticeKind.welcome, 'تم طلب نسخة من البيانات', 'سنرسل بياناتك إلى $email خلال 48 ساعة.');
    showAppSnack(context, 'سنرسل نسخة من بياناتك إلى $email خلال 48 ساعة.');
  }

  /// تأكيد الهوية (كلمة السر، أو جوجل لحسابات جوجل)
  Future<bool> _confirmIdentity() async {
    if (!(_auth.currentUser?.hasPassword ?? true)) {
      await _auth.reauthenticate();
      return true;
    }
    final password = await showDialog<String>(context: context, builder: (_) => const _PasswordDialog());
    if (password == null || password.isEmpty) return false;
    await _auth.reauthenticate(password: password);
    return true;
  }

  Future<void> _delete() async {
    setState(() => _busy = true);
    try {
      if (!await _confirmIdentity()) return;
      // TODO: _reason بيروح مع طلب الحذف (تحليلات مجهولة)
      await _auth.deleteAccount();
      await wipeLocalAccountData();
      if (!mounted) return;
      showAppSnack(context, 'تم حذف حسابك');
      final done = widget.onDeleted;
      done != null ? done() : Navigator.of(context).popUntil((r) => r.isFirst);
    } on AuthFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _item(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: AppColors.errorDark),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.45, color: uiInk))),
          ],
        ),
      );

  /// شو رح ينحذف
  List<Widget> _whatGoes() => _isTherapist
      ? [
          _item(Icons.badge_outlined, 'حسابك وملفك المهني وخطتك الشهرية.'),
          _item(Icons.visibility_off_outlined, 'لن يظهر ملفك لأولياء الأمور في البحث بعد الآن.'),
          _item(Icons.chat_bubble_outline, 'محادثاتك وملاحظاتك وتقاريرك عن الأطفال.'),
        ]
      : [
          _item(Icons.person_outline, 'حسابك وبياناتك الشخصية.'),
          _item(Icons.child_care_outlined,
              demoChildren.isEmpty
                  ? 'ملفات الأطفال وتقدّمهم وجوائزهم وسجل مشاعرهم.'
                  : 'ملفات أطفالك (${demoChildren.map((c) => c.firstName).join('، ')}) وتقدّمهم وجوائزهم وسجل مشاعرهم.'),
          _item(Icons.chat_bubble_outline, 'الرسائل والمحادثات مع الأخصائيين.'),
          _item(Icons.lock_outline, 'الرمز السري ووضع الطفل على هذا الجهاز.'),
        ];

  /// تنبيهات قبل الحذف: خطط فعّالة (ولي الأمر) أو أطفال مرتبطين وأرباح (الأخصائي)
  List<String> _beforeYouGo() {
    if (_isTherapist) {
      final t = widget.therapist!;
      final kids = therapistChildren.value.length;
      final earned = therapistPayoutTotal(t);
      return [
        if (kids > 0) 'لديك $kids ${kids == 1 ? 'طفل مرتبط' : 'أطفال مرتبطون'} بك. سنبلغ أولياء أمورهم لاختيار أخصائي آخر.',
        if (earned > 0) 'لديك أرباح مستحقة (\$${earned.toStringAsFixed(2)}). تواصل مع فريق عبّر لتحويلها قبل الحذف.',
      ];
    }
    return [
      for (final c in demoChildren)
        if (subscriptions.value[c.name] case final s? when s.isActive)
          'خطة ${c.firstName} مع ${s.therapist.name} فعّالة حتى ${longDate(s.ends)} وسيتم إلغاؤها مع الجلسات المحجوزة.',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final warnings = _beforeYouGo();
    return AppPage(
      title: 'حذف الحساب',
      // زر رئيسي Large أحمر، Disabled لحد ما يأكد إنه فاهم
      bottom: AbberButton(_busy ? 'جارٍ الحذف…' : 'حذف حسابي نهائيًا',
          buttonKey: const ValueKey('delete-account-confirm'),
          color: AppColors.error,
          onTap: _understood && !_busy ? _delete : null),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(16)),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.errorDark),
              SizedBox(width: 10),
              Expanded(
                child: Text('حذف الحساب نهائي ولا يمكن التراجع عنه. لن تتمكن من استرجاع أي من بياناتك بعده.',
                    style: TextStyle(fontSize: 14, height: 1.45, fontWeight: FontWeight.w600, color: AppColors.errorDark)),
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [const SectionLabel('سيتم حذف'), const SizedBox(height: 4), ..._whatGoes()],
          ),
        ),
        if (warnings.isNotEmpty)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('قبل أن تحذف'),
                const SizedBox(height: 4),
                for (final w in warnings) _item(Icons.info_outline, w),
              ],
            ),
          ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('تحتاج بياناتك؟'),
              const SizedBox(height: 6),
              const Text('اطلب نسخة من بياناتك قبل الحذف، وسنرسلها إلى بريدك.',
                  style: TextStyle(fontSize: 13, height: 1.4, color: uiGrey)),
              const SizedBox(height: 10),
              SecondaryButton('تنزيل بياناتي أولاً', icon: Icons.download_outlined, onTap: _downloadFirst),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('لماذا تغادر؟ (اختياري)'),
              const SizedBox(height: 8),
              // اختيار واحد ← Option (صف راديو 56)؛ الضغط عالمختار بيلغيه لأنه اختياري
              for (final r in _reasons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AbberOption(r,
                      selected: _reason == r,
                      onTap: () => setState(() => _reason = _reason == r ? null : r)),
                ),
            ],
          ),
        ),
        Semantics(
          checked: _understood,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _understood = !_understood),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Checkbox(
                    value: _understood,
                    activeColor: AppColors.error,
                    onChanged: (v) => setState(() => _understood = v ?? false),
                  ),
                  const Expanded(
                    child: Text('أفهم أن حذف حسابي نهائي وأن كل بياناتي ستُحذف.',
                        style: TextStyle(fontSize: 14, height: 1.4, color: uiInk)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// نافذة كلمة السر لتأكيد الهوية
class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _controller = PasswordController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('تأكيد هويتك'),
        content: PasswordTextField(
          controller: _controller,
          obscure: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'كلمة مرور الحساب'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(context, _controller.text), child: const Text('تأكيد')),
        ],
      );
}
