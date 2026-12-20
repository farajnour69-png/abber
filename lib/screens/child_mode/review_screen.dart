import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import '../../models/child_progress.dart';
import '../../theme/app_colors.dart';
import '../../widgets/abber_mascot.dart';
import '../../widgets/mascot_view.dart';
import '../../widgets/sign_video_player.dart';
import '../child_switcher_sheet.dart';
import 'kid_widgets.dart';
import 'lesson_screen.dart';
import 'sign_item_view.dart';

/// اللي بيرجع من الدرس/المراجعة للخريطة: شو نحتفل فيه، وهل نفتح مراجعة
typedef JourneyExit = ({String? celebrate, int? startReview});

/// مفتاح محطة على الخريطة (للاحتفال): 'L3' حرف، 'R0' مراجعة
String stepKey(JourneyStep s) => '${s.review ? 'R' : 'L'}${s.index}';

/// مراجعة كل 3 حروف: مقدّمة ← 3 أسئلة (إشارة ← حرف) ← النتيجة
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.child, required this.review});
  final ChildProfile child;

  /// رقم المراجعة (بتغطي الحروف 3k..3k+2)
  final int review;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final List<int> _letters = reviewLetters(widget.review)..shuffle(Random(widget.review * 13 + 5));
  int _step = 0; // 0 مقدّمة، 1..3 أسئلة، 4 النتيجة
  int _firstTry = 0;
  final _wrong = <int>{};
  bool _correct = false;
  Timer? _auto;

  ChildProgress get _p => progressOf(widget.child);
  int get _q => _step - 1; // رقم السؤال

  /// عدد أسئلة هالمراجعة (3 عادةً، أو 4 بآخر المرحلة)
  int get _count => _letters.length;

  /// مرحلة المراجعة (حروف، ألوان، أرقام أو جمل)
  JourneyUnit get _unit => journeyItems[_letters.first].unit;
  int get _answer => _letters[_q];

  @override
  void dispose() {
    _auto?.cancel();
    super.dispose();
  }

  void _pick(int i) {
    if (_correct) return;
    if (i == _answer) {
      setState(() => _correct = true);
      abber.sequence([AbberGesture.cheer, AbberGesture.thumbsUp]);
      if (_wrong.isEmpty) _firstTry++;
      _auto = Timer(const Duration(seconds: 1), _nextQuestion);
    } else {
      // غلط ← الصح بيبيّن، والطفل بيجرّب كمان مرة (ما في رسوب)
      setState(() => _wrong.add(i));
      abber.sequence([AbberGesture.clasp, AbberGesture.encourage]);
    }
  }

  void _nextQuestion() {
    if (!mounted) return;
    setState(() {
      _step++;
      _wrong.clear();
      _correct = false;
    });
    if (_step == _count + 1) _p.completeReview(widget.review, perfect: _firstTry);
  }

  /// بعد المراجعة: الحرف الجاي انفتح
  JourneyExit get _exit {
    final next = reviewLetters(widget.review).last + 1;
    return (celebrate: next < journeyItems.length ? 'L$next' : null, startReview: null);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _step > _count ? _exit : null);
      },
      child: Scaffold(
        body: KidBackground(
          child: SafeArea(
            child: _step == 0
                ? _intro()
                : _step <= _count
                    ? _question()
                    : _done(),
          ),
        ),
      ),
    );
  }

  Widget _letterTile(int i, {double size = 72}) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.secondaryLightActive, width: 2),
        ),
        padding: const EdgeInsets.all(4),
        child: FittedBox(child: SignItemFace(journeyItems[i], size: size * 0.45, color: kidPurple)),
      );

  Widget _intro() {
    final sorted = reviewLetters(widget.review);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 24, AppSpacing.screen, 24),
      children: [
        const Center(child: MascotView(size: 130, mood: MascotMood.cheer, live: true, gif: 'hold_star')),
        const SizedBox(height: 16),
        const Text('وقت المراجعة! ⭐',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: kidTitle)),
        const SizedBox(height: 6),
        Text(
            _unit == JourneyUnit.letters && _count == 3
                ? 'هيا نتدرّب على الحروف الثلاثة التي تعلّمتها'
                : 'هيا نتدرّب على ${unitTitle(_unit)} التي تعلّمتها',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: kidGrey)),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final i in sorted) ...[
              if (i != sorted.first) const SizedBox(width: 12),
              Semantics(label: itemLabel(journeyItems[i]), child: _letterTile(i)),
            ],
          ],
        ),
        const SizedBox(height: 28),
        KidButton(
          text: 'ابدأ المراجعة',
          icon: Icons.arrow_forward_rounded,
          color: kidPurple,
          onTap: () => setState(() => _step = 1),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: kidMinTap,
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('عُد إلى الخريطة',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kidGrey)),
          ),
        ),
      ],
    );
  }

  /// خيارات السؤال: الصح + 3 حروف تانية (ثابتة لكل سؤال)
  List<int> _options() {
    final r = Random(widget.review * 97 + _q);
    // الخيارات من نفس المرحلة (لون مع ألوان، رقم مع أرقام...)
    final others = sameUnit(_answer)..shuffle(r);
    return [_answer, ...others.take(3)]..shuffle(r);
  }

  Widget _question() {
    final letter = journeyItems[_answer];
    final opts = _options();
    return ListView(
      key: ValueKey('review-q$_q'),
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 16, AppSpacing.screen, 24),
      children: [
        Text('مراجعة • سؤال ${_q + 1} من $_count',
            style: const TextStyle(fontSize: 12, color: AppColors.neutral)),
        const SizedBox(height: 6),
        GradientBar((_q + 1) / _count, height: 8),
        const SizedBox(height: 18),
        Text(quizQuestion(_unit),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: kidTitle)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(28)),
          child: SignVideoPlayer(
            key: ValueKey('review-video-$_q'),
            assetPath: signVideo(signKey(letter)),
            fallbackImage: signImage(letter),
            semanticLabel: 'إشارة غامضة',
          ),
        ),
        const SizedBox(height: 18),
        for (var r = 0; r < 4; r += 2) ...[
          if (r > 0) const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _option(opts[r])),
              const SizedBox(width: 12),
              Expanded(child: _option(opts[r + 1])),
            ],
          ),
        ],
        if (_wrong.isNotEmpty && !_correct) ...[
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const MascotView(size: 88, mood: MascotMood.gentle, live: true),
              const SizedBox(width: 10),
              const Flexible(child: SpeechBubble('محاولة جميلة! اضغط على الأخضر 💚')),
            ],
          ),
        ],
      ],
    );
  }

  Widget _option(int i) {
    final l = journeyItems[i];
    final isAnswer = i == _answer;
    final green = isAnswer && (_correct || _wrong.isNotEmpty);
    final red = _wrong.contains(i);
    final (bg, border) = green
        ? (AppColors.successLightHover, AppColors.success)
        : red
            ? (AppColors.errorLight, AppColors.errorLightActive)
            : (AppColors.surface, AppColors.primaryLightActive);
    return Semantics(
      key: ValueKey('review-${l.id}'),
      button: true,
      label: itemLabel(l),
      excludeSemantics: true,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: () => _pick(i),
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: 96,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: border, width: green ? 3 : 2),
            ),
            padding: const EdgeInsets.all(6),
            child: FittedBox(child: SignItemFace(l)),
          ),
        ),
      ),
    );
  }

  Widget _done() {
    final next = reviewLetters(widget.review).last + 1;
    return Stack(
      children: [
        const Positioned.fill(child: KidConfetti(count: 24, seed: 7)),
        ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 32, AppSpacing.screen, 24),
          children: [
            const Center(child: MascotView(size: 140, mood: MascotMood.trophy, live: true, gif: 'balloons')),
            const SizedBox(height: 16),
            const Text('انتهت المراجعة!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: kidTitle)),
            const SizedBox(height: 10),
            Semantics(
              label: '$_firstTry من $_count نجوم',
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _count; i++)
                    Icon(i < _firstTry ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 44, color: AppColors.warning),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
                _firstTry == _count
                    ? (_unit == JourneyUnit.letters ? 'ممتاز! تذكّرت كل الحروف 🎉' : 'ممتاز! تذكّرت كل ${unitTitle(_unit)} 🎉')
                    : 'تدريب رائع! كل مراجعة تجعلك أقوى 💪',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kidTeal)),
            const SizedBox(height: 18),
            Center(
              child: KidPill('🔥 +30 نقطة  •  ⭐ ${_p.points} نقطة',
                  bg: AppColors.warningLightHover, fg: AppColors.warningDarkHover),
            ),
            const SizedBox(height: 28),
            KidButton(
              text: next >= journeyItems.length
                  ? 'عُد إلى الخريطة'
                  : journeyItems[next].unit == JourneyUnit.letters
                      ? 'الحرف التالي: ${journeyItems[next].char}'
                      : 'التالي: ${itemLabel(journeyItems[next])}',
              icon: Icons.arrow_forward_rounded,
              onTap: () => Navigator.pop(context, _exit),
            ),
          ],
        ),
      ],
    );
  }
}
