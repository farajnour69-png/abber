import 'package:flutter/material.dart';

import '../admin_overview_data.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

// ===================================================================
// Admin 01 · نظرة عامة
// ===================================================================

class AdminOverviewScreen extends StatefulWidget {
  const AdminOverviewScreen({super.key, required this.adminName, required this.openSection});
  final String adminName;

  /// فتح قسم بالقائمة الجانبية (فهرسه بـ adminNav)
  final ValueChanged<int> openSection;

  @override
  State<AdminOverviewScreen> createState() => _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends State<AdminOverviewScreen> {
  int _days = 7;
  late Future<OverviewStats> _future = loadOverview(days: _days);

  void _reload() => setState(() => _future = loadOverview(days: _days));

  @override
  Widget build(BuildContext context) {
    final first = widget.adminName.split(' ').first;
    return FutureBuilder<OverviewStats>(
      future: _future,
      builder: (context, snap) {
        return ListView(
          padding: const EdgeInsets.all(32),
          children: [
            AdminHeader(
              title: 'نظرة عامة',
              subtitle: '${adminLongDate(DateTime.now())} · أهلاً ${first.isEmpty ? '' : first}، هاي آخر أخبار عبّر',
              adminName: widget.adminName,
            ),
            const SizedBox(height: 24),
            if (snap.hasError)
              AdminPanel(
                child: Row(
                  children: [
                    Expanded(
                      child: Text('تعذّر تحميل البيانات. تأكد إنه الحساب أدمن وإنه القواعد منشورة.\n${snap.error}',
                          style: AdminText.body14.copyWith(color: AdminColors.errorStrong)),
                    ),
                    TextButton(onPressed: _reload, child: const Text('إعادة المحاولة')),
                  ],
                ),
              )
            else if (!snap.hasData)
              const Padding(
                padding: EdgeInsets.all(80),
                child: Center(child: CircularProgressIndicator(color: AdminColors.primary)),
              )
            else
              ..._content(snap.data!),
          ],
        );
      },
    );
  }

  List<Widget> _content(OverviewStats s) => [
        // KPIs
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AdminKpiCard(
                value: '${s.guardians}',
                label: 'أولياء الأمور',
                icon: 'users',
                iconBg: AdminColors.primarySoft,
                iconColor: AdminColors.primary,
                delta: s.newGuardians > 0 ? '+${s.newGuardians}' : null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: AdminKpiCard(
                value: '${s.children}',
                label: 'الأطفال',
                icon: 'smile',
                iconBg: AdminColors.primarySoft,
                iconColor: AdminColors.primary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: AdminKpiCard(
                value: '${s.therapists}',
                label: 'الأخصائيين',
                icon: 'usercheck',
                iconBg: AdminColors.secondarySoft,
                iconColor: AdminColors.secondary,
                delta: s.newTherapists > 0 ? '+${s.newTherapists}' : null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: AdminKpiCard(
                value: '${s.activeSubs}',
                label: 'اشتراكات أخصائيين فعّالة',
                icon: 'card',
                iconBg: AdminColors.warningSoft,
                iconColor: AdminColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        // التسجيلات + بتستنى قرارك
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _signupsChart(s)),
              const SizedBox(width: 16),
              SizedBox(width: 400, child: _pending(s)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // آخر النشاطات + اشتراكات الأخصائيين
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _activity(s)),
              const SizedBox(width: 16),
              SizedBox(width: 400, child: _subs(s)),
            ],
          ),
        ),
      ];

  Widget _range(String text, int days) {
    final on = _days == days;
    return GestureDetector(
      onTap: () {
        if (on) return;
        _days = days;
        _reload();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: on ? AdminColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: on ? const [BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 2)] : null,
        ),
        child: Text(text,
            style: AdminText.label12.copyWith(color: on ? AdminColors.text : AdminColors.textMuted)),
      ),
    );
  }

  Widget _signupsChart(OverviewStats s) {
    final maxV = s.signups.fold<int>(1, (m, d) => [m, d.guardians, d.therapists].reduce((a, b) => a > b ? a : b));
    // 30 يوم: أعمدة أنحف وبلا أسماء الأيام
    final wide = s.signups.length > 7;
    return AdminPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('التسجيلات الجديدة', style: AdminText.title18),
                    const SizedBox(height: 2),
                    Text('أولياء أمور وأخصائيين بآخر $_days ${_days == 7 ? 'أيام' : 'يوم'}', style: AdminText.body13),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: AdminColors.subtle, borderRadius: BorderRadius.circular(999)),
                child: Row(children: [_range('7 أيام', 7), _range('30 يوم', 30)]),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final d in s.signups)
                  Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Tooltip(
                        message: '${d.day.day}/${d.day.month} · أولياء أمور ${d.guardians} · أخصائيين ${d.therapists}',
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _bar(d.guardians, maxV, AdminColors.primary, wide),
                            SizedBox(width: wide ? 2 : 4),
                            _bar(d.therapists, maxV, AdminColors.secondary, wide),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(wide ? '${d.day.day}' : adminWeekdays[d.day.weekday - 1], style: AdminText.caption11),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _legend(AdminColors.primary, 'أولياء أمور'),
              const SizedBox(width: 16),
              _legend(AdminColors.secondary, 'أخصائيين'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(int v, int maxV, Color c, bool thin) => Container(
        width: thin ? 5 : 14,
        // أعلى عمود 150 (من 200 مع اسم اليوم)، والصفر بيبيّن خط صغير
        height: v == 0 ? 2 : 150 * v / maxV,
        decoration: BoxDecoration(
          color: v == 0 ? c.withValues(alpha: 0.3) : c,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        ),
      );

  Widget _legend(Color c, String text) => Row(
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(text, style: AdminText.body12),
        ],
      );

  Widget _pending(OverviewStats s) => AdminPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminPanelHead('بتستنى قرارك'),
            const SizedBox(height: 16),
            AdminPendingItem(
              title: 'طلبات انضمام أخصائيين',
              subtitle: s.pendingApplications == 0
                  ? 'ما في طلبات جديدة'
                  : '${s.pendingApplications} ${s.pendingApplications == 1 ? 'طلب جديد' : 'طلبات جديدة'} لازم تراجعيها',
              count: s.pendingApplications,
              icon: 'inbox',
              iconBg: AdminColors.primarySoft,
              iconColor: AdminColors.primary,
              countColor: AdminColors.primary,
              onTap: () => widget.openSection(4),
            ),
            const SizedBox(height: 16),
            AdminPendingItem(
              title: 'طلبات حماية الطفل',
              subtitle: s.protectionUrgent > 0
                  ? '${s.protectionUrgent == 1 ? 'طلب واحد' : '${s.protectionUrgent} طلبات'} بأولوية عالية'
                  : s.protectionOpen == 0
                      ? 'ما في طلبات مفتوحة'
                      : 'قيد المراجعة',
              count: s.protectionOpen,
              icon: 'shield',
              iconBg: AdminColors.errorSoft,
              iconColor: AdminColors.error,
              countColor: AdminColors.error,
              onTap: () => widget.openSection(5),
            ),
            const SizedBox(height: 16),
            AdminPendingItem(
              title: 'إيصالات بدون تأكيد',
              subtitle: '${s.staleReceipts} دفعات إلها أكتر من 48 ساعة ما أكدها الأخصائي',
              count: s.staleReceipts,
              icon: 'card',
              iconBg: AdminColors.warningSoft,
              iconColor: AdminColors.warning,
              countColor: AdminColors.warningStrong,
              onTap: () => widget.openSection(6),
            ),
            const SizedBox(height: 16),
            AdminPendingItem(
              title: 'اشتراكات بتخلص هالأسبوع',
              subtitle: '${s.trialsEndingWeek} أخصائيين بتخلص فترتهم المجانية',
              count: s.trialsEndingWeek,
              icon: 'card',
              iconBg: AdminColors.warningSoft,
              iconColor: AdminColors.warning,
              countColor: AdminColors.warningStrong,
              onTap: () => widget.openSection(6),
            ),
          ],
        ),
      );

  Widget _activity(OverviewStats s) => AdminPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminPanelHead('آخر النشاطات'),
            const SizedBox(height: 16),
            if (s.activity.isEmpty) Text('ما في نشاطات لسا.', style: AdminText.body14),
            for (var i = 0; i < s.activity.length; i++)
              AdminActivityRow(
                title: s.activity[i].title,
                subtitle: s.activity[i].subtitle,
                time: adminTimeAgo(s.activity[i].at),
                last: i == s.activity.length - 1,
              ),
          ],
        ),
      );

  Widget _subs(OverviewStats s) => AdminPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminPanelHead('اشتراكات الأخصائيين', onAll: () => widget.openSection(6)),
            const SizedBox(height: 16),
            if (s.subs.isEmpty) Text('ما في أخصائيين لسا.', style: AdminText.body14),
            for (final sub in s.subs.take(5))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sub.name, style: AdminText.label14),
                          const SizedBox(height: 2),
                          Text(sub.detail, style: AdminText.body12),
                        ],
                      ),
                    ),
                    switch (sub.state) {
                      SubState.trial => const AdminChip('مجاني',
                          bg: AdminColors.successSoft, fg: AdminColors.successStrong),
                      SubState.endingSoon => const AdminChip('قرّب يخلص',
                          bg: AdminColors.warningSoft, fg: AdminColors.warningStrong),
                      SubState.paid => const AdminChip('مدفوع',
                          bg: AdminColors.primarySoft, fg: AdminColors.primaryStrong),
                      SubState.expired => const AdminChip('منتهي',
                          bg: AdminColors.errorSoft, fg: AdminColors.errorStrong),
                    },
                  ],
                ),
              ),
          ],
        ),
      );
}
