import 'package:flutter/material.dart';
import '../models/guardian_course.dart';
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import '../widgets/sign_clip_player.dart' show SignEpisodePlayer;
import '../widgets/sign_video_player.dart';
import 'child_switcher_sheet.dart' show hasChildren, currentChild;

/// درس ولي الأمر: فيديو الإشارة (مع إعادة وبطيء) + نصيحة + "Mark as Learned"
class LessonPlayerScreen extends StatefulWidget {
  const LessonPlayerScreen({super.key, required this.module, required this.lesson});
  final int module, lesson;

  @override
  State<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends State<LessonPlayerScreen> {
  late int _lesson = widget.lesson;
  SignVideoController _video = SignVideoController();

  CourseModule get _m => guardianCourse[widget.module];
  CourseLesson get _l => _m.lessons[_lesson];
  bool get _learned => learnedLessons.value.contains(_l.id);
  bool get _last => _lesson == _m.lessons.length - 1;

  @override
  void dispose() {
    _video.dispose();
    super.dispose();
  }

  void _go(int i) {
    final old = _video;
    setState(() {
      _step = 0;
      _lesson = i;
      _video = SignVideoController();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _learnedNext() {
    markLessonLearned(_l);
    if (!_last) {
      _go(_lesson + 1);
      return;
    }
    // آخر درس بالوحدة
    showAppSnack(context, '🎉 أنهيت دروس «${_m.title}»! تقييم الوحدة متاح الآن.');
    Navigator.pop(context);
  }

  Widget _chip(String text, bool on, VoidCallback onTap) => Semantics(
        button: true,
        label: text,
        excludeSemantics: true,
        child: Material(
          color: on ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: on ? uiTeal : uiLine),
              ),
              child: Text(text,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? uiTealDark : uiInk)),
            ),
          ),
        ),
      );

  /// خطوات الدرس: شاهد ← افهم ← تدرّب
  int _step = 0;

  Widget _stepChip(int i, String text) {
    final on = _step == i;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? AppColors.primaryLight : AppColors.neutralLight,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _step = i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text('${i + 1} · $text',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: on ? uiTealDark : uiGrey)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _m.lessons.length;
    final kid = hasChildren ? currentChild.firstName : 'طفلك';
    // حلقة من قناة جمعية أطفالنا (بأزرار يوتيوب) ولا مقطع إشارة قصير
    final episode = _l.videoId != null;
    final unit = episode ? 'الحلقة' : 'الدرس';
    return ValueListenableBuilder(
      valueListenable: learnedLessons,
      builder: (context, _, _) => AppPage(
        title: '$unit ${_lesson + 1} من $total',
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton(
              _learned
                  ? (_last ? 'إنهاء الوحدة' : (episode ? 'الحلقة التالية' : 'الدرس التالي'))
                  : 'أكملت $unit',
              onTap: _learned
                  ? (_last ? () => Navigator.pop(context) : () => _go(_lesson + 1))
                  : _learnedNext,
            ),
            if (!episode) ...[
              const SizedBox(height: 10),
              SecondaryButton('إعادة المشاهدة', onTap: () {
                setState(() => _step = 0);
                _video.restart();
              }),
            ],
          ],
        ),
        children: [
          if (_l.videoId case final id?)
            SignEpisodePlayer(key: ValueKey(_l.id), videoId: id, title: _l.title)
          else
            SignVideoPlayer(
              key: ValueKey(_l.id),
              assetPath: signVideo(_l.id),
              controller: _video,
              semanticLabel: 'إشارة ${_l.word}',
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(_l.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: uiInk)),
                  ),
                  if (_learned) AppPill('مكتمل', bg: AppPill.success.$1, fg: AppPill.success.$2, icon: Icons.check),
                ],
              ),
              const SizedBox(height: 2),
              Text(_m.title, style: const TextStyle(fontSize: 12, color: uiGrey)),
            ],
          ),
          if (!episode)
            Wrap(
              spacing: 8,
              children: [_stepChip(0, 'شاهد'), _stepChip(1, 'افهم'), _stepChip(2, 'تدرّب')],
            ),
          if (_l.words.isNotEmpty)
          AppCard(
            border: _step == 1 ? AppColors.primaryLightActive : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('الإشارة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
                const SizedBox(height: 6),
                Text(_l.word, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: uiTeal)),
                const SizedBox(height: 4),
                const Text('راقب حركة اليد وتعبير الوجه معًا، وأدِّ الإشارة ببطء مع تعبير وجه واضح.',
                    style: TextStyle(fontSize: 13, height: 1.5, color: uiGrey)),
                if (!episode) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip('🐢 بطيء (0.5x)', _video.slowMotion,
                          () => setState(() => _video.slowMotion = !_video.slowMotion)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          AppCard(
            border: _step == 2 ? AppColors.primaryLightActive : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('نصائح للتطبيق مع $kid', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
                const SizedBox(height: 8),
                for (final tip in [
                  if (_l.tip.isNotEmpty) _l.tip,
                  if (_l.words.isNotEmpty) 'امدحه عندما يستخدمها من نفسه.' else _m.tip,
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lightbulb_outline, size: 18, color: AppColors.warning),
                        const SizedBox(width: 8),
                        Expanded(child: Text(tip, style: const TextStyle(fontSize: 14, height: 1.4, color: uiInk))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (_lesson > 0)
            Center(
              child: TextButton(
                onPressed: () => _go(_lesson - 1),
                child: const Text('الدرس السابق', style: TextStyle(fontWeight: FontWeight.w600, color: uiGrey)),
              ),
            ),
        ],
      ),
    );
  }
}