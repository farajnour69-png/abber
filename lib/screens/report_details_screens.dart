import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../demo.dart';
import '../models/care_plan_data.dart' show arabicMonths, arabicWeekdays;
import '../models/child_progress.dart';
import '../models/weekly_reports.dart';
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import 'child_mode/feelings_sheets.dart';
import 'child_switcher_sheet.dart';

(Color, Color) _statusColors(String s) => switch (s) {
      'يحتاج إلى تدريب' => (AppColors.warningLightHover, AppColors.warningDark),
      'تقدّم ثابت' || 'قيد التقدّم' => (AppColors.secondaryLight, uiPurple),
      _ => (AppColors.primaryLight, uiTealDark),
    };

Widget _bullets(List<String> items, IconData icon, Color color) => Column(
      children: [
        for (final t in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 10),
                Expanded(child: Text(t, style: const TextStyle(fontSize: 14, height: 1.4, color: uiInk))),
              ],
            ),
          ),
      ],
    );

// ===================================================================
// التقرير الأسبوعي الكامل
// ===================================================================

class WeeklyReportScreen extends StatelessWidget {
  const WeeklyReportScreen({super.key, required this.report, required this.child});
  final WeeklyReport report;
  final ChildProfile child;

  Widget _stat(String value, String label) => Expanded(
        child: AppCard(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
          child: Column(
            children: [
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: uiTeal)),
              const SizedBox(height: 4),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: uiGrey)),
            ],
          ),
        ),
      );

  Widget _section(String title, List<Widget> children) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      );

  /// لون الشعور: المريحة تيل/بنفسجي، المزعجة برتقالي
  (Color, Color) _moodColors(String m) => switch (m) {
        'قلقان' || 'زعلان' || 'معصّب' || 'خايف' => (AppColors.warningLightHover, AppColors.warningDark),
        'رايق' => (AppColors.primaryLight, uiTealDark),
        _ => (AppColors.successLight, AppColors.successDark),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _statusColors(report.status);
    final view = report.therapistView.isEmpty ? report.summary : report.therapistView;
    return AppPage(
      title: 'التقرير العلاجي',
      bottom: SecondaryButton('تحميل التقرير PDF', onTap: () => shareReportPdf(report, child)),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(report.period,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: uiInk)),
                  ),
                  if (report.isNew)
                    AppPill('جديد', bg: AppColors.warningLightHover, fg: AppColors.warningDark)
                  else
                    AppPill(report.status, bg: bg, fg: fg),
                ],
              ),
              const SizedBox(height: 6),
              Text('أعدّته ${report.therapist} · ${child.name}، ${child.age} سنوات',
                  style: const TextStyle(fontSize: 13, color: uiGrey)),
            ],
          ),
        ),
        if (report.lessonsDone + report.activeDays + report.moodLogs > 0)
          Row(
            children: [
              _stat('${report.lessonsDone}', 'دروس مكتملة'),
              const SizedBox(width: 8),
              _stat('${report.activeDays}', 'أيام نشاط'),
              const SizedBox(width: 8),
              _stat('${report.moodLogs}', 'تسجيلات مشاعر'),
            ],
          ),
        _section(report.therapist.startsWith('أ.') ? 'نظرة الأخصائي' : 'نظرة الأخصائية', [
          Text(view, style: const TextStyle(fontSize: 14, height: 1.55, color: uiInk)),
        ]),
        if (report.goals.isNotEmpty)
          _section('التقدّم في الأهداف', [
            for (final (g, v) in report.goals) ...[
              Row(
                children: [
                  Expanded(child: Text(g, style: const TextStyle(fontSize: 14, color: uiInk))),
                  Text('${(v * 100).round()}%',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: uiTeal)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                    value: v, minHeight: 8, backgroundColor: AppColors.neutralLight, color: uiTeal),
              ),
              const SizedBox(height: 12),
            ],
          ])
        else
          _section('أبرز ما في هذا الأسبوع', [_bullets(report.highlights, Icons.star_rounded, AppColors.warning)]),
        if (report.moods.isNotEmpty)
          _section('المشاعر هذا الأسبوع', [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (m, n) in report.moods)
                  AppPill('$m · $n', bg: _moodColors(m).$1, fg: _moodColors(m).$2),
              ],
            ),
          ]),
        _section('توصيات للأسبوع القادم', [_bullets(report.recommendations, Icons.check_rounded, uiTeal)]),
        const InfoNote('هذا ملخّص تقدّم داعم من الأخصائي، وليس تشخيصًا سريريًا.'),
      ],
    );
  }
}

/// "تحميل التقرير PDF": بنبني ملف PDF عربي (نفس خط التطبيق) وبنفتح نافذة
/// المشاركة/الحفظ تبعت النظام.
Future<void> shareReportPdf(WeeklyReport r, ChildProfile child) async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
  final teal = PdfColor.fromInt(AppColors.primary.toARGB32());
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: regular, bold: bold));
  pw.Widget h(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
        child: pw.Text(t, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      );
  doc.addPage(pw.MultiPage(
    textDirection: pw.TextDirection.rtl,
    pageFormat: PdfPageFormat.a4,
    build: (_) => [
      pw.Text('التقرير العلاجي · عبّر', style: pw.TextStyle(fontSize: 11, color: teal)),
      pw.SizedBox(height: 4),
      pw.Text(r.period, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.Text('أعدّته ${r.therapist} · ${child.name}، ${child.age} سنوات'),
      if (r.lessonsDone + r.activeDays + r.moodLogs > 0)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
              'دروس مكتملة: ${r.lessonsDone}    أيام نشاط: ${r.activeDays}    تسجيلات مشاعر: ${r.moodLogs}'),
        ),
      h('نظرة الأخصائية'),
      pw.Text(r.therapistView.isEmpty ? r.summary : r.therapistView),
      if (r.goals.isNotEmpty) ...[
        h('التقدّم في الأهداف'),
        for (final (g, v) in r.goals) pw.Text('• $g: ${(v * 100).round()}%'),
      ],
      if (r.moods.isNotEmpty) ...[
        h('المشاعر هذا الأسبوع'),
        pw.Text([for (final (m, n) in r.moods) '$m ($n)'].join('، ')),
      ],
      h('توصيات للأسبوع القادم'),
      for (final s in r.recommendations) pw.Text('• $s'),
      pw.SizedBox(height: 18),
      pw.Text('هذا ملخّص تقدّم داعم من الأخصائي، وليس تشخيصًا سريريًا.',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
    ],
  ));
  await Printing.sharePdf(bytes: await doc.save(), filename: 'تقرير-${child.firstName}-${r.period}.pdf');
}
// ===================================================================
// سجل تسجيلات المشاعر (من Child Mode)
// ===================================================================

class CheckInHistoryScreen extends StatelessWidget {
  const CheckInHistoryScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    final list = progressOf(child).checkIns.reversed.toList();
    return AppPage(
      title: 'سجل المشاعر',
      gap: 10,
      children: [
        Text('مشاعر ${child.firstName} اليومية من وضع الطفل',
            style: const TextStyle(fontSize: 14, color: uiGrey)),
        if (list.isEmpty)
          EmptyStateCard(
            icon: Icons.emoji_emotions_outlined,
            title: 'لا يوجد سجل مشاعر بعد',
            message: 'سيُسأل ${child.firstName} عن شعوره أول مرة يفتح فيها وضع الطفل كل يوم.',
          ),
        for (final c in list) _tile(c),
        const InfoNote('متابعة المشاعر أداة داعمة للصحة النفسية، وليست تشخيصاً سريرياً. '
            'إذا تكرّر الشعور الصعب نفسه 3 أيام متتالية، يتم تمييزه لتتمكّن أنت والأخصائي من المتابعة بلطف.'),
      ],
    );
  }

  Widget _tile(CheckIn c) {
    final card = feelingCards.firstWhere((f) => f.$1 == c.feeling);
    final (_, emoji, title, sub, bg, _, fg) = card;
    const days = arabicWeekdays;
    const months = arabicMonths;
    final h = c.time.hour % 12 == 0 ? 12 : c.time.hour % 12;
    final when =
        '${days[c.time.weekday - 1]}، ${c.time.day} ${months[c.time.month - 1]} • $h:${c.time.minute.toString().padLeft(2, '0')} ${c.time.hour < 12 ? 'ص' : 'م'}';
    return AppCard(
      border: c.needsAttention ? AppColors.warningLightActive : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
            child: Text(emoji, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(sub, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
                const SizedBox(height: 4),
                Text(when, style: const TextStyle(fontSize: 12, color: uiGrey)),
                if (c.topic != null) ...[
                  const SizedBox(height: 6),
                  AppPill('بخصوص: ${c.topic}', bg: AppPill.neutral.$1, fg: AppPill.neutral.$2),
                ],
                if (c.needsAttention) ...[
                  const SizedBox(height: 6),
                  AppPill('يحتاج انتباهاً', bg: AppPill.warning.$1, fg: AppPill.warning.$2, icon: Icons.favorite_border),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ===================================================================
// تقدّم التعلّم (حروف Child Mode)
// ===================================================================

class LearningProgressScreen extends StatelessWidget {
  const LearningProgressScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    final p = progressOf(child);
    final total = journeyItems.length;
    return AppPage(
      title: 'تقدّم التعلّم',
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('رحلة ${child.firstName} التعليمية',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                  AppPill('المرحلة ${child.stage ?? 1} من 8', bg: AppPill.neutral.$1, fg: AppPill.neutral.$2),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: p.completedLetters / total,
                  minHeight: 8,
                  backgroundColor: AppColors.neutralLight,
                  color: uiTeal,
                ),
              ),
              const SizedBox(height: 8),
              Text('تعلّم ${p.completedLetters} من $total إشارة: الحروف ثم الألوان ثم الأرقام ثم الجمل',
                  style: const TextStyle(fontSize: 13, color: uiGrey)),
              const SizedBox(height: 4),
              // مراجعة بعد كل 3 حروف
              Text('⭐ أكمل ${p.reviewsDone.length} من $reviewCount مراجعات',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: uiPurple)),
            ],
          ),
        ),
        Row(
          children: [
            _stat('⭐', '${p.points}', 'نقطة'),
            const SizedBox(width: 10),
            _stat('🔥', '${p.streak}', streakDaysLabel(p.streak)),
            const SizedBox(width: 10),
            _stat('🎯', '${p.perfectQuizzes}', 'اختبارات كاملة'),
          ],
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // المراحل: الحروف، الألوان، الأرقام، الجمل
              for (final u in JourneyUnit.values) ...[
              if (u != JourneyUnit.letters) const SizedBox(height: 16),
              Text(unitTitle(u), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < total; i++)
                    if (journeyItems[i].unit == u)
                    Semantics(
                      label: '${journeyItems[i].unit == JourneyUnit.letters ? 'حرف ${journeyItems[i].name}' : itemLabel(journeyItems[i])}، ${i < p.completedLetters ? 'تم تعلّمه' : i == p.completedLetters ? 'الحالي' : 'لم يُتعلّم بعد'}',
                      excludeSemantics: true,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 44),
                        height: 44,
                        padding: EdgeInsets.symmetric(horizontal: u == JourneyUnit.sentences ? 12 : 0),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i < p.completedLetters
                              ? uiTeal
                              : i == p.completedLetters
                                  ? AppColors.primaryLight
                                  : AppColors.neutralLight,
                          borderRadius: BorderRadius.circular(12),
                          border: i == p.completedLetters ? Border.all(color: uiTeal, width: 2) : null,
                        ),
                        child: u == JourneyUnit.colors
                            ? Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: Color(journeyItems[i].color),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.neutralLightActive),
                                ),
                              )
                            : Text(journeyItems[i].char,
                            style: TextStyle(
                                fontSize: u == JourneyUnit.sentences ? 14 : 18,
                                fontWeight: FontWeight.w800,
                                color: i < p.completedLetters
                                    ? Colors.white
                                    : i == p.completedLetters
                                        ? uiTealDark
                                        : AppColors.neutral)),
                      ),
                    ),
                ],
              ),
              ],
            ],
          ),
        ),
        const InfoNote(
            'لكل إشارة 3 خطوات في وضع الطفل: تعلّم الإشارة، ثم تجربتها بالكاميرا، ثم اختبار سريع. '
            'وفي الجمل يتعلّم طفلك كل كلمة وحدها، ثم الجملة كاملة.',
            icon: Icons.lightbulb_outline, purple: false),
      ],
    );
  }

  Widget _stat(String emoji, String value, String label) => Expanded(
        child: AppCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 11, color: uiGrey)),
            ],
          ),
        ),
      );
}

// ===================================================================
// أهداف العلاج (من الأخصائي)
// ===================================================================

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    final goals = demoMode && child.therapist != null ? demoGoals : const <TherapyGoal>[];
    return AppPage(
      title: 'أهداف العلاج',
      children: [
        if (goals.isEmpty)
          EmptyStateCard(
            icon: Icons.flag_outlined,
            title: 'لا توجد أهداف بعد',
            message: 'بعد ربط ${child.firstName} بأخصائي، ستظهر هنا الأهداف التي يضعانها معاً.',
          ),
        for (final g in goals) _goal(g),
        if (goals.isNotEmpty) const InfoNote('يضع أخصائيك الأهداف ويحدّثها بعد كل جلسة.'),
      ],
    );
  }

  Widget _goal(TherapyGoal g) {
    final (bg, fg) = _statusColors(g.status);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(g.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              const SizedBox(width: 8),
              AppPill(g.status, bg: bg, fg: fg),
            ],
          ),
          const SizedBox(height: 6),
          Text(g.description, style: const TextStyle(fontSize: 13, height: 1.4, color: uiGrey)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                      value: g.progress, minHeight: 7, backgroundColor: AppColors.neutralLight, color: fg),
                ),
              ),
              const SizedBox(width: 10),
              Text('${(g.progress * 100).round()}%', style: TextStyle(fontWeight: FontWeight.w700, color: fg)),
            ],
          ),
        ],
      ),
    );
  }
}
