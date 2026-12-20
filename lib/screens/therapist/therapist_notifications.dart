import 'package:flutter/material.dart';

import '../../models/care_plan_data.dart' show arabicMonths, arabicWeekdays, subscriptions;
import '../../models/helper_chat.dart' show clockOnly;
import '../../models/therapist.dart';
import '../../models/therapist_reports.dart' show sentWeeklyReportsOf;
import '../../models/therapist_workspace.dart';
import '../../theme/app_colors.dart';
import '../link_therapist_screens.dart';
import '../notifications_screen.dart' show timeAgo;
import '../payment_receipt_screens.dart' show TherapistConfirmPaymentScreen;
import 'therapist_details.dart';
import 'therapist_earnings.dart';
import 'therapist_report_screens.dart';
import 'therapist_widgets.dart';

// ===================================================================
// Therapist 23 · الإشعارات
// بتنبني من بيانات التطبيق نفسها (طلبات، تنبيهات، جلسات، أرباح، تقارير)
// TODO: إشعارات Push (FCM) لنفس الأحداث
// ===================================================================

class TherapistNotice {
  const TherapistNotice({
    required this.key,
    required this.icon,
    required this.fg,
    required this.bg,
    required this.title,
    required this.body,
    required this.time,
    required this.today,
    required this.open,
    this.important = false,
  });

  /// مفتاح ثابت (عشان نعرف إذا انقرأ)
  final String key;
  final IconData icon;
  final Color fg, bg;
  final String title, body, time;
  final bool today;

  /// طلبات وتنبيهات: بتظهر عليها نقطة لحد ما تنفتح
  final bool important;
  final Widget Function() open;
}

bool isNoticeUnread(TherapistNotice n) => n.important && !therapistNoticesRead.value.contains(n.key);

String _shortDate(DateTime d) => '${d.day} ${arabicMonths[d.month - 1]}';

List<TherapistNotice> therapistNotices(Therapist t) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final weekStart = today.subtract(Duration(days: today.weekday % 7));
  final out = <TherapistNotice>[];

  // طلبات حجز جديدة
  for (final r in requestsFor(t, LinkStatus.pending)) {
    final s = r.firstSession;
    out.add(TherapistNotice(
      key: 'req|${r.child.name}|${r.sentAt.toIso8601String()}',
      icon: Icons.edit_calendar_outlined,
      fg: tTealDark,
      bg: AppColors.primaryLight,
      title: 'طلب حجز جديد',
      body: 'سارة حسن طلبت أول جلسة لـ${r.child.firstName}'
          '${s == null ? '' : ' · ${arabicWeekdays[s.weekday - 1]} ${clockOnly(s)}'}',
      time: timeAgo(r.sentAt),
      today: true,
      important: true,
      open: () => TherapistRequestReviewScreen(request: r, therapist: t),
    ));
  }

  // دفعات أرسلها الأهالي بانتظار تأكيد الاستلام (Therapist 11.1)
  for (final r in requestsFor(t, LinkStatus.paymentReview)) {
    if (r.missingAt != null) continue;
    final at = r.paidAt ?? now;
    out.add(TherapistNotice(
      key: 'pay|${r.child.name}|${at.toIso8601String()}',
      icon: Icons.receipt_long_outlined,
      fg: AppColors.successDark,
      bg: AppColors.successLight,
      title: 'دفعة بانتظار تأكيدك',
      body: 'سارة حسن أرسلت \$${r.amountUsd} · ${r.invoiceItem}',
      time: timeAgo(at),
      today: true,
      important: true,
      open: () => TherapistConfirmPaymentScreen(childName: r.child.name),
    ));
  }

  // دفعات تجديد الخطة الشهرية بانتظار تأكيد الاستلام
  for (final MapEntry(key: child, value: p) in renewalPayments.value.entries) {
    final th = linkRequests.value[child]?.therapist ?? subscriptions.value[child]?.therapist;
    if (p.missingAt != null || th == null || th.name != t.name) continue;
    out.add(TherapistNotice(
      key: 'renew|$child|${p.at.toIso8601String()}',
      icon: Icons.autorenew_rounded,
      fg: AppColors.successDark,
      bg: AppColors.successLight,
      title: 'دفعة تجديد بانتظار تأكيدك',
      body: 'أُرسلت \$${t.carePlan.priceUsd} · تجديد خطة ${child.split(' ').first}',
      time: timeAgo(p.at),
      today: true,
      important: true,
      open: () => TherapistConfirmPaymentScreen(childName: child, renewal: true),
    ));
  }

  // حالات تحتاج متابعة
  for (final f in attentionFlags.value.where((f) => !f.reviewed)) {
    out.add(TherapistNotice(
      key: 'flag|${f.child}|${f.title}',
      icon: Icons.warning_amber_rounded,
      fg: AppColors.warningDark,
      bg: AppColors.warningLight,
      title: 'حالة تحتاج متابعة',
      body: '${f.child}: ${f.title}',
      time: 'اليوم',
      today: true,
      important: true,
      open: () => const TherapistNeedsAttentionScreen(),
    ));
  }

  // الجلسة الجاية اليوم
  for (final s in todaySessions) {
    final start = atClock(today, s.time);
    if (start.isBefore(now)) continue;
    final mins = start.difference(now).inMinutes;
    TherapistChild? c;
    for (final x in therapistChildren.value) {
      if (x.name == s.child) c = x;
    }
    if (c == null) continue;
    final child = c;
    final end = start.add(Duration(minutes: t.carePlan.sessionMinutes));
    out.add(TherapistNotice(
      key: 'session|${s.child}|${s.time}',
      icon: Icons.videocam_outlined,
      fg: tPurple,
      bg: AppColors.secondaryLight,
      title: mins < 60 ? 'جلسة بعد $mins دقيقة' : 'جلسة اليوم ${clockOnly(start)}',
      body: '${s.child} · ${clockOnly(start)} – ${clockOnly(end)}',
      time: 'اليوم',
      today: true,
      open: () => TherapistAppointmentScreen(
          child: child, start: start, kind: s.kind, confirmed: s.confirmed, therapist: t),
    ));
    break;
  }

  // التقارير الأسبوعية اللي لسا ما انبعتت (من الخميس)
  if (now.weekday == DateTime.thursday || now.weekday == DateTime.friday || now.weekday == DateTime.saturday) {
    for (final c in therapistChildren.value) {
      final sent = sentWeeklyReportsOf(c.name).isNotEmpty;
      if (sent) continue;
      out.add(TherapistNotice(
        key: 'weekly|${c.name}|${weekStart.toIso8601String()}',
        icon: Icons.description_outlined,
        fg: tTealDark,
        bg: AppColors.primaryLight,
        title: 'موعد التقرير الأسبوعي',
        body: 'لم تُرسل تقرير ${c.name} بعد',
        time: _shortDate(today),
        today: false,
        open: () => TherapistWeeklyReportScreen(child: c, therapist: t),
      ));
    }
  }
  return out;
}

class TherapistNotificationsScreen extends StatelessWidget {
  const TherapistNotificationsScreen({super.key, required this.therapist});
  final Therapist therapist;

  @override
  Widget build(BuildContext context) => TPage(
        title: 'الإشعارات',
        body: ListenableBuilder(
          listenable: Listenable.merge([linkRequests, renewalPayments, attentionFlags, therapistLedger, therapistNoticesRead]),
          builder: (context, _) {
            final all = therapistNotices(therapist);
            final today = all.where((n) => n.today).toList();
            final week = all.where((n) => !n.today).toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                if (today.isNotEmpty) ..._group(context, 'اليوم', today),
                if (week.isNotEmpty) ..._group(context, 'هذا الأسبوع', week),
              ],
            );
          },
        ),
      );

  List<Widget> _group(BuildContext context, String title, List<TherapistNotice> items) => [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 10),
          child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tInk)),
        ),
        TCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              for (final (i, n) in items.indexed) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.neutralLight),
                InkWell(
                  onTap: () {
                    markNoticeRead(n.key);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => n.open()));
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(radius: 20, backgroundColor: n.bg, child: Icon(n.icon, size: 20, color: n.fg)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n.title,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: tInk)),
                              const SizedBox(height: 2),
                              Text(n.body, style: const TextStyle(fontSize: 13, height: 1.4, color: tMuted)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(n.time, style: const TextStyle(fontSize: 11, color: tMuted)),
                            if (isNoticeUnread(n)) ...[
                              const SizedBox(height: 8),
                              const CircleAvatar(radius: 4, backgroundColor: tTeal),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ];
}
