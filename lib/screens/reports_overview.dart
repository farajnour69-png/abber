import 'report_details_screens.dart';
import 'care_plan_screens.dart';
import '../demo.dart';
import 'package:flutter/material.dart';
import '../models/child_progress.dart';
import '../theme/app_colors.dart';
import '../widgets/abber_button.dart';
import '../widgets/app_ui.dart' show ArrowLink;
import 'child_switcher_sheet.dart';

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _purple = AppColors.secondary;
const _amber = AppColors.warningDark;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _border = AppColors.neutralLightActive;

/// تبويب Overview داخل شاشة Reports
class ReportsOverview extends StatelessWidget {
  const ReportsOverview({super.key, this.onViewWeeklyReport});
  final VoidCallback? onViewWeeklyReport;


  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // حساب حقيقي: بس الأقسام اللي بتيجي من بيانات الطفل الحقيقية
        // (خطة العلاج والأهداف وملاحظة الأخصائي بتيجي من الأخصائي لاحقاً)
        // TODO: من Firestore (خطة وأهداف وملاحظات الأخصائي المربوط)
        // خطة العلاج والأهداف وملاحظة الأخصائي بس لطفل مربوط بأخصائي
        if (!(demoMode && currentChild.therapist != null)) ...[
          _learningJourney(context),
          const SizedBox(height: 14),
          _checkIns(context),
        ] else ...[
        _carePlan(context),
        const SizedBox(height: 18),
        const _Title('هذا الأسبوع'),
        const SizedBox(height: 10),
        const Row(
          children: [
            _WeekStat(
              icon: Icons.check,
              value: '4 من 4',
              label: 'مكتملة',
              bg: AppColors.warningLightHover,
              border: AppColors.warningLightActive,
              fg: _amber,
            ),
            SizedBox(width: 10),
            _WeekStat(
              icon: Icons.calendar_today_outlined,
              value: '3 أيام',
              label: 'نشاط',
              bg: AppColors.primaryLight,
              border: AppColors.primaryLightActive,
              fg: _tealDark,
            ),
            SizedBox(width: 10),
            _WeekStat(
              icon: Icons.sign_language,
              value: '2',
              label: 'تعلّم',
              bg: AppColors.secondaryLight,
              border: AppColors.secondaryLightActive,
              fg: _purple,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _learningJourney(context),
        const SizedBox(height: 18),
        const _Title('أهداف العلاج'),
        const SizedBox(height: 10),
        _goals(context),
        const SizedBox(height: 14),
        _checkIns(context),
        const SizedBox(height: 14),
        _therapistNote(),
        ],
      ],
    );
  }

  // ===== تقدّم خطة العلاج =====
  Widget _carePlan(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('تقدّم خطة الرعاية',
              style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w600,
                  color: _teal)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Text('التواصل والتعبير عن المشاعر',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: _ink)),
              ),
              const SizedBox(width: 8),
              _pill('قيد التقدّم', AppColors.primaryLight, _tealDark),
            ],
          ),
          const SizedBox(height: 12),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('48%',
                  style: TextStyle(
                      fontSize: 34, fontWeight: FontWeight.w800, color: _ink)),
              Spacer(),
              Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('المرحلة 2 من 4',
                    style: TextStyle(fontSize: 13, color: _grey)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const _Bar(0.48, _teal),
          const Divider(height: 28, color: _border),
          // النص فوق والزر تحته بعرض كامل (ما بيضيق عالشاشات الصغيرة)
          const Text('المراجعة القادمة: 19 تشرين الأول 2026',
              style: TextStyle(fontSize: 13, color: _grey)),
          const SizedBox(height: 12),
          _wideButton('عرض خطة الرعاية',
              () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const MyPlanScreen()))),
        ],
      ),
    );
  }

  // ===== رحلة التعلّم =====
  Widget _learningJourney(BuildContext context) {
    // من تقدّم الطفل الحقيقي بـ Child Mode
    final child = currentChild;
    final progress = progressOf(child);
    final lettersPct =
        (progress.completedLetters * 100 / journeyItems.length).round();
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.auto_stories_outlined,
                    size: AppSpacing.icon, color: _teal),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('رحلة التعلّم',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
              _pill('المرحلة ${demoMode ? 4 : child.stage ?? 1} من 8',
                  AppColors.neutralLight, _grey),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('الحروف والأساسيات',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Text('$lettersPct%',
                  style: const TextStyle(
                      color: _teal, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),
          _Bar(lettersPct / 100, _teal),
          const SizedBox(height: 8),
          Text(
              'تعلّم ${child.firstName} ${progress.completedLetters} من ${journeyItems.length} إشارة في وضع الطفل.',
              style: const TextStyle(fontSize: 12, color: _grey)),
          const SizedBox(height: 12),
          _wideButton('عرض تقدّم التعلّم ↖',
              () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => LearningProgressScreen(child: currentChild)))),
        ],
      ),
    );
  }

  // ===== أهداف العلاج =====
  Widget _goals(BuildContext context) {
    return _Card(
      child: Column(
        children: [
          const _Goal('استخدام الإشارات اليومية باستقلالية', 'في تحسّن', 0.60,
              _teal, AppColors.primaryLight, _tealDark),
          const _Goal('التعرّف على المشاعر والتعبير عنها', 'قيد التقدّم', 0.45,
              _purple, AppColors.secondaryLight, _purple),
          const _Goal('طلب المساعدة بثقة', 'يحتاج إلى تدريب', 0.35,
              AppColors.warning, AppColors.warningLightHover, _amber),
          TextButton(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => GoalsScreen(child: currentChild))),
            child: const ArrowLink('عرض كل الأهداف',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ===== تسجيلات المشاعر =====
  Widget _checkIns(BuildContext context) {
    // من تسجيلات الطفل الحقيقية بـ Child Mode (null = يوم بدون تسجيل)
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final child = currentChild;
    final week = progressOf(child).thisWeek();
    final moods = <bool?>[
      for (final c in week)
        c == null ? null : !negativeFeelings.contains(c.feeling),
    ];
    final count = week.whereType<CheckIn>().length;
    final hard = week.whereType<CheckIn>().where((c) => negativeFeelings.contains(c.feeling)).length;
    final attention = week.any((c) => c?.needsAttention ?? false);
    final summary = count == 0
        ? 'لا توجد متابعة للمشاعر هذا الأسبوع بعد.'
        : attention
            ? 'اختار ${child.firstName} الشعور الصعب نفسه 3 أيام متتالية. قد يفيد الحديث معاً أو مع الأخصائي.'
            : hard == 0
                ? 'شعر ${child.firstName} غالباً بالهدوء والسعادة هذا الأسبوع.'
                : 'شعر ${child.firstName} غالباً بالهدوء والسعادة، مع ${hard == 1 ? 'مرة واحدة' : '$hard مرات'} بمشاعر أصعب.';

    return _Card(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_emotions, color: _purple, size: AppSpacing.icon),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('متابعة المشاعر',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
              _pill(count == 1 ? 'مرة واحدة هذا الأسبوع' : '$count مرات هذا الأسبوع',
                  AppColors.secondaryLight, _purple),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final mood = moods[i];
              final (bg, fg, icon) = switch (mood) {
                true => (AppColors.primaryLight, _teal,
                    Icons.sentiment_satisfied_alt),
                false => (AppColors.warningLightHover, _amber,
                    Icons.sentiment_dissatisfied),
                null => (AppColors.neutralLight, AppColors.neutral,
                    Icons.remove),
              };
              return Column(
                children: [
                  Text(days[i],
                      style: const TextStyle(fontSize: 12, color: _grey)),
                  const SizedBox(height: 6),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: fg.withValues(alpha: 0.3)),
                    ),
                    child: Icon(icon, color: fg, size: AppSpacing.icon),
                  ),
                ],
              );
            }),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.neutralLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 16, color: _teal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(summary, style: const TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _wideButton('عرض سجل المشاعر',
              () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => CheckInHistoryScreen(child: currentChild)))),
          const SizedBox(height: 10),
          const Text(
            'هذا ملخّص داعم للصحة النفسية، وليس تشخيصاً سريرياً.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: _grey),
          ),
        ],
      ),
    );
  }

  // ===== ملاحظة الأخصائي =====
  Widget _therapistNote() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryLightActive),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.surface,
                child: Icon(Icons.person, color: _teal),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(currentChild.therapist ?? '',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    const Text('آخر تحديث 27 أيلول 2026',
                        style: TextStyle(fontSize: 12, color: _grey)),
                  ],
                ),
              ),
              const Icon(Icons.verified_outlined, color: _teal),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '«يُظهر ${currentChild.firstName} ثقة أكبر عند استخدام الإشارات في الروتين اليومي.»',
            style: const TextStyle(
                fontSize: 14, fontStyle: FontStyle.italic, height: 1.4),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onViewWeeklyReport,
            child: const ArrowLink('عرض التقرير الأسبوعي',
                style: TextStyle(color: _teal, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ===== أزرار وشارات صغيرة =====
  static Widget _pill(String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
      );

  // نفس الزر الثانوي الموحّد
  static Widget _wideButton(String text, VoidCallback onTap) =>
      AbberButton.secondary(text, onTap: onTap, size: AbberButtonSize.medium);
}

// ===== ويدجتس =====

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
        ),
        child: child,
      );
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 16, fontWeight: FontWeight.w700, color: _ink));
}

class _Bar extends StatelessWidget {
  const _Bar(this.value, this.color);
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: value,
          minHeight: 7,
          backgroundColor: color.withValues(alpha: 0.12),
          color: color,
        ),
      );
}

class _WeekStat extends StatelessWidget {
  const _WeekStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.bg,
    required this.border,
    required this.fg,
  });

  final IconData icon;
  final String value, label;
  final Color bg, border, fg;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: fg.withValues(alpha: 0.15),
                child: Icon(icon, size: 16, color: fg),
              ),
              const SizedBox(height: 8),
              Text(value,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
              Text(label, style: TextStyle(fontSize: 12, color: fg)),
            ],
          ),
        ),
      );
}

class _Goal extends StatelessWidget {
  const _Goal(this.title, this.status, this.value, this.barColor,
      this.pillBg, this.pillFg);

  final String title, status;
  final double value;
  final Color barColor, pillBg, pillFg;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(status,
                      style: TextStyle(fontSize: 11, color: pillFg)),
                ),
                const SizedBox(width: 8),
                Text('${(value * 100).round()}%',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: pillFg)),
              ],
            ),
            const SizedBox(height: 8),
            _Bar(value, barColor),
          ],
        ),
      );
}
