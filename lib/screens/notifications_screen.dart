import 'package:flutter/material.dart';
import '../models/care_plan_data.dart' show arabicMonths, sessionsLeft, subscriptionOf, subscriptions;
import '../models/child_progress.dart';
import '../models/notifications.dart';
import '../models/therapist.dart' show therapistByName;
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import 'care_plan_screens.dart';
import 'child_switcher_sheet.dart';
import 'link_therapist_screens.dart';
import 'main_shell.dart';
import 'sessions_screen.dart';

/// "منذ 5 دقائق" / "منذ ساعتين" / "أمس" / "6 تشرين الأول"
String timeAgo(DateTime t) {
  final d = childModeClock().difference(t);
  if (d.inMinutes < 1) return 'الآن';
  if (d.inHours < 1) {
    final m = d.inMinutes;
    return switch (m) { 1 => 'منذ دقيقة', 2 => 'منذ دقيقتين', <= 10 => 'منذ $m دقائق', _ => 'منذ $m دقيقة' };
  }
  if (d.inDays < 1) {
    final h = d.inHours;
    return switch (h) { 1 => 'منذ ساعة', 2 => 'منذ ساعتين', <= 10 => 'منذ $h ساعات', _ => 'منذ $h ساعة' };
  }
  if (d.inDays == 1) return 'أمس';
  return '${t.day} ${arabicMonths[t.month - 1]}';
}

/// مجموعة الإشعار: اليوم / هذا الأسبوع / أقدم
String _group(DateTime t) {
  final now = childModeClock();
  final today = DateTime(now.year, now.month, now.day);
  if (!t.isBefore(today)) return 'اليوم';
  if (today.difference(DateTime(t.year, t.month, t.day)).inDays < 7) return 'هذا الأسبوع';
  return 'أقدم';
}

(IconData, Color, Color) _style(NoticeKind k) => switch (k) {
      NoticeKind.welcome => (Icons.waving_hand_outlined, AppColors.primaryLight, uiTealDark),
      NoticeKind.link => (Icons.chat_bubble_outline, AppColors.primaryLight, uiTealDark),
      NoticeKind.plan => (Icons.account_balance_wallet_outlined, AppColors.successLight, AppColors.successDark),
      NoticeKind.session => (Icons.event_available_outlined, AppColors.primaryLight, uiTealDark),
      NoticeKind.camera => (Icons.videocam_outlined, AppColors.secondaryLight, uiPurple),
      NoticeKind.feelings => (Icons.favorite_border, AppColors.warningLightHover, AppColors.warningDark),
      NoticeKind.report => (Icons.description_outlined, AppColors.primaryLight, uiTealDark),
    };
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  /// بيفتح المكان المناسب لكل إشعار
  void _open(BuildContext context, AppNotice n) {
    markRead(n);
    ChildProfile? child;
    for (final c in demoChildren) {
      if (c.name == n.childName) child = c;
    }
    if (child != null) selectChild(child);
    switch (n.kind) {
      case NoticeKind.plan:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const MyPlanScreen()));
      case NoticeKind.link when child != null:
        Navigator.push(context, MaterialPageRoute(builder: (_) => LinkRequestScreen(child: child!)));
      case NoticeKind.feelings || NoticeKind.report:
        Navigator.popUntil(context, (r) => r.isFirst);
        mainShellTab.value = 3; // Reports
      case NoticeKind.welcome || NoticeKind.session || NoticeKind.camera || NoticeKind.link:
        goToHomeTab(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: notices,
      builder: (context, list, _) {
        // آخر تنبيه حالة طفل مش مقروء ← كرت لحاله فوق (بعد «لاحقًا» بيرجع للقائمة)
        AppNotice? alert;
        for (final n in list) {
          if (n.kind == NoticeKind.feelings && !n.read && (alert == null || n.time.isAfter(alert.time))) alert = n;
        }
        final groups = <String, List<AppNotice>>{};
        for (final n in list) {
          if (identical(n, alert)) continue;
          groups.putIfAbsent(_group(n.time), () => []).add(n);
        }
        return AppPage(
          title: 'الإشعارات',
          gap: 10,
          children: [
            if (alert != null) ...[_alertCard(context, alert), const SizedBox(height: 6)],
            for (final (i, MapEntry(key: label, value: items)) in groups.entries.indexed) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
                  ),
                  if (i == 0 && unreadNotices > 0)
                    TextButton(
                      onPressed: markAllRead,
                      child: const Text('تحديد الكل كمقروء',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(
                  children: [
                    for (var j = 0; j < items.length; j++) ...[
                      _tile(context, items[j]),
                      if (j != items.length - 1) const Divider(height: 1, color: uiLine),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
          ],
        );
      },
    );
  }

  /// «احجز جلسة»: عنده أخصائي وجلسات بخطته ← اختيار الموعد، وإلا ← جلساته (أخصائي/خطة)
  void _book(BuildContext context, AppNotice n) {
    markRead(n);
    ChildProfile? child;
    for (final c in demoChildren) {
      if (c.name == n.childName) child = c;
    }
    final c = child;
    if (c == null) return;
    selectChild(c);
    final t = therapistByName(c.therapist) ?? subscriptions.value[c.name]?.therapist;
    final canBook = t != null && subscriptionOf(c) != null && sessionsLeft(c) > 0;
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => canBook ? SelectDateTimeScreen(child: c, therapist: t) : const SessionsScreen()));
  }

  /// Figma 11.6 · Card · تنبيه حالة الطفل (آخر تنبيه مش مقروء)
  Widget _alertCard(BuildContext context, AppNotice n) {
    Widget button(String text, {required bool primary, required VoidCallback onTap, Key? key}) => Expanded(
          // Small 40 بنص العرض
          child: AbberButton(text,
              buttonKey: key,
              kind: primary ? AbberButtonKind.primary : AbberButtonKind.secondary,
              size: AbberButtonSize.small,
              onTap: onTap),
        );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        border: Border.all(color: AppColors.warning),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 1, offset: Offset(0, 1))],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
                child: const Icon(Icons.warning_amber_rounded, size: 20, color: AppColors.textDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.title,
                        style: const TextStyle(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w600, color: uiInk)),
                    const SizedBox(height: 4),
                    Text(n.body,
                        style: const TextStyle(fontSize: 13, height: 18 / 13, color: AppColors.neutralDarkActive)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(timeAgo(n.time), style: const TextStyle(fontSize: 11, height: 17 / 11, color: uiGrey)),
                  const SizedBox(height: 4),
                  const CircleAvatar(radius: 4, backgroundColor: AppColors.warning),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              button('احجز جلسة',
                  primary: true, key: const ValueKey('notice-book-session'), onTap: () => _book(context, n)),
              const SizedBox(width: 10),
              button('لاحقًا', primary: false, key: const ValueKey('notice-later'), onTap: () => markRead(n)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, AppNotice n) {
    final (icon, bg, fg) = _style(n.kind);
    return InkWell(
      onTap: () => _open(context, n),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(radius: 20, backgroundColor: bg, child: Icon(icon, size: 20, color: fg)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.title,
                      style: TextStyle(
                          fontSize: 15, fontWeight: n.read ? FontWeight.w600 : FontWeight.w700, color: uiInk)),
                  const SizedBox(height: 2),
                  Text(n.body, style: const TextStyle(fontSize: 13, height: 1.4, color: uiGrey)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(timeAgo(n.time), style: const TextStyle(fontSize: 11, color: uiGrey)),
                if (!n.read) ...[
                  const SizedBox(height: 6),
                  const CircleAvatar(radius: 4, backgroundColor: uiTeal),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}