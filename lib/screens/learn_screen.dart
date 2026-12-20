import 'package:flutter/material.dart';
import '../models/child_progress.dart' show streakDaysLabel;
import '../models/guardian_course.dart';
import '../models/sign_clips.dart' show atfalunaName;
import '../widgets/sign_clip_player.dart' show SignEpisodePlayer;
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import '../widgets/screen_header.dart';
import 'child_switcher_sheet.dart' show currentChildIndex, childrenChanged;
import 'lesson_player_screen.dart';

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _border = AppColors.neutralLightActive;
const _purple = AppColors.secondary;
const _purpleDark = AppColors.secondaryDark;

bool _isTop(BuildContext context) => ModalRoute.of(context)?.isCurrent ?? true;

void _openLesson(BuildContext context, int module, int lesson) {
  if (!_isTop(context)) return;
  Navigator.push(context, MaterialPageRoute(builder: (_) => LessonPlayerScreen(module: module, lesson: lesson)));
}

void _openUnit(BuildContext context, int module) {
  if (!_isTop(context)) return;
  Navigator.push(context, MaterialPageRoute(builder: (_) => UnitDetailsScreen(module: module)));
}

/// أول درس مش مخلّص بالوحدة (أو الأول للمراجعة)
int _firstOpen(int module) {
  final i = guardianCourse[module].lessons.indexWhere((l) => !learnedLessons.value.contains(l.id));
  return i < 0 ? 0 : i;
}

/// "5 دروس • تقييم واحد"
String _unitMeta(CourseModule m) =>
    m.hasAssessment ? '${episodesCount(m.lessons.length)} • تقييم واحد' : episodesCount(m.lessons.length);

// ===================================================================
// تاب تعلّم: كورس لغة الإشارة لولي الأمر
// ===================================================================

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // ارتفاع البوتم ناف (MainShell بيمدّ المحتوى وراه)
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Column(
      children: [
        const ScreenHeader(
          title: 'تعلّم',
          showBack: false,
          titleStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textDark),
        ),
        Expanded(
          child: ListenableBuilder(
            // تبديل الطفل أو تعديل صفه ← "دروس الصف" بتتحدّث فورًا
            listenable: Listenable.merge([learnedLessons, passedAssessments, currentChildIndex, childrenChanged]),
            builder: (context, _) => ListView(
              padding: EdgeInsets.fromLTRB(AppSpacing.screen, 20, AppSpacing.screen, 24 + bottomInset),
              children: [
                const Text('تعلّم لغة الإشارة', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 4),
                const Text('كورسات بلغة الإشارة الفلسطينية من جمعية أطفالنا للصم وقناة تواصل.',
                    style: TextStyle(fontSize: 14, color: _grey)),
                const SizedBox(height: 16),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Chip('حلقات فيديو', _teal),
                    _Chip('لغة الإشارة الفلسطينية', _purple),
                    _Chip('توعية للأهل', AppColors.warning),
                  ],
                ),
                const SizedBox(height: 16),
                _overallProgress(),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('الكورسات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    Text('${guardianCourse.length} وحدات', style: const TextStyle(fontSize: 13, color: _grey)),
                  ],
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < guardianCourse.length; i++) ...[
                  _ModuleCard(index: i),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 4),
                _TipCard('تدرّب على إشارة واحدة في كل مرة خلال الروتين اليومي مع طفلك.'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _overallProgress() {
    final done = courseDone, total = courseTotal;
    final streak = guardianStreak;
    return _Card(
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
                    const _Label('مبتدئ', AppColors.primaryLight, _tealDark),
                    const SizedBox(height: 8),
                    const Text('لغة الإشارة لأولياء الأمور', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${(done * 100 / total).round()}%',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _teal)),
                  const Text('مكتمل', style: TextStyle(fontSize: 10, color: _grey)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Bar(done / total),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text('اكتمل $done من ${episodesCount(total)}', style: const TextStyle(fontSize: 13, color: _grey)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.warningLightActive),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.bolt, size: 16, color: AppColors.warning),
                    const SizedBox(width: 4),
                    Text(streak == 0 ? 'ابدأ سلسلة التعلّم اليوم' : '$streak ${streakDaysLabel(streak)} من التعلّم',
                        style: const TextStyle(fontSize: 12, color: AppColors.warningDark)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ===== بطاقة الوحدة =====

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    final module = guardianCourse[index];
    final state = moduleState(index);
    final done = moduleDone(index);
    final total = module.lessons.length;
    final locked = state == ModuleState.locked;
    final current = state == ModuleState.inProgress;

    final (label, labelBg, labelFg) = switch (state) {
      ModuleState.completed => ('مكتمل', AppColors.primaryLight, _tealDark),
      ModuleState.inProgress => ('قيد التقدّم', AppColors.primaryLight, _tealDark),
      ModuleState.available => ('متاح', AppColors.secondaryLight, _purpleDark),
      ModuleState.locked => ('مقفلة', AppColors.neutralLight, _grey),
    };
    final (icon, iconBg, iconFg) = switch (state) {
      ModuleState.completed => (module.icon, AppColors.primaryLight, _teal),
      ModuleState.inProgress => (Icons.play_arrow_outlined, AppColors.primaryLight, _teal),
      ModuleState.available => (module.icon, AppColors.secondaryLight, _purple),
      ModuleState.locked => (Icons.lock_outline, AppColors.neutralLight, _grey),
    };

    return Semantics(
      label: '${module.title}, $label',
      button: !locked,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: locked ? null : () => _openUnit(context, index),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: current ? AppColors.primaryLightActive : _border, width: current ? 1.5 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
                      child: Icon(icon, color: iconFg),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(module.title,
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: locked ? _grey : _ink)),
                              ),
                              _Label(label, labelBg, labelFg),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(locked ? _unitMeta(module) : module.subtitle,
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: _grey)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (state == ModuleState.completed || current) ...[
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_unitMeta(module), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      Text(done == total ? '100%' : '${(done * 100 / total).round()}% مكتمل',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _Bar(done / total),
                  const SizedBox(height: 14),
                  state == ModuleState.completed
                      ? _OutlineButton('مراجعة الوحدة', Icons.replay, () => _openUnit(context, index))
                      : _FilledButton('تابع المشاهدة', () => _openLesson(context, index, _firstOpen(index))),
                ] else if (state == ModuleState.available) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.ondemand_video_outlined, size: 16, color: _grey),
                      const SizedBox(width: 4),
                      Text(episodesCount(total), style: const TextStyle(fontSize: 12)),
                      if (module.hasAssessment) ...[
                        const SizedBox(width: 12),
                        const Icon(Icons.help_outline, size: 16, color: _purple),
                        const SizedBox(width: 4),
                        const Text('تقييم واحد', style: TextStyle(fontSize: 12, color: _purpleDark)),
                      ],
                      const Spacer(),
                      TextButton(
                        onPressed: () => _openLesson(context, index, 0),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('ابدأ', style: TextStyle(color: _purpleDark, fontWeight: FontWeight.w700)),
                            SizedBox(width: 2),
                            // سهم الكروت لليسار (chevron_right بينعكس بالعربي)
                            Icon(Icons.chevron_right_rounded, size: 20, color: _purpleDark),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ===================================================================
// تفاصيل الوحدة: التقدّم + الدروس (مكتمل / قيد التقدّم / مقفل) + التقييم
// ===================================================================

class UnitDetailsScreen extends StatelessWidget {
  const UnitDetailsScreen({super.key, required this.module});
  final int module;

  @override
  Widget build(BuildContext context) {
    final m = guardianCourse[module];
    return ListenableBuilder(
      listenable: Listenable.merge([learnedLessons, passedAssessments]),
      builder: (context, _) {
        final done = moduleDone(module);
        final total = m.lessons.length;
        final lessonsDone = done == total;
        final passed = passedAssessments.value.contains(module);
        return AppPage(
          title: 'تفاصيل الوحدة',
          gap: 12,
          children: [
            _Card(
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
                            _Label('الوحدة ${module + 1}', AppColors.primaryLight, _tealDark),
                            const SizedBox(height: 6),
                            Text(m.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${(done * 100 / total).round()}%',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _teal)),
                          const Text('مكتمل', style: TextStyle(fontSize: 10, color: _grey)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(m.subtitle,
                      style: const TextStyle(fontSize: 13, height: 1.4, color: _grey)),
                  const SizedBox(height: 12),
                  _Bar(done / total),
                  const SizedBox(height: 10),
                  Text('اكتمل $done من ${episodesCount(total)}', style: const TextStyle(fontSize: 12, color: _grey)),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('الحلقات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                Text(episodesCount(total), style: const TextStyle(fontSize: 13, color: _grey)),
              ],
            ),
            for (var i = 0; i < total; i++) _lessonCard(context, i),
            if (m.hasAssessment) _assessmentCard(context, lessonsDone, passed),
            _TipCard(m.tip),
          ],
        );
      },
    );
  }

  Widget _lessonCard(BuildContext context, int i) {
    final l = guardianCourse[module].lessons[i];
    final s = lessonState(module, i);
    final current = s == LessonState.current;
    final locked = s == LessonState.locked;
    final (label, bg, fg) = switch (s) {
      LessonState.done => ('مكتمل', AppColors.primaryLight, _tealDark),
      LessonState.current => ('قيد التقدّم', AppColors.primaryLight, _tealDark),
      LessonState.locked => ('لم تُشاهد', AppColors.neutralLight, _grey),
    };
    final (icon, iconBg, iconFg) = switch (s) {
      LessonState.done => (Icons.check_rounded, AppColors.primaryLight, _teal),
      LessonState.current => (Icons.play_arrow_outlined, AppColors.primaryLight, _teal),
      LessonState.locked => (Icons.play_arrow_outlined, AppColors.neutralLight, _grey),
    };
    return Semantics(
      label: '${l.title}, $label',
      button: !locked,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openLesson(context, module, i),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: current ? AppColors.primaryLightActive : _border, width: current ? 1.5 : 1),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
                      child: Icon(icon, color: iconFg),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.title,
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: locked ? _grey : _ink)),
                          const SizedBox(height: 2),
                          Text(l.words.isEmpty ? 'الحلقة ${i + 1}' : 'الحلقة ${i + 1} • ${l.word}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: _grey)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _Label(label, bg, fg),
                  ],
                ),
                if (current) ...[
                  const SizedBox(height: 12),
                  _FilledButton('تابع المشاهدة', () => _openLesson(context, module, i)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _assessmentCard(BuildContext context, bool open, bool passed) {
    final (label, bg, fg) = passed
        ? ('مكتمل', AppColors.primaryLight, _tealDark)
        : open
            ? ('متاح', AppColors.secondaryLight, _purpleDark)
            : ('مقفل', AppColors.neutralLight, _grey);
    return Semantics(
      label: 'تقييم الوحدة, $label',
      button: open,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: open
              ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => UnitAssessmentScreen(module: module)))
              : null,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          color: open ? AppColors.secondaryLight : AppColors.neutralLight, borderRadius: BorderRadius.circular(12)),
                      child: Icon(passed ? Icons.check_rounded : open ? Icons.quiz_outlined : Icons.lock_outline,
                          color: open ? _purple : _grey),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('تقييم الوحدة',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: open ? _ink : _grey)),
                          Text(open ? 'اختبر ما تعلّمته في هذه الوحدة' : 'يُفتح بعد مشاهدة كل الحلقات',
                              style: const TextStyle(fontSize: 12, color: _grey)),
                        ],
                      ),
                    ),
                    _Label(label, bg, fg),
                  ],
                ),
                const Divider(height: 22, color: _border),
                for (final s in assessmentSkills)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $s', style: const TextStyle(fontSize: 12, color: _grey)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ===================================================================
// تقييم الوحدة: أسئلة قصيرة "أي درس بيعلّمك إشارة X؟"
// ===================================================================

class UnitAssessmentScreen extends StatefulWidget {
  const UnitAssessmentScreen({super.key, required this.module});
  final int module;

  @override
  State<UnitAssessmentScreen> createState() => _UnitAssessmentScreenState();
}

class _UnitAssessmentScreenState extends State<UnitAssessmentScreen> {
  int _q = 0;
  int _score = 0;
  int? _picked;

  CourseModule get _m => guardianCourse[widget.module];

  /// سؤال لكل درس (أول 3): الإشارة الأولى بالدرس، والجواب عنوانه
  List<(String, int)> get _questions => [
        for (var i = 0; i < _m.lessons.length && i < 3; i++) (_m.lessons[i].words.first, i),
      ];

  bool get _finished => _q >= _questions.length;
  bool get _passed => _score >= (_questions.length * 2 / 3).ceil();

  void _next() {
    final correct = _picked == _questions[_q].$2;
    setState(() {
      if (correct) _score++;
      _q++;
      _picked = null;
    });
    if (_finished && _passed) markAssessmentPassed(widget.module);
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      return AppPage(
        title: 'تقييم الوحدة',
        bottom: PrimaryButton(_passed ? 'العودة إلى الوحدة' : 'حاول مجددًا',
            onTap: _passed
                ? () => Navigator.pop(context)
                : () => setState(() {
                      _q = 0;
                      _score = 0;
                    })),
        children: [
          _Card(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: _passed ? AppColors.success : AppColors.warning,
                  child: Icon(_passed ? Icons.emoji_events_outlined : Icons.refresh, color: Colors.white, size: 30),
                ),
                const SizedBox(height: 12),
                Text(_passed ? 'أحسنت! اجتزت التقييم' : 'تحتاج إلى مراجعة بسيطة',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('أجبت عن $_score من ${_questions.length} بشكل صحيح.', style: const TextStyle(color: _grey)),
              ],
            ),
          ),
        ],
      );
    }
    final (word, _) = _questions[_q];
    return AppPage(
      title: 'تقييم الوحدة',
      bottom: PrimaryButton('التالي', onTap: _picked == null ? null : _next),
      children: [
        Text('السؤال ${_q + 1} من ${_questions.length}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _tealDark)),
        _Bar((_q + 1) / _questions.length),
        Text('أي درس يعلّمك إشارة «$word»؟', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        for (var i = 0; i < _m.lessons.length; i++)
          Semantics(
            selected: _picked == i,
            button: true,
            child: Material(
              color: _picked == i ? AppColors.primaryLight : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _picked = i),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _picked == i ? _teal : _border, width: _picked == i ? 1.5 : 1),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(_m.lessons[i].title, style: const TextStyle(fontSize: 14))),
                      Icon(_picked == i ? Icons.radio_button_checked : Icons.radio_button_off,
                          color: _picked == i ? _tealDark : AppColors.neutral),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ===== ويدجتس صغيرة =====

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

class _Label extends StatelessWidget {
  const _Label(this.text, this.bg, this.fg);
  final String text;
  final Color bg, fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
      );
}

class _Bar extends StatelessWidget {
  const _Bar(this.value);
  final double value;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: value,
          minHeight: 7,
          backgroundColor: AppColors.primaryLight,
          color: _teal,
        ),
      );
}

class _FilledButton extends StatelessWidget {
  const _FilledButton(this.text, this.onTap);
  final String text;
  final VoidCallback onTap;

  @override
  // Figma Learn v2: «تابع المشاهدة» Primary Medium 48 جوّا الكرت
  Widget build(BuildContext context) => AbberButton(text,
      onTap: onTap, icon: Icons.play_circle_outline, size: AbberButtonSize.medium);
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton(this.text, this.icon, this.onTap);
  final String text;
  final IconData icon;
  final VoidCallback onTap;

  @override
  // Figma Learn v2: «مراجعة الوحدة» Secondary Medium 48
  Widget build(BuildContext context) =>
      AbberButton.secondary(text, onTap: onTap, icon: icon, size: AbberButtonSize.medium);
}

class _TipCard extends StatelessWidget {
  const _TipCard(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.warningLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.warningLightActive),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lightbulb_outline, size: 20, color: AppColors.warningDark),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('نصيحة تدريب لولي الأمر',
                      style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.warningDarkHover)),
                  const SizedBox(height: 4),
                  Text(text, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.warningDarkHover)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, this.dot);
  final String text;
  final Color dot;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(radius: 3.5, backgroundColor: dot),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: const TextStyle(fontSize: 12))),
          ],
        ),
      );
}

// ===================================================================
// كورس ولي الأمر من قناة جمعية أطفالنا للصم: "ابدأ من هنا" + شاشة الحلقة
// ===================================================================

/// حلقة كاملة من كورس جمعية أطفالنا (بالصوت وأزرار يوتيوب)
class EpisodeScreen extends StatelessWidget {
  const EpisodeScreen({super.key, required this.videoId, required this.title});
  final String videoId, title;

  @override
  Widget build(BuildContext context) => AppPage(
        title: title,
        children: [
          SignEpisodePlayer(videoId: videoId, title: title),
          Text('$title · دليل المتدرب للغة الإشارة',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _ink)),
          const Text('سلسلة تعليمية بلغة الإشارة الفلسطينية من $atfalunaName، لأولياء الأمور والمتدرّبين.',
              style: TextStyle(fontSize: 13, height: 1.5, color: _grey)),
          const InfoNote('شاهد الحلقة مع طفلك، وكرّرا الإشارات معًا بعد كل جزء.',
              icon: Icons.lightbulb_outline, purple: false),
        ],
      );
}