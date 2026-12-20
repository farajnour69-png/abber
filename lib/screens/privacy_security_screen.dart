import 'package:flutter/material.dart';
import '../models/notifications.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import '../widgets/child_avatar.dart';
import 'change_password_screen.dart';
import 'child_notes_log_screen.dart';
import 'child_switcher_sheet.dart';
import 'delete_account_screen.dart';
import 'link_therapist_screens.dart';

/// الخصوصية والأمان: كيف بنحمي بيانات الطفل، أذونات الأخصائي، تنزيل البيانات، حذف الحساب
class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key, this.onForgotPassword, this.onAccountDeleted});
  final VoidCallback? onForgotPassword;

  /// بعد حذف الحساب (بيرجع لشاشة الدخول)
  final VoidCallback? onAccountDeleted;

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  AuthService get _auth => AuthService.current;

  Future<void> _downloadData() async {
    final email = _auth.currentUser?.email ?? 'بريدك الإلكتروني';
    final ok = await confirmDialog(
      context,
      title: 'تنزيل بياناتك؟',
      message: 'سنجهّز نسخة من بيانات حسابك وأطفالك ونرسلها إلى $email خلال 48 ساعة.',
      confirm: 'طلب نسخة',
    );
    if (!ok || !mounted) return;
    // TODO: Cloud Function بتجهّز ملف البيانات وبتبعته بالإيميل
    notify(NoticeKind.welcome, 'تم طلب نسخة من البيانات', 'سنرسل بياناتك إلى $email خلال 48 ساعة.');
    showAppSnack(context, 'تم استلام الطلب. تحقق من بريدك خلال 48 ساعة.');
  }

  /// شاشة حذف الحساب (شو رح ينحذف، تأكيد، هوية)
  void _deleteAccount() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DeleteAccountScreen(onDeleted: widget.onAccountDeleted)),
      );

  Widget _point(IconData icon, String title, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(icon, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: uiInk)),
                  const SizedBox(height: 2),
                  Text(text, style: const TextStyle(fontSize: 13, height: 1.4, color: uiGrey)),
                ],
              ),
            ),
          ],
        ),
      );

  /// تشغيل ملاحظات الفيديو بدّه موافقة صريحة (تسجيل وجه الطفل). الإطفاء فوري
  /// وبيمسح فيديوهات الحجز.
  Future<void> _setVideoNotes(ChildProfile c, LinkRequest r, bool on) async {
    if (on) {
      final ok = await confirmDialog(
        context,
        title: 'السماح بملاحظات الفيديو؟',
        message: 'سيتمكّن ${c.firstName} من تسجيل فيديو قصير (حتى 30 ثانية) يظهر فيه وجهه وصوته، '
            'ويرسله إلى ${r.therapist.name} (3 ملاحظات كل 24 ساعة)، ويمكن لـ${r.therapist.name} إرسال فيديو أيضًا.\n\n'
            '• يراه أنت والأخصائي فقط.\n'
            '• يُحذف بعد 24 ساعة.\n'
            '• يمكنك إيقافه في أي وقت، وتُحذف الفيديوهات فورًا.',
        confirm: 'أوافق',
      );
      if (!ok || !mounted) return;
    }
    updateLinkPermissions(c, allowVideoNotes: on);
  }

  Widget _switchRow(String title, String sub, bool value, ValueChanged<bool> onChanged) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text(sub, style: const TextStyle(fontSize: 12, color: uiGrey)),
              ],
            ),
          ),
          Switch(value: value, activeThumbColor: Colors.white, activeTrackColor: uiTeal, onChanged: onChanged),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final hasPassword = AuthService.currentHasPassword;
    return ValueListenableBuilder(
      valueListenable: linkRequests,
      builder: (context, requests, _) {
        final linked = [
          for (final c in demoChildren)
            if (requests[c.name] case final r?) (c, r),
        ];
        return AppPage(
          title: 'الخصوصية والأمان',
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionLabel('كيف نحمي طفلك'),
                  const SizedBox(height: 4),
                  _point(Icons.face_retouching_natural, 'بيانات الوجه تبقى على هذا الجهاز',
                      'بيانات الوجه لا تغادر الهاتف ولا تُرفع أبداً.'),
                  _point(Icons.videocam_outlined, 'الكاميرا فقط عندما تسمح بذلك',
                      'جلسات الفيديو تتم فقط عندما تحجزها أو توافق عليها ولا تُسجَّل. ملاحظات الفيديو لا تعمل إلا إذا فعّلتها، وتُحذف بعد 24 ساعة.'),
                  _point(Icons.favorite_border, 'المشاعر تُشارك بعناية',
                      'متابعة المشاعر مرئية لك، وللأخصائي المرتبط إذا سمحت بذلك.'),
                  _point(Icons.credit_card, 'الدفع عبر المحفظة أو البنك',
                      'تدفع من تطبيق جوال باي أو البنك، ولا يطلب عبّر بيانات بطاقتك أو يخزّنها.'),
                ],
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionLabel('صلاحيات الأخصائي'),
                  const SizedBox(height: 8),
                  if (linked.isEmpty)
                    const Text('لا يوجد أخصائي مرتبط بعد. عند الربط، يمكنك اختيار ما يستطيع رؤيته من هنا.',
                        style: TextStyle(fontSize: 13, height: 1.4, color: uiGrey)),
                  for (final (c, r) in linked) ...[
                    Row(
                      children: [
                        ChildAvatar(radius: 16, name: c.name, photo: c.photo),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('${c.firstName} • ${r.therapist.name}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _switchRow('مشاركة التقدّم والمشاعر', 'التقارير والحروف ومتابعة المشاعر', r.shareReports,
                        (v) => updateLinkPermissions(c, shareReports: v)),
                    _switchRow('السماح بالمراسلة', 'ملاحظات قصيرة بين طفلك والأخصائي', r.allowMessaging,
                        (v) => updateLinkPermissions(c, allowMessaging: v)),
                    _switchRow(
                      'ملاحظات الفيديو',
                      'يسجّل ${c.firstName} فيديو قصيرًا (30 ثانية) للأخصائي، ويختفي بعد 24 ساعة',
                      r.allowVideoNotes,
                      (v) => _setVideoNotes(c, r, v),
                    ),
                    if (r.allowVideoNotes)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => ChildNotesLogScreen(child: c))),
                          icon: const Icon(Icons.play_circle_outline, size: 18),
                          label: Text('عرض ملاحظات ${c.firstName}'),
                        ),
                      ),
                    const Divider(height: 20, color: uiLine),
                  ],
                ],
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionLabel('أذونات الجهاز'),
                  const SizedBox(height: 4),
                  _point(Icons.photo_camera_outlined, 'الكاميرا والميكروفون',
                      'تُستخدم لدخول الطفل بالوجه والتدرّب على الإشارات وجلسات الفيديو المعتمدة وملاحظات الفيديو إذا فعّلتها. يمكنك تغييرها من إعدادات هاتفك.'),
                  _point(Icons.photo_outlined, 'الصور',
                      'تُستخدم فقط عند اختيار صورة للملف.'),
                ],
              ),
            ),
            AppCard(
              child: Column(
                children: [
                  if (hasPassword) ...[
                    SecondaryButton('تغيير كلمة المرور',
                        icon: Icons.lock_outline,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ChangePasswordScreen(onForgotPassword: widget.onForgotPassword)))),
                    const SizedBox(height: 10),
                  ],
                  SecondaryButton('تنزيل بياناتي', icon: Icons.download_outlined, onTap: _downloadData),
                  const SizedBox(height: 10),
                  SecondaryButton('حذف الحساب',
                      icon: Icons.delete_outline, color: AppColors.errorDark, onTap: _deleteAccount),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
