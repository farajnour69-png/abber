import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/admin_data.dart';
import '../../services/admin_directory.dart';
import '../../theme/app_colors.dart';
import 'admin_shell.dart';
import 'admin_ui.dart';

// ===================================================================
// الأدمن 02 – المستخدمين (أولياء الأمور / الأطفال / الأخصائيين)
// 02.1 تفاصيل ولي الأمر، 02.2 سجل مدفوعاته، 02.3 جلساته
// ===================================================================

/// التاب (بلا رجوع)
class AdminUsersTab extends StatelessWidget {
  const AdminUsersTab({super.key, required this.ctx});
  final AdminContext ctx;
  @override
  Widget build(BuildContext context) => Column(children: [
        const ATabTitle('المستخدمين'),
        Expanded(child: _UsersView(ctx: ctx, tab: 0)),
      ]);
}

/// نفس القائمة كشاشة (من الرئيسية مثلاً) على تبويب معيّن
class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key, required this.ctx, this.tab = 0});
  final AdminContext ctx;
  final int tab;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: aBg,
        appBar: AppBar(
          backgroundColor: aBg,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          title: const Text('المستخدمين', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: aText)),
          leading: IconButton(
            tooltip: 'رجوع',
            icon: const Icon(Icons.chevron_right_rounded, size: 28, color: aText),
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        body: _UsersView(ctx: ctx, tab: tab),
      );
}

class _UsersView extends StatefulWidget {
  const _UsersView({required this.ctx, required this.tab});
  final AdminContext ctx;
  final int tab;
  @override
  State<_UsersView> createState() => _UsersViewState();
}

class _UsersViewState extends State<_UsersView> {
  late int _tab = widget.tab;
  int _filter = 0;
  String _q = '';

  AdminContext get ctx => widget.ctx;

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  bool _match(String s) => _q.isEmpty || s.toLowerCase().contains(_q.toLowerCase());

  @override
  Widget build(BuildContext context) => AdminBody(
        ctx: ctx,
        builder: (dir) {
          final (filters, cards) = switch (_tab) {
            0 => _guardians(dir),
            1 => _children(dir),
            _ => _therapists(dir),
          };
          return [
            ASegments(
              labels: const ['أولياء الأمور', 'الأطفال', 'الأخصائيين'],
              index: _tab,
              onChanged: (i) => setState(() {
                _tab = i;
                _filter = 0;
              }),
            ),
            ASearch(
              key: ValueKey('search-$_tab'),
              hint: switch (_tab) {
                0 => 'ابحث باسم ولي الأمر أو الإيميل',
                1 => 'ابحث باسم الطفل أو ولي الأمر',
                _ => 'ابحث باسم الأخصائي أو التخصص',
              },
              onChanged: (v) => setState(() => _q = v.trim()),
            ),
            AFilters(filters: filters, index: _filter, onChanged: (i) => setState(() => _filter = i)),
            if (cards.isEmpty) const AStateView.empty('ما في نتائج'),
            ...cards,
          ];
        },
      );

  // ----- أولياء الأمور -----
  (List<AFilter>, List<Widget>) _guardians(AdminDirectory dir) {
    final all = dir.guardians.where((g) => _match(g.name) || _match(g.email)).toList();
    final withT = all.where((g) => dir.guardianHasTherapist(g.uid)).toList();
    final without = all.where((g) => !dir.guardianHasTherapist(g.uid)).toList();
    final disabled = all.where((g) => g.disabled).toList();
    final shown = [all, withT, without, disabled][_filter.clamp(0, 3)];
    return (
      [
        (label: 'الكل', count: all.length, dot: null),
        (label: 'عندهم أخصائي', count: withT.length, dot: aTeal),
        (label: 'بدون أخصائي', count: without.length, dot: AppColors.warning),
        (label: 'معطّل', count: disabled.length, dot: AppColors.error),
      ],
      [for (final g in shown) _guardianCard(dir, g)],
    );
  }

  Widget _guardianCard(AdminDirectory dir, AdminUserRow g) {
    final kids = dir.childrenOf(g.uid);
    final active = dir.bookingsOf(g.uid).where((b) => b.active).toList();
    final therapists = {for (final b in active) b.therapistName}.where((n) => n.isNotEmpty).toList();
    final monthly = active.any((b) => !b.singleSession);
    return ACard(
      key: ValueKey('guardian-${g.uid}'),
      onTap: () => _open(AdminGuardianScreen(ctx: ctx, guardian: g)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ALetter(g.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(g.name.isEmpty ? 'بلا اسم' : g.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text(g.email, style: aSmall, textDirection: TextDirection.ltr),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                if (g.disabled)
                  const APill('معطّل', tone: ATone.error)
                else if (active.isEmpty)
                  const APill('بدون أخصائي', tone: ATone.warning)
                else ...[
                  const APill('فعّال', tone: ATone.success),
                  APill(monthly ? 'خطة شهرية' : 'لكل جلسة', tone: monthly ? ATone.teal : ATone.purple),
                ],
              ]),
            ]),
          ),
          const Icon(Icons.chevron_left_rounded, color: aMuted),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.child_care_rounded, size: 16, color: aMuted),
          const SizedBox(width: 4),
          Expanded(
            child: Text([aChildren(kids.length), ...therapists].join(' · '),
                style: aSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Text(g.createdAt == null ? '' : 'سجّل ${aDate(g.createdAt)}', style: aSmall),
        ]),
      ]),
    );
  }

  // ----- الأطفال -----
  (List<AFilter>, List<Widget>) _children(AdminDirectory dir) {
    String guardianName(AdminChild c) => dir.user(c.guardianUid)?.name ?? '';
    final all = dir.children.where((c) => _match(c.name) || _match(guardianName(c))).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final withT = all.where((c) => dir.activeBookingOf(c) != null).toList();
    final without = all.where((c) => dir.activeBookingOf(c) == null).toList();
    final older = all.where((c) => c.age >= 10).toList();
    final shown = [all, withT, without, older][_filter.clamp(0, 3)];
    return (
      [
        (label: 'الكل', count: all.length, dot: null),
        (label: 'عندهم أخصائي', count: withT.length, dot: aTeal),
        (label: 'بدون أخصائي', count: without.length, dot: AppColors.warning),
        (label: 'من 10 لـ 16 سنة', count: older.length, dot: AppColors.secondary),
      ],
      [
        for (final c in shown)
          () {
            final b = dir.activeBookingOf(c);
            final last = b == null ? null : dir.lastSessionOf(b.id);
            final g = dir.user(c.guardianUid);
            return ACard(
              key: ValueKey('child-${c.guardianUid}-${c.id}'),
              onTap: g == null ? null : () => _open(AdminGuardianScreen(ctx: ctx, guardian: g)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  ALetter(c.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      Text('${c.ageLabel.split(' · ').first} · ولي الأمر: ${guardianName(c)}', style: aSmall),
                      const SizedBox(height: 6),
                      Wrap(spacing: 6, runSpacing: 4, children: [
                        if (c.program.isNotEmpty) APill(c.program, tone: ATone.purple),
                        b == null ? const APill('بدون أخصائي', tone: ATone.warning) : const APill('فعّال', tone: ATone.success),
                      ]),
                    ]),
                  ),
                  if (g != null) const Icon(Icons.chevron_left_rounded, color: aMuted),
                ]),
                if (b != null) ...[
                  const SizedBox(height: 10),
                  Row(children: [
                    const Icon(Icons.person_outline_rounded, size: 16, color: aMuted),
                    const SizedBox(width: 4),
                    Expanded(child: Text(b.therapistName, style: aSmall)),
                    if (last != null) Text('آخر جلسة ${last.day} ${aMonths[last.month - 1]}', style: aSmall),
                  ]),
                ],
              ]),
            );
          }(),
      ],
    );
  }

  // ----- الأخصائيين -----
  (List<AFilter>, List<Widget>) _therapists(AdminDirectory dir) {
    String spec(AdminUserRow t) => dir.therapistInfo[t.uid]?.specialty ?? '';
    final all = dir.therapists.where((t) => _match(t.name) || _match(spec(t)) || _match(t.email)).toList();
    final trial = all.where((t) => dir.subOf(t.uid) == TherapistSub.trial).toList();
    final paid = all.where((t) => dir.subOf(t.uid) == TherapistSub.paid).toList();
    final ending = all.where((t) => dir.subOf(t.uid) == TherapistSub.endingSoon).toList();
    final expired = all.where((t) => dir.subOf(t.uid) == TherapistSub.expired).toList();
    final shown = [all, trial, paid, ending, expired][_filter.clamp(0, 4)];
    return (
      [
        (label: 'الكل', count: all.length, dot: null),
        (label: 'فترة مجانية', count: trial.length, dot: aTeal),
        (label: 'اشتراك مدفوع', count: paid.length, dot: AppColors.secondary),
        (label: 'تنتهي فترتهم قريبًا', count: ending.length, dot: AppColors.warning),
        (label: 'منتهي', count: expired.length, dot: AppColors.error),
      ],
      [for (final t in shown) _therapistCard(dir, t)],
    );
  }

  Widget _therapistCard(AdminDirectory dir, AdminUserRow t) {
    final info = dir.therapistInfo[t.uid];
    final kids = {for (final b in dir.bookingsOfTherapist(t.uid).where((b) => b.active)) '${b.guardianUid}/${b.childName}'}.length;
    final sub = dir.subOf(t.uid);
    final left = dir.trialDaysLeft(t.uid);
    final rating = info?.rating;
    return ACard(
      key: ValueKey('therapist-${t.uid}'),
      onTap: () => _therapistSheet(dir, t),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ALetter(t.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.name.isEmpty ? 'أخصائي' : t.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text([if (info?.specialty.isNotEmpty == true) info!.specialty, aChildren(kids)].join(' · '), style: aSmall),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                if (t.disabled) const APill('معطّل', tone: ATone.error),
                switch (sub) {
                  TherapistSub.trial => APill(left == null ? 'فترة مجانية' : 'مجاني · باقي $left يوم', tone: ATone.teal),
                  TherapistSub.endingSoon => APill('تنتهي بعد ${left ?? 0} يوم', tone: ATone.warning),
                  TherapistSub.paid => const APill('اشتراك مدفوع', tone: ATone.purple),
                  TherapistSub.expired => const APill('انتهت الفترة', tone: ATone.error),
                  TherapistSub.none => const APill('لسا ما كمّل الإعداد', tone: ATone.neutral),
                },
                if (rating != null) APill('★ ${rating.toStringAsFixed(1)}', tone: ATone.warning),
              ]),
            ]),
          ),
          const Icon(Icons.chevron_left_rounded, color: aMuted),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.mail_outline_rounded, size: 16, color: aMuted),
          const SizedBox(width: 4),
          Expanded(child: Text(t.email, style: aSmall, textDirection: TextDirection.ltr, textAlign: TextAlign.end)),
          const SizedBox(width: 8),
          Text(t.createdAt == null ? '' : 'انضم ${aDate(t.createdAt)}', style: aSmall),
        ]),
      ]),
    );
  }

  Future<void> _therapistSheet(AdminDirectory dir, AdminUserRow t) async {
    final sessions = dir.sessionsOfTherapist(t.uid);
    final done = sessions.where((s) => s.completedAt != null).length;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx2) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ALetter(t.name, size: 64),
          const SizedBox(height: 8),
          Text(t.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          Text(dir.therapistInfo[t.uid]?.specialty ?? '', style: aSmall),
          const SizedBox(height: 12),
          AInfoRow('الإيميل', t.email, icon: Icons.mail_outline_rounded),
          if (t.phone.isNotEmpty) AInfoRow('الجوال', t.phone, icon: Icons.phone_outlined),
          AInfoRow('الجلسات المكتملة', '$done', icon: Icons.event_available_outlined),
          AInfoRow('انضم', aDate(t.createdAt), icon: Icons.calendar_today_outlined),
          const SizedBox(height: 12),
          if (ctx.isSupervisor)
          AOutlineButton(
            t.disabled ? 'تفعيل الحساب' : 'تعطيل الحساب',
            color: t.disabled ? null : AppColors.error,
            onPressed: () async {
              Navigator.pop(ctx2);
              await setAccountDisabled(context, ctx, t);
            },
          ),
        ]),
      ),
    );
  }
}

/// تعطيل / تفعيل حساب (مع تأكيد)
Future<void> setAccountDisabled(BuildContext context, AdminContext ctx, AdminUserRow u) async {
  final disable = !u.disabled;
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(disable ? 'تعطيل الحساب؟' : 'تفعيل الحساب؟'),
      content: Text(disable
          ? '${u.name} ما رح يقدر يدخل على التطبيق لحد ما تفعّليه من جديد.'
          : '${u.name} رح يقدر يدخل على التطبيق من جديد.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
        TextButton(
          onPressed: () => Navigator.pop(d, true),
          child: Text(disable ? 'تعطيل' : 'تفعيل', style: TextStyle(color: disable ? AppColors.error : aTeal)),
        ),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await UsersData.setDisabled(u.uid, disable);
    await ctx.reload();
    if (context.mounted) aSnack(context, disable ? 'انعطّل الحساب' : 'انفعّل الحساب');
  } catch (_) {
    if (context.mounted) aSnack(context, 'ما زبط. تأكد من الاتصال وحاول مرة تانية.');
  }
}

// ===================================================================
// 02.1 تفاصيل ولي الأمر
// ===================================================================

class AdminGuardianScreen extends StatelessWidget {
  const AdminGuardianScreen({super.key, required this.ctx, required this.guardian});
  final AdminContext ctx;
  final AdminUserRow guardian;

  void _open(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final dir = ctx.dir!;
    final g = dir.user(guardian.uid) ?? guardian;
    final kids = dir.childrenOf(g.uid);
    final bookings = dir.bookingsOf(g.uid);
    final active = bookings.where((b) => b.active).toList();
    final plan = active.where((b) => !b.singleSession).firstOrNull ?? active.firstOrNull;
    final payments = dir.paymentsOf(g.uid);
    final sessions = dir.sessionsOf(g.uid)..sort((a, b) => b.start.compareTo(a.start));

    AdminBooking? bookingOf(String id) => dir.booking(id);
    String childOf(String bookingId) => bookingOf(bookingId)?.childName.split(' ').first ?? '';
    String therapistOf(String bookingId) => bookingOf(bookingId)?.therapistName ?? '';

    final monthSessions = plan == null
        ? 0
        : sessions.where((s) => s.bookingId == plan.id && s.start.month == DateTime.now().month && s.start.year == DateTime.now().year).length;

    return APage(
      title: 'تفاصيل ولي الأمر',
      children: [
        // الملف
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ALetter(g.name, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(g.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('ولي أمر · سجّل ${aDate(g.createdAt)}', style: aSmall),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, children: [
                    g.disabled ? const APill('معطّل', tone: ATone.error) : const APill('فعّال', tone: ATone.success),
                    if (plan != null) APill(plan.singleSession ? 'لكل جلسة' : 'خطة شهرية', tone: ATone.teal),
                  ]),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
              child: Column(children: [
                AInfoRow('الإيميل', g.email, icon: Icons.mail_outline_rounded),
                if (g.phone.isNotEmpty) AInfoRow('الجوال', g.phone, icon: Icons.phone_outlined),
              ]),
            ),
            const SizedBox(height: 12),
            // Figma 02.1: زرين Small 40 بنص العرض (Half Width) وبينهم 16
            Row(children: [
              Expanded(
                child: AbberButton(
                  'إرسال رسالة',
                  size: AbberButtonSize.small,
                  onTap: () => launchUrl(Uri(scheme: 'mailto', path: g.email, queryParameters: {'subject': 'عَبِّر'})),
                ),
              ),
              if (ctx.isSupervisor) ...[
                const SizedBox(width: 16),
                Expanded(
                  child: AbberButton.secondary(
                    g.disabled ? 'تفعيل الحساب' : 'تعطيل الحساب',
                    size: AbberButtonSize.small,
                    color: g.disabled ? null : AppColors.error,
                    onTap: () => setAccountDisabled(context, ctx, g).then((_) {
                      if (context.mounted) Navigator.maybePop(context);
                    }),
                  ),
                ),
              ],
            ]),
          ]),
        ),

        // الخطة والدفع
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const ASectionHeader('الخطة والدفع', icon: Icons.account_balance_wallet_outlined),
            const SizedBox(height: 8),
            if (plan == null)
              const Text('ما عنده خطة فعّالة هلأ', style: aSmall)
            else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(plan.singleSession ? 'جلسة واحدة' : 'الخطة الشهرية', style: aBody),
                      Text(plan.singleSession
                          ? 'بيدفع لكل جلسة لحالها'
                          : '${plan.planSessions} جلسات بالشهر · مع ${plan.therapistName}', style: aSmall),
                    ]),
                  ),
                  Text(plan.singleSession ? aMoney(plan.amountUsd) : '${aMoney(plan.planPriceUsd)} / شهر',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: aTealDark)),
                ]),
              ),
              if (!plan.singleSession && plan.planEnds != null)
                AInfoRow('تتجدد', aDate(plan.planEnds), icon: Icons.autorenew_rounded),
              if (payments.isNotEmpty)
                AInfoRow('آخر دفعة', aDate(payments.first.confirmedAt ?? payments.first.paidAt), icon: Icons.receipt_long_outlined),
              if (!plan.singleSession && plan.planSessions > 0) ...[
                AInfoRow('الجلسات المتبقية', '${(plan.planSessions - monthSessions).clamp(0, plan.planSessions)} من ${plan.planSessions}',
                    icon: Icons.schedule_rounded),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: (monthSessions / plan.planSessions).clamp(0, 1).toDouble(),
                    minHeight: 6,
                    color: aTeal,
                    backgroundColor: AppColors.primaryLightActive,
                  ),
                ),
              ],
            ],
          ]),
        ),

        // الأطفال
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ASectionHeader('الأطفال (${kids.length})', icon: Icons.child_care_rounded),
            if (kids.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('لسا ما أضاف أطفال', style: aSmall)),
            for (final c in kids)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    ALetter(c.name, size: 40),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(c.firstName, style: aBody),
                        Text(c.ageLabel, style: aSmall),
                      ]),
                    ),
                  ]),
                  AInfoRow('الأخصائي', dir.activeBookingOf(c)?.therapistName ?? 'بدون أخصائي'),
                  AInfoRow('البرنامج', [c.program, if (c.level.isNotEmpty) 'المستوى: ${c.level}'].where((s) => s.isNotEmpty).join(' · ')),
                ]),
              ),
          ]),
        ),

        // سجل المدفوعات
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ASectionHeader('سجل المدفوعات',
                trailing: payments.isEmpty ? null : ALink('عرض الكل', onTap: () => _open(context, AdminGuardianPaymentsScreen(ctx: ctx, guardian: g)))),
            if (payments.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('لسا ما في دفعات', style: aSmall)),
            ADivided([for (final p in payments.take(4)) PaymentRow(p, child: childOf(p.bookingId))]),
          ]),
        ),

        // الجلسات
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ASectionHeader('الجلسات',
                trailing: sessions.isEmpty ? null : ALink('عرض الكل', onTap: () => _open(context, AdminGuardianSessionsScreen(ctx: ctx, guardian: g)))),
            if (sessions.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(dir.sessionsLoaded ? 'لسا ما في جلسات' : 'الجلسات بتظهر بعد نشر قواعد Firestore الجديدة', style: aSmall),
              ),
            ADivided([
              for (final s in sessions.take(4)) SessionRow(s, child: childOf(s.bookingId), therapist: therapistOf(s.bookingId)),
            ]),
          ]),
        ),
      ],
    );
  }
}

/// صف دفعة: النوع، التاريخ، المبلغ والحالة
class PaymentRow extends StatelessWidget {
  const PaymentRow(this.p, {super.key, this.child = ''});
  final BookingPayment p;
  final String child;

  @override
  Widget build(BuildContext context) {
    final label = switch (p.kind) {
      PaymentKind.plan => 'الخطة الشهرية',
      PaymentKind.renewal => 'تجديد الخطة',
      PaymentKind.single => 'جلسة واحدة',
    };
    return ARow(
      leading: const ATile(Icons.receipt_long_outlined, tint: AppColors.primaryLight, fg: aTeal, size: 36),
      title: label,
      subtitle: [aDate(p.confirmedAt ?? p.paidAt), if (child.isNotEmpty) child].join(' · '),
      trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(aMoney(p.amountUsd), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const APill('مدفوع', tone: ATone.success),
      ]),
    );
  }
}

/// صف جلسة: الموعد، الطفل والأخصائي، والحالة
class SessionRow extends StatelessWidget {
  const SessionRow(this.s, {super.key, required this.child, required this.therapist});
  final AdminSession s;
  final String child, therapist;

  @override
  Widget build(BuildContext context) {
    final (text, tone) = s.upcoming
        ? ('قادمة', ATone.teal)
        : s.completedAt != null
            ? ('تمّت', ATone.success)
            : s.missed
                ? ('فاتت', ATone.neutral)
                : ('اليوم', ATone.warning);
    return ARow(
      leading: ATile(s.inPerson ? Icons.place_outlined : Icons.videocam_outlined,
          tint: AppColors.primaryLight, fg: aTeal, size: 36),
      title: aSessionTime(s.start),
      subtitle: [child, therapist].where((x) => x.isNotEmpty).join(' · '),
      trailing: APill(text, tone: tone),
    );
  }
}

// ===================================================================
// 02.2 سجل مدفوعات ولي الأمر
// ===================================================================

class AdminGuardianPaymentsScreen extends StatelessWidget {
  const AdminGuardianPaymentsScreen({super.key, required this.ctx, required this.guardian});
  final AdminContext ctx;
  final AdminUserRow guardian;

  @override
  Widget build(BuildContext context) {
    final dir = ctx.dir!;
    final payments = dir.paymentsOf(guardian.uid);
    final total = payments.fold<int>(0, (a, p) => a + p.amountUsd);
    final byMonth = <String, List<BookingPayment>>{};
    for (final p in payments) {
      final d = p.confirmedAt ?? p.paidAt;
      byMonth.putIfAbsent(d == null ? '—' : '${aMonths[d.month - 1]} ${d.year}', () => []).add(p);
    }
    return APage(
      title: 'سجل المدفوعات',
      children: [
        Text(guardian.name, style: aTitle),
        APair(
          AStat(icon: Icons.payments_outlined, value: aMoney(total), label: 'إجمالي المدفوع', tint: AppColors.primaryLight, fg: aTeal),
          AStat(icon: Icons.receipt_long_outlined, value: '${payments.length}', label: 'عدد الدفعات',
              tint: AppColors.secondaryLight, fg: AppColors.secondary),
        ),
        if (payments.isEmpty) const AStateView.empty('لسا ما في دفعات'),
        for (final e in byMonth.entries)
          ACard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.key, style: aTitle),
              ADivided([for (final p in e.value) PaymentRow(p, child: dir.booking(p.bookingId)?.childName.split(' ').first ?? '')]),
            ]),
          ),
      ],
    );
  }
}

// ===================================================================
// 02.3 جلسات ولي الأمر
// ===================================================================

class AdminGuardianSessionsScreen extends StatelessWidget {
  const AdminGuardianSessionsScreen({super.key, required this.ctx, required this.guardian});
  final AdminContext ctx;
  final AdminUserRow guardian;

  @override
  Widget build(BuildContext context) {
    final dir = ctx.dir!;
    final all = dir.sessionsOf(guardian.uid);
    final upcoming = all.where((s) => s.upcoming).toList()..sort((a, b) => a.start.compareTo(b.start));
    final past = all.where((s) => !s.upcoming).toList()..sort((a, b) => b.start.compareTo(a.start));
    final now = DateTime.now();
    final month = all.where((s) => s.start.year == now.year && s.start.month == now.month).length;
    final done = all.where((s) => s.completedAt != null).length;
    String child(AdminSession s) => dir.booking(s.bookingId)?.childName.split(' ').first ?? '';
    String therapist(AdminSession s) => dir.booking(s.bookingId)?.therapistName ?? '';
    return APage(
      title: 'الجلسات',
      children: [
        Text(guardian.name, style: aTitle),
        APair(
          AStat(icon: Icons.calendar_month_outlined, value: '$month', label: 'جلسات هالشهر', tint: AppColors.primaryLight, fg: aTeal),
          AStat(icon: Icons.event_available_outlined, value: '$done', label: 'جلسات مكتملة',
              tint: AppColors.successLight, fg: AppColors.successDark),
        ),
        if (all.isEmpty) const AStateView.empty('لسا ما في جلسات'),
        if (upcoming.isNotEmpty)
          ACard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('القادمة', style: aTitle),
              ADivided([for (final s in upcoming) SessionRow(s, child: child(s), therapist: therapist(s))]),
            ]),
          ),
        if (past.isNotEmpty)
          ACard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('السابقة', style: aTitle),
              ADivided([for (final s in past) SessionRow(s, child: child(s), therapist: therapist(s))]),
            ]),
          ),
      ],
    );
  }
}
