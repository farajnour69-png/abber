import 'package:flutter/material.dart';

import '../../models/care_plan_data.dart' show arabicWeekdays;
import '../../services/admin_data.dart';
import '../../services/admin_directory.dart';
import '../../theme/app_colors.dart';
import 'admin_payments.dart';
import 'admin_reports.dart';
import 'admin_requests.dart';
import 'admin_shell.dart';
import 'admin_ui.dart';
import 'admin_users.dart';

// ===================================================================
// الأدمن 01 – الرئيسية، و01.1 – كل النشاطات
// ===================================================================

class AdminHomeTab extends StatefulWidget {
  const AdminHomeTab({super.key, required this.ctx});
  final AdminContext ctx;

  @override
  State<AdminHomeTab> createState() => _AdminHomeTabState();
}

class _AdminHomeTabState extends State<AdminHomeTab> {
  int _days = 7;

  AdminContext get ctx => widget.ctx;

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) => Column(children: [
        // البحث والإشعارات
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(children: [
            IconButton(
              tooltip: 'كل النشاطات',
              icon: const Icon(Icons.notifications_none_rounded, color: aText),
              onPressed: () => _open(AdminActivityScreen(ctx: ctx)),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'بحث',
              icon: const Icon(Icons.search_rounded, color: aText),
              onPressed: () => ctx.go(1),
            ),
          ]),
        ),
        Expanded(child: AdminBody(ctx: ctx, builder: _content)),
      ]);

  List<Widget> _content(AdminDirectory dir) {
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'صباح الخير' : 'مساء الخير';
    final weekday = arabicWeekdays[now.weekday - 1];
    final staleReceipts = dir.bookings
        .where((b) =>
            b.state == BookingState.waitingConfirm && b.paidAt != null && now.difference(b.paidAt!) > const Duration(hours: 48))
        .length;
    final ending = dir.therapists.where((t) => dir.subOf(t.uid) == TherapistSub.endingSoon).length;
    final activeSubs = dir.therapists
        .where((t) => const [TherapistSub.trial, TherapistSub.endingSoon, TherapistSub.paid].contains(dir.subOf(t.uid)))
        .length;
    final decisions = ctx.pendingApplications + ctx.openProtection + staleReceipts + ending;
    final activity = adminActivity(ctx, dir);

    return [
      // التحية
      Row(children: [
        ALetter(ctx.name),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$greeting، ${ctx.name.split(' ').first}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: aText)),
            Text('$weekday، ${aDate(now)} · هاي آخر أخبار عَبِّر', style: aSmall.copyWith(fontSize: 13)),
          ]),
        ),
      ]),
      APair(
        AStat(icon: Icons.family_restroom_rounded, value: '${dir.guardians.length}', label: 'أولياء الأمور',
            tint: AppColors.primaryLight, fg: aTeal),
        AStat(icon: Icons.child_care_rounded, value: '${dir.children.length}', label: 'الأطفال',
            tint: AppColors.secondaryLight, fg: AppColors.secondary),
      ),
      APair(
        AStat(icon: Icons.how_to_reg_outlined, value: '${dir.therapists.length}', label: 'الأخصائيين',
            tint: AppColors.warningLight, fg: AppColors.warningDarker),
        AStat(icon: Icons.verified_outlined, value: '$activeSubs', label: 'اشتراكات فعّالة',
            tint: AppColors.primaryLight, fg: aTeal),
      ),

      // بتستنى قرارك
      ACard(
        child: Column(children: [
          ASectionHeader('بتستنى قرارك',
              trailing: decisions == 0 ? null : APill('$decisions ${decisions == 1 ? 'طلب' : 'طلبات'}', tone: ATone.error, solid: true)),
          if (decisions == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('ما في إشي بيستنى قرارك هلأ ✨', style: aSmall),
            ),
          ADivided([
            if (ctx.pendingApplications > 0)
              ARow(
                leading: const ATile(Icons.person_add_alt_outlined, tint: AppColors.secondaryLight, fg: AppColors.secondary),
                title: 'طلبات انضمام أخصائيين',
                subtitle: ctx.pendingApplications == 1
                    ? 'طلب جديد لازم تراجعيه'
                    : '${ctx.pendingApplications} طلبات جديدة لازم تراجعيها',
                trailing: APill('${ctx.pendingApplications}', tone: ATone.purple, solid: true),
                chevron: true,
                onTap: () => _open(AdminRequestsScreen(ctx: ctx)),
              ),
            if (ctx.openProtection > 0)
              ARow(
                leading: const ATile(Icons.gpp_maybe_outlined, tint: AppColors.errorLight, fg: AppColors.error),
                title: 'طلبات حماية الطفل',
                subtitle: ctx.urgentProtection > 0
                    ? (ctx.urgentProtection == 1 ? 'طلب واحد بأولوية عالية' : '${ctx.urgentProtection} طلبات بأولوية عالية')
                    : '${ctx.openProtection} قيد المراجعة',
                trailing: ctx.urgentProtection > 0
                    ? const APill('عاجل', tone: ATone.error, solid: true)
                    : APill('${ctx.openProtection}', tone: ATone.error, solid: true),
                chevron: true,
                onTap: () => _open(AdminRequestsScreen(ctx: ctx, protection: true)),
              ),
            if (staleReceipts > 0)
              ARow(
                leading: const ATile(Icons.receipt_long_outlined, tint: AppColors.warningLight, fg: AppColors.warningDarker),
                title: 'إيصالات بدون تأكيد',
                subtitle: '$staleReceipts ${staleReceipts == 1 ? 'دفعة إلها' : 'دفعات إلها'} أكتر من 48 ساعة ما أكدها الأخصائي',
                trailing: APill('$staleReceipts', tone: ATone.warning, solid: true),
                chevron: true,
                onTap: () => ctx.go(3),
              ),
            if (ending > 0)
              ARow(
                leading: const ATile(Icons.hourglass_empty_rounded, tint: AppColors.primaryLightHover, fg: aTealDark),
                title: 'اشتراكات بتخلص هالأسبوع',
                subtitle: ending == 1 ? 'أخصائي واحد فترته المجانية بتخلص' : '$ending أخصائيين فترتهم المجانية بتخلص',
                trailing: APill('$ending', tone: ATone.teal, solid: true),
                chevron: true,
                onTap: () => _open(AdminUsersScreen(ctx: ctx, tab: 2)),
              ),
          ]),
        ]),
      ),

      // التسجيلات الجديدة
      ACard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ASectionHeader('التسجيلات الجديدة',
              trailing: ARangeToggle(days: _days, onChanged: (d) => setState(() => _days = d))),
          const SizedBox(height: 4),
          Text('أولياء أمور وأخصائيين بآخر ${_days == 7 ? '7 أيام' : '30 يوم'}', style: aSmall),
          const SizedBox(height: 12),
          SignupsChart(users: dir.users, days: _days),
          const SizedBox(height: 8),
          const _Legend(),
          const Divider(height: 24, color: aBorder),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ALink('عرض التقارير', onTap: () => _open(AdminReportsScreen(ctx: ctx))),
          ),
        ]),
      ),

      // آخر النشاطات
      ACard(
        child: Column(children: [
          ASectionHeader('آخر النشاطات', trailing: ALink('عرض الكل', onTap: () => _open(AdminActivityScreen(ctx: ctx)))),
          if (activity.isEmpty) const AStateView.empty('لسا ما في نشاطات'),
          ADivided([for (final a in activity.take(4)) ActivityRow(a, onTap: () => openActivity(context, ctx, a))]),
        ]),
      ),
    ];
  }
}

/// تبديل 7 أيام / 30 يوم
class ARangeToggle extends StatelessWidget {
  const ARangeToggle({super.key, required this.days, required this.onChanged});
  final int days;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final d in const [7, 30])
            Semantics(
              button: true,
              selected: d == days,
              child: InkWell(
                onTap: () => onChanged(d),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: d == days ? AppColors.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(d == 7 ? '7 أيام' : '30 يوم',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: d == days ? FontWeight.w600 : FontWeight.w400,
                          color: d == days ? aText : aMuted)),
                ),
              ),
            ),
        ]),
      );
}

class _Legend extends StatelessWidget {
  const _Legend();
  @override
  Widget build(BuildContext context) {
    Widget item(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(t, style: const TextStyle(fontSize: 12, color: AppColors.neutralDarkActive)),
        ]);
    return Row(children: [
      item(aTeal, 'أولياء أمور'),
      const SizedBox(width: 16),
      item(AppColors.secondary, 'أخصائيين'),
    ]);
  }
}

/// رسم التسجيلات: عمودين لكل يوم (7 أيام) أو لكل أسبوع (30 يوم)
class SignupsChart extends StatelessWidget {
  const SignupsChart({super.key, required this.users, required this.days});
  final List<AdminUserRow> users;
  final int days;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // 7 أيام ← عمود لكل يوم. 30 يوم ← عمود لكل أسبوع (4 + الباقي)
    final buckets = <({String label, DateTime from, DateTime to})>[];
    if (days == 7) {
      for (var i = 6; i >= 0; i--) {
        final d = today.subtract(Duration(days: i));
        buckets.add((label: arabicWeekdays[d.weekday - 1], from: d, to: d.add(const Duration(days: 1))));
      }
    } else {
      for (var w = 3; w >= 0; w--) {
        final to = today.add(const Duration(days: 1)).subtract(Duration(days: w * 7));
        final from = w == 3 ? today.subtract(const Duration(days: 29)) : to.subtract(const Duration(days: 7));
        buckets.add((label: 'الأسبوع ${4 - w}', from: from, to: to));
      }
    }
    int count(String role, DateTime from, DateTime to) => users
        .where((u) => u.role == role && u.createdAt != null && !u.createdAt!.isBefore(from) && u.createdAt!.isBefore(to))
        .length;
    final data = [
      for (final b in buckets) (label: b.label, g: count('guardian', b.from, b.to), t: count('therapist', b.from, b.to)),
    ];
    final maxV = data.fold<int>(1, (m, d) => [m, d.g, d.t].reduce((a, b) => a > b ? a : b));
    return Semantics(
      label: 'رسم التسجيلات: ${[for (final d in data) '${d.label} ${d.g} أولياء أمور و${d.t} أخصائيين'].join('، ')}',
      excludeSemantics: true,
      child: SizedBox(
        height: 144,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final d in data)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Expanded(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
                    _bar(d.g / maxV, aTeal),
                    const SizedBox(width: 4),
                    _bar(d.t / maxV, AppColors.secondary),
                  ]),
                ),
                const SizedBox(height: 6),
                FittedBox(child: Text(d.label, style: const TextStyle(fontSize: 10, color: aMuted))),
              ]),
            ),
        ]),
      ),
    );
  }

  Widget _bar(double f, Color c) => LayoutBuilder(
        builder: (_, box) => Container(
          width: 10,
          height: (box.maxHeight * f).clamp(2, box.maxHeight),
          decoration: BoxDecoration(color: c, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
        ),
      );
}

// ===================================================================
// النشاطات
// ===================================================================

enum ActivityKind { guardian, therapist, application, protection, invoice }

class AdminActivity {
  const AdminActivity({required this.kind, required this.title, required this.subtitle, required this.at, required this.id});
  final ActivityKind kind;
  final String title, subtitle, id;
  final DateTime? at;
}

List<AdminActivity> adminActivity(AdminContext ctx, AdminDirectory dir) {
  final list = <AdminActivity>[
    for (final u in dir.users)
      if (u.createdAt != null && u.role != 'admin')
        AdminActivity(
          kind: u.role == 'therapist' ? ActivityKind.therapist : ActivityKind.guardian,
          id: u.uid,
          title: u.role == 'therapist' ? 'انضم أخصائي جديد: ${u.name}' : 'سجّل ولي أمر جديد: ${u.name}',
          subtitle: u.role == 'therapist'
              ? (dir.therapistInfo[u.uid]?.specialty ?? '')
              : () {
                  final n = dir.childrenOf(u.uid).length;
                  final linked = dir.guardianHasTherapist(u.uid);
                  return n == 0 ? 'لسا ما أضاف أطفال' : 'أضاف ${aChildren(n)}${linked ? '' : ' · لسا بدون أخصائي'}';
                }(),
          at: u.createdAt,
        ),
    for (final a in ctx.applications)
      AdminActivity(
        kind: ActivityKind.application,
        id: a.uid,
        title: 'طلب انضمام جديد: ${a.name}',
        subtitle: [a.title, if (a.years.isNotEmpty) '${a.years} خبرة'].where((s) => s.isNotEmpty).join(' · '),
        at: a.sentAt,
      ),
    for (final p in ctx.protection)
      AdminActivity(
        kind: ActivityKind.protection,
        id: p.id,
        title: 'طلب حماية طفل: ${p.childName}',
        subtitle: 'من ${p.therapistName}${p.urgent ? ' · عاجل' : ''}',
        at: p.sentAt,
      ),
    for (final i in dir.invoices)
      AdminActivity(
        kind: ActivityKind.invoice,
        id: i.id,
        title: 'إيصال اشتراك جديد: ${i.therapistName}',
        subtitle: 'اشتراك الأخصائي · ${switch (i.status) {
          InvoiceStatus.underReview => 'بانتظار التأكيد',
          InvoiceStatus.approved => 'تم التأكيد',
          InvoiceStatus.rejected => 'مرفوض',
        }}',
        at: i.sentAt,
      ),
  ]..sort((a, b) => (b.at ?? DateTime(0)).compareTo(a.at ?? DateTime(0)));
  return list;
}

class ActivityRow extends StatelessWidget {
  const ActivityRow(this.a, {super.key, this.onTap});
  final AdminActivity a;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, tint, fg) = switch (a.kind) {
      ActivityKind.guardian => (Icons.person_add_alt_outlined, AppColors.primaryLightHover, aTealDark),
      ActivityKind.therapist => (Icons.how_to_reg_outlined, AppColors.warningLight, AppColors.warningDarker),
      ActivityKind.application => (Icons.description_outlined, AppColors.secondaryLight, AppColors.secondary),
      ActivityKind.protection => (Icons.gpp_maybe_outlined, AppColors.errorLight, AppColors.error),
      ActivityKind.invoice => (Icons.account_balance_wallet_outlined, AppColors.successLight, AppColors.successDark),
    };
    return ARow(
      leading: ATile(icon, tint: tint, fg: fg, size: 36),
      title: a.title,
      subtitle: a.subtitle,
      trailing: Text(aAgo(a.at), style: const TextStyle(fontSize: 11, color: aMuted)),
      onTap: onTap,
    );
  }
}

/// الضغط على نشاط بيفتح تفاصيله
void openActivity(BuildContext context, AdminContext ctx, AdminActivity a) {
  final dir = ctx.dir;
  Widget? page;
  switch (a.kind) {
    case ActivityKind.guardian:
      final u = dir?.user(a.id);
      if (u != null) page = AdminGuardianScreen(ctx: ctx, guardian: u);
    case ActivityKind.therapist:
      page = AdminUsersScreen(ctx: ctx, tab: 2);
    case ActivityKind.application:
      final app = ctx.applications.where((x) => x.uid == a.id).firstOrNull;
      if (app != null) page = AdminApplicationScreen(ctx: ctx, application: app);
    case ActivityKind.protection:
      final p = ctx.protection.where((x) => x.id == a.id).firstOrNull;
      if (p != null) page = AdminProtectionScreen(ctx: ctx, request: p);
    case ActivityKind.invoice:
      final i = dir?.invoices.where((x) => x.id == a.id).firstOrNull;
      if (i != null) page = AdminInvoiceScreen(ctx: ctx, invoice: i);
  }
  if (page != null) Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
}

/// الأدمن 01.1 – كل النشاطات (مقسّمة: اليوم، أمس، هالأسبوع، أقدم)
class AdminActivityScreen extends StatelessWidget {
  const AdminActivityScreen({super.key, required this.ctx});
  final AdminContext ctx;

  @override
  Widget build(BuildContext context) {
    final dir = ctx.dir;
    final all = dir == null ? const <AdminActivity>[] : adminActivity(ctx, dir);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    String group(DateTime? d) {
      if (d == null) return 'أقدم';
      final day = DateTime(d.year, d.month, d.day);
      if (day == today) return 'اليوم';
      if (day == today.subtract(const Duration(days: 1))) return 'أمس';
      if (today.difference(day).inDays < 7) return 'هالأسبوع';
      return 'أقدم';
    }

    final groups = <String, List<AdminActivity>>{};
    for (final a in all.take(80)) {
      groups.putIfAbsent(group(a.at), () => []).add(a);
    }
    return APage(
      title: 'كل النشاطات',
      children: [
        if (all.isEmpty) const AStateView.empty('لسا ما في نشاطات'),
        for (final e in groups.entries)
          ACard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.key, style: aTitle),
              ADivided([for (final a in e.value) ActivityRow(a, onTap: () => openActivity(context, ctx, a))]),
            ]),
          ),
      ],
    );
  }
}
