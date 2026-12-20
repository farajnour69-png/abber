import '../models/therapist.dart' show therapistByName;
import '../models/weekly_reports.dart';
import 'report_details_screens.dart';
import '../demo.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/abber_button.dart';
import '../widgets/screen_header.dart';
import '../widgets/child_avatar.dart';
import '../widgets/no_child_state.dart';
import 'child_switcher_sheet.dart';
import 'reports_overview.dart';

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _border = AppColors.neutralLightActive;

/// "الأخصائية" أو "الأخصائي" حسب أخصائي الطفل
String _therapistWord(ChildProfile c) =>
    therapistByName(c.therapist)?.gender == 'ذكر' ? 'الأخصائي' : 'الأخصائية';

/// تاب Reports: تقارير تقدّم الطفل
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _segment = 1; // 0 = Overview, 1 = Weekly Reports
  String _month = 'أيلول 2026';


  @override
  Widget build(BuildContext context) {
    // ارتفاع البوتم ناف (MainShell بيمدّ المحتوى وراه)
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Column(
      children: [
        // العنوان بالنص وعلى بعد 66 من أعلى الشاشة (ثابت فوق، والمحتوى بيتسكرول تحته)
        const ScreenHeader(
          title: 'التقارير',
          showBack: false,
          titleStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textDark),
        ),
        Expanded(
      child: ListenableBuilder(
        listenable: childrenListenable,
        builder: (context, _) => !hasChildren
            // ما في أطفال لسا: ما في تقارير
            ? ListView(
                padding: EdgeInsets.fromLTRB(
                    AppSpacing.screen, 10, AppSpacing.screen, 24 + bottomInset),
                children: const [
                  NoChildState(
                    title: 'لا توجد تقارير بعد',
                    message:
                        'أضف طفلاً لترى تقاريره الأسبوعية وتقدّمه في التعلّم ومتابعة مشاعره.',
                  ),
                ],
              )
            : ListView(
        padding: EdgeInsets.fromLTRB(AppSpacing.screen, 10, AppSpacing.screen, 24 + bottomInset),
        children: [
          _childHeader(),
          const SizedBox(height: 18),
          _segmented(),
          const SizedBox(height: 14),
          if (_segment == 1)
            ...(demoMode && currentChild.therapist != null ? _weekly() : [_noReportsYet()])
          else
            ReportsOverview(
              onViewWeeklyReport: () => setState(() => _segment = 1),
            ),
        ],
      ),
      ),
    ),
      ],
    );
  }

  // الطفل المختار من نافذة Switch
  Widget _childHeader() {
    return ValueListenableBuilder<int>(
      valueListenable: currentChildIndex,
      builder: (context, _, _) => _childHeaderFor(currentChild),
    );
  }

  Widget _childHeaderFor(ChildProfile child) {
    return _Card(
      child: Row(
        children: [
          ChildAvatar(radius: 24, name: child.name, photo: child.photo),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Flexible عشان الاسم ينقص بـ ... عالشاشات الضيقة
                    Flexible(
                      child: Text(child.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('${child.age} سنوات',
                          style: const TextStyle(fontSize: 11, color: _tealDark)),
                    ),
                  ],
                ),
                Text(
                    child.therapist == null
                        ? 'لا يوجد أخصائي بعد'
                        : '${_therapistWord(child)}: ${child.therapist}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _grey)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          AbberButton.secondary('تبديل',
              onTap: () => showChildSwitcherSheet(context),
              icon: Icons.keyboard_arrow_down,
              iconAfter: true,
              size: AbberButtonSize.small,
              expand: false),
        ],
      ),
    );
  }

  Widget _segmented() {
    Widget seg(int i, String text) => Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _segment = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _segment == i ? _teal : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(text,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _segment == i ? Colors.white : _grey)),
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [seg(0, 'نظرة عامة'), seg(1, 'التقارير الأسبوعية')]),
    );
  }

  /// حساب حقيقي: التقارير الأسبوعية بتيجي من الأخصائي
  // TODO: من Firestore (تقارير الأخصائي المربوط)
  Widget _noReportsYet() => _Card(
        child: Column(
          children: [
            const Icon(Icons.description_outlined, size: 40, color: _teal),
            const SizedBox(height: 10),
            const Text('لا توجد تقارير أسبوعية بعد',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
            const SizedBox(height: 6),
            Text(
                'بعد ربط ${currentChild.firstName} بأخصائي، سيظهر هنا تقرير تقدّم أسبوعي كل يوم إثنين.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, height: 1.45, color: _grey)),
          ],
        ),
      );

  List<Widget> _weekly() => [
        // معلومة
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primaryLightHover),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.surface,
                child: Icon(Icons.calendar_month_outlined,
                    size: AppSpacing.icon, color: _teal),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                    _therapistWord(currentChild) == 'الأخصائية'
                        ? 'تشارك أخصائية ${currentChild.firstName} تقرير تقدّم أسبوعيًا جديدًا كل يوم اثنين.'
                        : 'يشارك أخصائي ${currentChild.firstName} تقرير تقدّم أسبوعيًا جديدًا كل يوم اثنين.',
                    style: const TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _latestReport(),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(
              child: Text('التقارير السابقة',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _border),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _month,
                  // isDense عشان القائمة ما تاخد عرض زايد وتعمل overflow
                  isDense: true,
                  style: const TextStyle(fontSize: 13, color: _ink),
                  icon: const Icon(Icons.keyboard_arrow_down, size: AppSpacing.icon),
                  items: const ['أيلول 2026', 'آب 2026']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setState(() => _month = v!),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final r in weeklyReports.value.skip(1)) ...[
          _PreviousReport(
            date: r.period,
            status: r.status,
            note: r.summary,
            onTap: () => _openReport(r),
          ),
          const SizedBox(height: 12),
        ],
      ];

  void _openReport(WeeklyReport r) => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => WeeklyReportScreen(report: r, child: currentChild)),
      );

  Widget _latestReport() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('أحدث تقرير',
                  style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w600,
                      color: _teal)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.warningLightHover,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('جديد',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.warningDark)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(weeklyReports.value.first.period,
              style: const TextStyle(
                  fontSize: 21, fontWeight: FontWeight.w700, color: _ink)),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text('${_therapistWord(currentChild)}: ${weeklyReports.value.first.therapist}',
                    style: const TextStyle(fontSize: 13, color: _grey)),
              ),
              _StatusPill(weeklyReports.value.first.status, withIcon: true),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.neutralLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: Text(
              '“${weeklyReports.value.first.summary}”',
              style: const TextStyle(fontSize: 15, height: 1.5),
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              _Metric('التواصل', 'في تحسّن', AppColors.primaryLight, _tealDark),
              SizedBox(width: 8),
              _Metric('الثقة', 'تتعزّز', AppColors.secondaryLight, AppColors.secondary),
              SizedBox(width: 8),
              _Metric('الأنشطة', '4 من 4 مكتملة', AppColors.warningLightHover, AppColors.warningDark),
            ],
          ),
          const SizedBox(height: 12),
          AbberButton('عرض التقرير العلاجي الكامل',
              icon: Icons.description_outlined,
              size: AbberButtonSize.medium,
              onTap: () => _openReport(weeklyReports.value.first)),
        ],
      ),
    );
  }

}

// ===== ويدجتس =====

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
        ),
        child: child,
      );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.bg, this.fg);
  final String label, value;
  final Color bg, fg;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: fg)),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.status, {this.withIcon = false});
  final String status;
  final bool withIcon;

  @override
  Widget build(BuildContext context) {
    final needs = status == 'يحتاج إلى تدريب';
    final bg = needs ? AppColors.warningLightHover : AppColors.primaryLight;
    final fg = needs ? AppColors.warningDark : _tealDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (withIcon) ...[
            Icon(Icons.check_circle_outline, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(status,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }
}

class _PreviousReport extends StatelessWidget {
  const _PreviousReport(
      {required this.date, required this.status, required this.note, required this.onTap});
  final String date, status, note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: _Card(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(date,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                        _StatusPill(status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(note,
                        style: const TextStyle(fontSize: 13, color: _grey)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.check_circle_outline,
                            size: 14, color: _teal),
                        const SizedBox(width: 4),
                        Text('${currentChild.therapist ?? 'الأخصائي'} • تمت المراجعة',
                            style: const TextStyle(fontSize: 12, color: _grey)),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: _grey),
            ],
          ),
        ),
      );
}
