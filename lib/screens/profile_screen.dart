import '../models/guardian_profile.dart';
import '../models/care_plan_data.dart';
import 'care_plan_screens.dart';
import 'child_mode_setup_screens.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/abber_button.dart';
import '../widgets/screen_header.dart';
import '../widgets/guardian_avatar.dart';
import 'child_switcher_sheet.dart';
import 'my_children_screen.dart';
import 'payment_history_screen.dart';
import 'settings_screens.dart';

const _teal = AppColors.primary;
const _purple = AppColors.secondary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _cardBg = AppColors.primaryLight;

/// تاب Profile: حساب ولي الأمر
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    this.name = '',
    this.email = '',
    this.onSignOut,
    this.onOpenMessages,
    this.onForgotPassword,
  });

  final String name;
  final String email;
  final VoidCallback? onSignOut;

  /// بتفتح الرسائل (من رابط Message Therapist بشاشة الدعم)
  final VoidCallback? onOpenMessages;

  /// بتفتح شاشة Forgot Password (من Settings ← Change Password)
  final VoidCallback? onForgotPassword;


  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    // ارتفاع البوتم ناف (MainShell بيمدّ المحتوى وراه)
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Column(
      children: [
        // العنوان بالنص وعلى بعد 66 من أعلى الشاشة (ثابت فوق، والمحتوى بيتسكرول تحته)
        const ScreenHeader(
          title: 'حسابي',
          showBack: false,
          titleStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textDark),
        ),
        Expanded(
      child: ListView(
        padding: EdgeInsets.fromLTRB(AppSpacing.screen, 10, AppSpacing.screen, 24 + bottomInset),
        children: [

          // بطاقة الحساب
          // الاسم بيتحدّث بعد Edit Profile
          ValueListenableBuilder(
            valueListenable: guardianName,
            builder: (context, _, _) {
              final shown = displayGuardianName(name);
              return InkWell(
            onTap: () => _open(
              context,
              EditProfileScreen(
                name: shown,
                email: email,
                phone: guardianPhone.value,
                relationship: guardianRelationship.value,
              ),
            ),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _cardBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  GuardianAvatar(
                    name: shown,
                    radius: 32,
                    backgroundColor: AppColors.primaryLightHover,
                    letterStyle: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: _teal),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(shown,
                            style: const TextStyle(
                                fontSize: 20, color: _ink)),
                        const Text('حساب ولي الأمر',
                            style: TextStyle(fontSize: 13, color: _purple)),
                        Text(email,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          );
            },
          ),

          const _SectionLabel('العائلة'),
          _Group(children: [
            _Item(
              icon: Icons.family_restroom,
              title: 'أطفالي',
              subtitle: 'إدارة ملفات الأطفال والتبديل بينها',
              trailing: _badge(
                  demoChildren.isEmpty ? 'إضافة طفل' : '${demoChildren.length} نشط',
                  AppColors.secondaryLight, _purple),
              onTap: () => _open(context, const MyChildrenScreen()),
            ),
            _Item(
              icon: Icons.face_outlined,
              title: 'إعدادات وضع الطفل',
              subtitle: 'الرمز السري والوصول',
              onTap: () => _open(context, const ChildModeSettingsScreen()),
            ),
          ]),

          const _SectionLabel('المدفوعات'),
          _Group(children: [
            _Item(
              icon: Icons.account_balance_wallet_outlined,
              title: 'خطتي',
              // عدد الخطط الفعّالة الحقيقي (حساب جديد ما عنده)
              trailing: subscriptions.value.values.where((s) => s.isActive).isEmpty
                  ? null
                  : _badge('${subscriptions.value.values.where((s) => s.isActive).length} فعّال',
                      AppColors.warningLightHover, AppColors.warningDark),
              onTap: () => _open(context, const MyPlanScreen()),
            ),
            _Item(
              icon: Icons.receipt_long_outlined,
              title: 'سجل المدفوعات',
              onTap: () => _open(context, const PaymentHistoryScreen()),
            ),
          ]),

          const _SectionLabel('الحساب والدعم'),
          _Group(children: [
            _Item(
              icon: Icons.settings_outlined,
              title: 'الإعدادات',
              onTap: () => _open(
                context,
                SettingsScreen(onForgotPassword: onForgotPassword, onSignOut: onSignOut),
              ),
            ),
            _Item(
              icon: Icons.help_outline,
              title: 'المساعدة والدعم',
              onTap: () => _open(
                context,
                ContactSupportScreen(
                  onMessageTherapist: onOpenMessages == null
                      ? null
                      : () {
                          // بنسكّر شاشة الدعم وبنفتح الرسائل
                          Navigator.pop(context);
                          onOpenMessages!();
                        },
                ),
              ),
            ),
          ]),
          const SizedBox(height: 22),

          // تسجيل الخروج
          SizedBox(
            height: 50,
            child: TextButton.icon(
              onPressed: () async {
                if (await showLogoutDialog(context)) onSignOut?.call();
              },
              icon: const Icon(Icons.logout, color: AppColors.error),
              label: const Text('تسجيل الخروج',
                  style: TextStyle(
                      color: AppColors.error,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              style: TextButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    ),
      ],
    );
  }

  static Widget _badge(String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
      );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 26, 0, 10),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13, letterSpacing: 0.8, color: _ink)),
      );
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i != children.length - 1)
                const Divider(
                    height: 1, indent: 16, endIndent: 16,
                    color: AppColors.primaryLightActive),
            ],
          ],
        ),
      );
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: _teal),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(fontSize: 16, color: _ink)),
                    if (subtitle != null)
                      Text(subtitle!,
                          style:
                              const TextStyle(fontSize: 12, color: _grey)),
                  ],
                ),
              ),
              // مسافة بين النص والشارة عشان ما يلزقوا ببعض
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
                const SizedBox(width: 4),
              ],
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      );
}

/// نافذة تأكيد تسجيل الخروج ([therapist] = حساب الأخصائي)
Future<bool> showLogoutDialog(BuildContext context, {bool therapist = false}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black26,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.background,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // الأيقونة
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.primaryLightHover,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout, color: AppColors.primary),
            ),
            const SizedBox(height: 14),
            const Text(
              'تسجيل الخروج؟',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Text(
              'هل أنت متأكد أنك تريد تسجيل الخروج من حساب ${therapist ? 'الأخصائي' : 'ولي الأمر'}؟',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, height: 1.4),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                // تسجيل الخروج
                Expanded(
                  child: AbberButton('تسجيل الخروج',
                      buttonKey: const ValueKey('logout-confirm'),
                      size: AbberButtonSize.medium,
                      onTap: () => Navigator.pop(ctx, true)),
                ),
                const SizedBox(width: 12),
                // إلغاء
                Expanded(
                  child: AbberButton.secondary('إلغاء',
                      size: AbberButtonSize.medium,
                      onTap: () => Navigator.pop(ctx, false)),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}
