import 'package:flutter/material.dart';

import '../../services/admin_directory.dart';
import '../../theme/app_colors.dart';
import 'admin_home.dart' show ARangeToggle;
import 'admin_shell.dart';
import 'admin_ui.dart';

// ===================================================================
// الأدمن 05 – التقارير، 05.1 البرامج، 05.2 ترتيب الأخصائيين،
// 05.3 التقارير الأسبوعية
// ===================================================================

/// البرامج الستة (زي التطبيق)
const adminPrograms = ['نطق ولغة', 'لغة الإشارة', 'تواصل اجتماعي', 'التعلّم المبكر', 'علاج سلوكي', 'علاج وظيفي'];

const _programColors = [aTeal, AppColors.secondary, AppColors.warning, AppColors.success, AppColors.error, AppColors.primaryDark];

/// (البرنامج، عدد الأطفال) الأكتر أول
List<(String, int)> programCounts(AdminDirectory dir) {
  final counts = <String, int>{};
  for (final c in dir.children) {
    final p = c.program.trim().isEmpty ? 'بدون برنامج' : c.program.trim();
    counts[p] = (counts[p] ?? 0) + 1;
  }
  return counts.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
}

/// ترتيب الأخصائيين حسب الجلسات المكتملة بالفترة
List<({AdminUserRowLike t, int sessions, int kids, double? rating})> therapistRanking(AdminDirectory dir, {DateTime? since}) {
  final list = [
    for (final t in dir.therapists)
      (
        t: (uid: t.uid, name: t.name),
        sessions: dir
            .sessionsOfTherapist(t.uid)
            .where((s) => s.completedAt != null && (since == null || s.start.isAfter(since)))
            .length,
        kids: {for (final b in dir.bookingsOfTherapist(t.uid).where((b) => b.active)) '${b.guardianUid}/${b.childName}'}.length,
        rating: dir.therapistInfo[t.uid]?.rating,
      ),
  ]..sort((a, b) => b.sessions != a.sessions ? b.sessions.compareTo(a.sessions) : b.kids.compareTo(a.kids));
  return list;
}

typedef AdminUserRowLike = ({String uid, String name});

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key, required this.ctx});
  final AdminContext ctx;
  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  int _days = 30;

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final dir = widget.ctx.dir;
    if (dir == null) return const APage(title: 'التقارير', children: [AStateView.loading()]);
    final now = DateTime.now();
    final since = now.subtract(Duration(days: _days));
    final sessions = dir.sessions.where((s) => s.start.isAfter(since) && !s.upcoming).toList();
    final done = sessions.where((s) => s.completedAt != null).length;
    final attendance = sessions.isEmpty ? null : (done * 100 / sessions.length).round();
    final reports = dir.reports.where((r) => r.sentAt != null && r.sentAt!.isAfter(since)).toList();
    final progress = [for (final r in reports) ?r.progress];
    final avgProgress = progress.isEmpty ? null : (progress.reduce((a, b) => a + b) / progress.length).round();
    final programs = programCounts(dir);
    final ranking = therapistRanking(dir, since: since);

    return APage(
      title: 'التقارير',
      children: [
        Row(children: [
          Expanded(child: Text('أداء المنصة · ${aMonths[now.month - 1]} ${now.year}', style: aTitle)),
          ARangeToggle(days: _days, onChanged: (d) => setState(() => _days = d)),
        ]),
        if (!dir.sessionsLoaded || !dir.reportsLoaded)
          const ANote('أرقام الجلسات والتقارير بتظهر بعد نشر قواعد Firestore الجديدة.', tone: ATone.warning),
        APair(
          AStat(icon: Icons.event_available_outlined, value: '$done', label: 'جلسات مكتملة',
              tint: AppColors.primaryLight, fg: aTeal),
          AStat(icon: Icons.trending_up_rounded, value: avgProgress == null ? '—' : '$avgProgress%', label: 'متوسط تقدّم الأطفال',
              tint: AppColors.secondaryLight, fg: AppColors.secondary),
        ),
        APair(
          AStat(icon: Icons.description_outlined, value: '${reports.length}', label: 'تقارير أسبوعية مرسلة',
              tint: AppColors.warningLight, fg: AppColors.warningDarker),
          AStat(icon: Icons.verified_outlined, value: attendance == null ? '—' : '$attendance%', label: 'نسبة حضور الجلسات',
              tint: AppColors.successLight, fg: AppColors.successDark),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('الجلسات', style: aTitle),
            Text(_days == 7 ? 'مكتملة وفائتة لكل يوم خلال آخر 7 أيام' : 'مكتملة وفائتة لكل أسبوع خلال آخر 30 يوم', style: aSmall),
            const SizedBox(height: 12),
            _SessionsChart(sessions: sessions, days: _days),
            const SizedBox(height: 8),
            Row(children: [
              _dot(aTeal, 'مكتملة'),
              const SizedBox(width: 16),
              _dot(AppColors.error, 'فائتة'),
            ]),
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ASectionHeader('البرامج الأكثر طلبًا',
                trailing: ALink('عرض الكل', onTap: () => _open(AdminProgramsScreen(ctx: widget.ctx)))),
            if (programs.isEmpty) const AStateView.empty('لسا ما في أطفال'),
            for (var i = 0; i < programs.length && i < 3; i++)
              _ProgramBar(name: programs[i].$1, count: programs[i].$2, total: dir.children.length, color: _programColors[i % 6]),
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ASectionHeader('الأخصائيين الأكثر نشاطًا',
                trailing: ALink('عرض الكل', onTap: () => _open(AdminRankingScreen(ctx: widget.ctx, days: _days)))),
            if (ranking.isEmpty) const AStateView.empty('لسا ما في أخصائيين'),
            ADivided([for (final r in ranking.take(4)) _rankRow(r)]),
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ASectionHeader('آخر التقارير الأسبوعية',
                trailing: ALink('عرض الكل', onTap: () => _open(AdminWeeklyReportsScreen(ctx: widget.ctx)))),
            if (dir.reports.isEmpty) const AStateView.empty('لسا ما انبعتت تقارير'),
            ADivided([for (final r in dir.reports.take(4)) _ReportRow(r)]),
          ]),
        ),
      ],
    );
  }

  Widget _dot(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(fontSize: 12, color: AppColors.neutralDarkActive)),
      ]);
}

Widget _rankRow(({AdminUserRowLike t, int sessions, int kids, double? rating}) r, {int? rank}) => ARow(
      leading: Row(mainAxisSize: MainAxisSize.min, children: [
        if (rank != null) ...[
          SizedBox(width: 22, child: Text('$rank', style: aTitle, textAlign: TextAlign.center)),
          const SizedBox(width: 6),
        ],
        ALetter(r.t.name, size: 40),
      ]),
      title: r.t.name,
      subtitle: [aChildren(r.kids), if (r.rating != null) 'تقييم ${r.rating!.toStringAsFixed(1)}'].join(' · '),
      trailing: Text('${r.sessions} جلسة', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: aTealDark)),
    );

class _ProgramBar extends StatelessWidget {
  const _ProgramBar({required this.name, required this.count, required this.total, required this.color});
  final String name;
  final int count, total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : (count * 100 / total).round();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text(name, style: aBody)),
          Text('${aChildren(count).replaceAll('أطفال', 'طفل')} · $pct%', style: aSmall),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : count / total,
            minHeight: 6,
            color: color,
            backgroundColor: AppColors.neutralLight,
          ),
        ),
      ]),
    );
  }
}

class _SessionsChart extends StatelessWidget {
  const _SessionsChart({required this.sessions, required this.days});
  final List<AdminSession> sessions;
  final int days;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    final buckets = <({String label, DateTime from, DateTime to})>[
      if (days == 7)
        for (var i = 6; i >= 0; i--)
          (
            label: ['إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'][today.subtract(Duration(days: i + 1)).weekday - 1],
            from: today.subtract(Duration(days: i + 1)),
            to: today.subtract(Duration(days: i)),
          )
      else
        for (var w = 3; w >= 0; w--)
          (
            label: 'الأسبوع ${4 - w}',
            from: w == 3 ? today.subtract(const Duration(days: 30)) : today.subtract(Duration(days: (w + 1) * 7)),
            to: today.subtract(Duration(days: w * 7)),
          ),
    ];
    final data = [
      for (final b in buckets)
        () {
          final inB = sessions.where((s) => !s.start.isBefore(b.from) && s.start.isBefore(b.to));
          return (label: b.label, done: inB.where((s) => s.completedAt != null).length, missed: inB.where((s) => s.missed).length);
        }(),
    ];
    final maxV = data.fold<int>(1, (m, d) => d.done + d.missed > m ? d.done + d.missed : m);
    return Semantics(
      label: 'رسم الجلسات: ${[for (final d in data) '${d.label} ${d.done} مكتملة و${d.missed} فائتة'].join('، ')}',
      excludeSemantics: true,
      child: SizedBox(
        height: 150,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final d in data)
            Expanded(
              child: Column(children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, box) => Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      if (d.missed > 0)
                        Container(
                          width: 28,
                          height: box.maxHeight * d.missed / maxV,
                          decoration: const BoxDecoration(
                              color: AppColors.error, borderRadius: BorderRadius.vertical(top: Radius.circular(4))),
                        ),
                      Container(
                        width: 28,
                        // خط رفيع بس لما ما في ولا جلسة (عشان ما يطلع برّا العمود)
                        height: d.done == 0 && d.missed == 0 ? 2 : box.maxHeight * d.done / maxV,
                        decoration: BoxDecoration(
                          color: aTeal,
                          borderRadius: d.missed > 0 ? null : const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(child: Text(d.label, style: const TextStyle(fontSize: 10, color: aMuted))),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow(this.r);
  final AdminWeeklyReport r;
  @override
  Widget build(BuildContext context) => ARow(
        leading: const ATile(Icons.description_outlined, tint: AppColors.secondaryLight, fg: AppColors.secondary, size: 36),
        title: 'تقرير أسبوعي: ${r.child}',
        subtitle: [r.therapist, if (r.progress != null) 'التقدّم ${r.progress}%'].where((s) => s.isNotEmpty).join(' · '),
        trailing: Text(aAgo(r.sentAt), style: const TextStyle(fontSize: 11, color: aMuted)),
      );
}

// ----- 05.1 البرامج -----

class AdminProgramsScreen extends StatelessWidget {
  const AdminProgramsScreen({super.key, required this.ctx});
  final AdminContext ctx;
  @override
  Widget build(BuildContext context) {
    final dir = ctx.dir!;
    final counts = {for (final p in programCounts(dir)) p.$1: p.$2};
    // البرامج الستة دايمًا (حتى اللي ما فيها أطفال)، وبعدها أي برنامج تاني
    final all = [
      for (final p in adminPrograms) (p, counts[p] ?? 0),
      for (final e in counts.entries)
        if (!adminPrograms.contains(e.key)) (e.key, e.value),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return APage(
      title: 'البرامج',
      children: [
        Text('توزيع ${aChildren(dir.children.length)} على البرامج', style: aSmall),
        ACard(
          child: Column(children: [
            for (var i = 0; i < all.length; i++)
              _ProgramBar(name: all[i].$1, count: all[i].$2, total: dir.children.length, color: _programColors[i % 6]),
          ]),
        ),
      ],
    );
  }
}

// ----- 05.2 ترتيب الأخصائيين -----

class AdminRankingScreen extends StatelessWidget {
  const AdminRankingScreen({super.key, required this.ctx, required this.days});
  final AdminContext ctx;
  final int days;
  @override
  Widget build(BuildContext context) {
    final ranking = therapistRanking(ctx.dir!, since: DateTime.now().subtract(Duration(days: days)));
    return APage(
      title: 'ترتيب الأخصائيين',
      children: [
        Text('حسب الجلسات المكتملة بآخر $days يوم', style: aSmall),
        ACard(
          child: ranking.isEmpty
              ? const AStateView.empty('لسا ما في أخصائيين')
              : ADivided([for (var i = 0; i < ranking.length; i++) _rankRow(ranking[i], rank: i + 1)]),
        ),
      ],
    );
  }
}

// ----- 05.3 التقارير الأسبوعية -----

class AdminWeeklyReportsScreen extends StatelessWidget {
  const AdminWeeklyReportsScreen({super.key, required this.ctx});
  final AdminContext ctx;
  @override
  Widget build(BuildContext context) {
    final dir = ctx.dir!;
    final now = DateTime.now();
    final month = dir.reports.where((r) => r.sentAt != null && r.sentAt!.year == now.year && r.sentAt!.month == now.month).length;
    final week = dir.reports.where((r) => r.sentAt != null && now.difference(r.sentAt!).inDays < 7).toList();
    // أطفال عندهم أخصائي وما وصلهم تقرير هالأسبوع
    final active = dir.bookings.where((b) => b.state == BookingState.paid).toList();
    final missing = active.where((b) => !week.any((r) => r.bookingId == b.id)).length;
    final byWeek = <String, List<AdminWeeklyReport>>{};
    for (final r in dir.reports) {
      final d = r.sentAt;
      final key = d == null
          ? 'بدون تاريخ'
          : () {
              final start = DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday % 7));
              return 'أسبوع ${start.day} ${aMonths[start.month - 1]}';
            }();
      byWeek.putIfAbsent(key, () => []).add(r);
    }
    return APage(
      title: 'التقارير الأسبوعية',
      children: [
        if (missing > 0)
          ANote('$missing ${missing == 1 ? 'طفل' : 'أطفال'} عندهم أخصائي وما وصلهم تقرير هالأسبوع.', tone: ATone.warning),
        APair(
          AStat(icon: Icons.description_outlined, value: '$month', label: 'تقارير هالشهر',
              tint: AppColors.secondaryLight, fg: AppColors.secondary),
          AStat(icon: Icons.event_note_outlined, value: '${week.length}', label: 'تقارير هالأسبوع',
              tint: AppColors.primaryLight, fg: aTeal),
        ),
        if (dir.reports.isEmpty)
          AStateView.empty(dir.reportsLoaded ? 'لسا ما انبعتت تقارير' : 'التقارير بتظهر بعد نشر قواعد Firestore الجديدة'),
        for (final e in byWeek.entries)
          ACard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.key, style: aTitle),
              ADivided([for (final r in e.value) _ReportRow(r)]),
            ]),
          ),
      ],
    );
  }
}
