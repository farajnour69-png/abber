import 'review_screen.dart';
import 'dart:async';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../models/child_progress.dart';
import '../../services/hand_tracker.dart';
import '../../services/sign_matcher.dart';
import '../../theme/app_colors.dart';
import '../../widgets/abber_mascot.dart';
import '../../widgets/mascot_view.dart';
import '../../widgets/sign_image.dart';
import '../../widgets/sign_video_player.dart';
import '../child_switcher_sheet.dart';
import 'kid_tips.dart';
import 'kid_widgets.dart';
import 'sign_item_view.dart';

/// صورة الإشارة البديلة للحرف
String signImage(SignLetter l) => signImageBase(l.id);

/// درس حرف: 1 Learn ← 2 AI Camera ← 3 Quiz ← Well done.
/// بيرجع (pop) [JourneyExit]: شو انفتح جديد (للاحتفال)، وهل نبلّش مراجعة.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.child, required this.letterIndex});
  final ChildProfile child;
  final int letterIndex;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late int _index = widget.letterIndex;
  int _step = 0; // 0 Learn، 1 Camera، 2 Quiz، 3 Well done
  String? _celebrate; // المحطة اللي انفتحت بهالجلسة (حرف أو مراجعة)

  ChildProgress get _progress => progressOf(widget.child);
  SignLetter get _letter => journeyItems[_index];

  void _next() {
    if (_step == 2) {
      _progress.completeLesson(_index);
      final next = _index + 1;
      if (next < journeyItems.length && _progress.reviewNeededBefore(next)) {
        _celebrate = 'R${reviewBefore(next)}'; // انفتحت مراجعة
      } else if (next < journeyItems.length && _progress.letterUnlocked(next)) {
        _celebrate = 'L$next';
      }
    }
    setState(() => _step++);
  }

  JourneyExit _exit({int? startReview}) => (celebrate: _celebrate, startReview: startReview);

  void _nextLetter() => setState(() {
        _index++;
        _step = 0;
      });

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final x = _letter.char;
    return PopScope(
      canPop: false,
      // الرجوع من الدرس بيودّي عالخريطة (لسا جوّا Child Mode)
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _exit());
      },
      child: Scaffold(
        body: KidBackground(
          child: SafeArea(
            child: Column(
              children: [
                if (_step < 3) _topBar(),
                Expanded(
                  child: switch (_step) {
                    0 => _LearnStep(
                        key: ValueKey('learn-$_index'),
                        letter: _letter,
                        arabic: arabic,
                        childName: widget.child.name,
                        onNext: _next),
                    1 => _CameraStep(
                        key: ValueKey('camera-$_index'),
                        letter: _letter,
                        childName: widget.child.name,
                        onNext: _next),
                    2 => _QuizStep(
                        key: ValueKey('quiz-$_index'),
                        index: _index,
                        onNext: (perfect) {
                          // صح من أول محاولة ← شارة Very Accurate
                          if (perfect) _progress.perfectQuizzes++;
                          _next();
                        }),
                    _ => _WellDone(
                        letterChar: x,
                        letterIndex: _index,
                        progress: _progress,
                        hasNext: _index + 1 < journeyItems.length &&
                            _progress.letterUnlocked(_index + 1),
                        reviewNext: _index + 1 < journeyItems.length &&
                                _progress.reviewNeededBefore(_index + 1)
                            ? reviewBefore(_index + 1)
                            : null,
                        item: _letter,
                        nextIsLetter: _index + 1 < journeyItems.length &&
                            journeyItems[_index + 1].unit == JourneyUnit.letters,
                        onStartReview: (k) => Navigator.pop(context, _exit(startReview: k)),
                        onNextLetter: _nextLetter,
                        onReturn: () => Navigator.pop(context, _exit()),
                      ),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // مثل التصميم: "Step n of 3" صغير وتحته شريط متدرّج بعرض الشاشة.
  // الرجوع للخريطة بزر الرجوع (أندرويد).
  Widget _topBar() => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 16, AppSpacing.screen, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الخطوة ${_step + 1} من 3',
                style: const TextStyle(fontSize: 12, color: AppColors.neutral)),
            const SizedBox(height: 6),
            GradientBar((_step + 1) / 3, height: 8),
          ],
        ),
      );
}
/// المسكوت مع فقاعة كلام
Widget _mascotSays(String text,
        {String? sub,
        MascotMood mood = MascotMood.happy,
        AbberGesture? gesture,
        bool tinted = false,
        double size = 88}) =>
    Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        MascotView(size: size, mood: mood, live: true, gesture: gesture),
        const SizedBox(width: 10),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: SpeechBubble(text,
                sub: sub, maxWidth: 260, tinted: tinted, subColor: kidTeal),
          ),
        ),
      ],
    );

// ===================================================================
// Step 1 — Learn
// ===================================================================

class _LearnStep extends StatefulWidget {
  const _LearnStep(
      {super.key, required this.letter, required this.arabic, required this.childName, required this.onNext});
  final SignLetter letter;
  final bool arabic;
  final String childName;
  final VoidCallback onNext;

  @override
  State<_LearnStep> createState() => _LearnStepState();
}

class _LearnStepState extends State<_LearnStep> {
  /// الجمل: كلمة كلمة (0..n-1)، وبعدها الجملة كاملة (n)
  int _word = 0;

  SignLetter get _l => widget.letter;
  bool get _sentence => _l.unit == JourneyUnit.sentences;
  bool get _whole => !_sentence || _word >= _l.words.length;

  String get _title => switch (_l.unit) {
        JourneyUnit.letters => 'هيا نتعلّم حرف ${_l.char}',
        _ => 'هيا نتعلّم ${itemLabel(_l)}',
      };

  String get _sub => switch (_l.unit) {
        JourneyUnit.letters => 'شاهد الحرف وتعلّم إشارته',
        JourneyUnit.colors => 'شاهد اللون وتعلّم إشارته',
        JourneyUnit.numbers => 'شاهد الرقم وتعلّم إشارته',
        JourneyUnit.sentences => _whole
            ? 'الآن الجملة كاملة!'
            : 'الكلمة ${_word + 1} من ${_l.words.length}: تعلّم إشارة «${_l.words[_word]}»',
      };

  /// كلمات الجملة: اللي تعلّمها ✓، والحالية ملوّنة
  Widget _words() => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < _l.words.length; i++)
            Container(
              key: ValueKey('sentence-word-$i'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _whole || i < _word
                    ? AppColors.successLight
                    : i == _word
                        ? AppColors.secondaryLight
                        : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: i == _word && !_whole ? kidPurple : AppColors.neutralLightActive, width: 2),
              ),
              child: Text(_l.words[i],
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: i == _word && !_whole ? kidPurple : kidTitle)),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final x = _l.char;
    final current = _sentence && !_whole ? _l.words[_word] : null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 12, AppSpacing.screen, 24),
      children: [
        Text(_title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kidTitle)),
        const SizedBox(height: 4),
        Text(_sub,
            key: const ValueKey('learn-sub'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: kidTealDark)),
        if (_sentence) ...[const SizedBox(height: 12), _words()],
        const SizedBox(height: 18),
        KidTipAnchor(
          childName: widget.childName,
          id: 'lesson-watch',
          text: 'شاهد الإشارة، ثم اصنعها بيدك 👀',
          gesture: AbberGesture.lookAtMe,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(color: Color(0x1416B8B2), blurRadius: 18, offset: Offset(0, 6)),
              ],
            ),
            child: Column(
              children: [
                SignVideoPlayer(
                  key: ValueKey('learn-video-${current ?? _l.id}'),
                  assetPath: signVideo(current != null ? wordSignKey(current) : signKey(_l)),
                  fallbackImage: signImage(_l),
                  semanticLabel: current != null ? 'إشارة كلمة $current' : 'إشارة ${itemLabel(_l)}',
                ),
                const SizedBox(height: 10),
                Semantics(
                  label: _l.unit == JourneyUnit.letters ? 'حرف ${_l.name}' : (current ?? itemLabel(_l)),
                  excludeSemantics: true,
                  child: current != null
                      ? Text(current,
                          style: const TextStyle(
                              fontSize: 56, height: 1.2, fontWeight: FontWeight.w900, color: kidTeal))
                      : SignItemFace(_l, size: 88, color: kidTeal),
                ),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: DashedBox(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                          _l.unit == JourneyUnit.letters
                              ? 'إشارة حرف $x'
                              : current != null
                                  ? 'إشارة كلمة «$current»'
                                  : 'إشارة ${itemLabel(_l)}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, color: kidGrey)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        // عبر بيأشّر على عيونه: "شوفني" قبل فيديو الإشارة
        _mascotSays('انظر إلى الحركة جيدًا!', gesture: AbberGesture.lookAtMe, tinted: true),
        const SizedBox(height: 22),
        if (_whole)
          KidButton(text: 'جرّبها أنت', icon: Icons.arrow_forward_rounded, onTap: widget.onNext)
        else
          KidButton(
            text: _word + 1 < _l.words.length ? 'الكلمة التالية' : 'الجملة كاملة',
            icon: Icons.arrow_forward_rounded,
            onTap: () => setState(() => _word++),
          ),
      ],
    );
  }
}

// ===================================================================
// Step 2 — AI Camera
// ===================================================================

/// نصائح التدريب: بتنتهي (✓) لما نسبة التطابق توصل الحد تبعها
const _tips = <(String, int, String)>[
  ('اضمم أصابعك أكثر', 55, 'اضمم أصابعك وأغلق يدك جيدًا ✨'),
  ('ثبّت يدك', 70, 'أبقِ يدك ثابتة داخل المربع ✨'),
  ('ارفع إبهامك', 80, 'ارفع إبهامك وأغلق باقي أصابعك جيدًا ✨'),
];

class _CameraStep extends StatefulWidget {
  const _CameraStep({super.key, required this.letter, required this.childName, required this.onNext});
  final SignLetter letter;
  final String childName;
  final VoidCallback onNext;

  @override
  State<_CameraStep> createState() => _CameraStepState();
}

class _CameraStepState extends State<_CameraStep> {
  HandCamera? _cam;
  CameraController? get _camera => _cam?.controller;
  StreamSubscription<HandFrame>? _sub;
  Timer? _demo;

  /// أعلى تطابق وصله الطفل (النصائح و"ممتاز" بيعتمدوا عليه، فما بيرجعوا لورا)
  int _match = 40;

  /// التطابق هلأ (الدائرة) — مع التتبّع الحقيقي بيطلع وينزل مع حركة الإيد
  int _live = 40;
  HandFrame _frame = const [];
  SignMatcher? _matcher;
  bool _tracking = false;

  @override
  void initState() {
    super.initState();
    _openCamera();
    // بلا تتبّع يد (محاكي/اختبارات/جهاز مش مدعوم): النسبة بتطلع من 40 لـ 85 خلال كم ثانية
    _demo = Timer.periodic(const Duration(milliseconds: 250), (t) {
      if (!mounted) return;
      setState(() => _match = _live = min(85, _match + 3));
      if (_match >= 85) t.cancel();
    });
  }

  Future<void> _openCamera() async {
    final refs = SignReferences.instance;
    await refs.load();
    final cam = await HandCamera.open();
    if (cam == null) return; // ما في كاميرا/إذن: بنضل عالصورة البديلة
    if (!mounted) {
      await cam.dispose();
      return;
    }
    final tracker = cam.tracker;
    setState(() => _cam = cam);
    if (tracker == null) return;
    // تتبّع حقيقي: بنوقف العدّاد وبنبلّش من الصفر
    _demo?.cancel();
    // كل مراجع الإشارة (كذا شخص) ← النسبة مع الأقرب
    final matcher = refs.matcherFor(widget.letter.id, aspect: cam.aspect);
    setState(() {
      _tracking = true;
      _match = _live = 0;
      _matcher = matcher;
    });
    _sub = tracker.frames.listen(_onFrame);
  }

  void _onFrame(HandFrame f) {
    if (!mounted) return;
    final m = _matcher;
    int live;
    if (m != null) {
      // تنعيم خفيف عشان الرقم ما يرجف
      final s = m.add(f, DateTime.now().millisecondsSinceEpoch);
      live = (_live * 0.6 + s * 0.4).round();
    } else {
      // لسا ما انسجّل مرجع لهالإشارة: بنشجّع طالما في إيد قدّام الكاميرا
      live = f.isEmpty ? _live : min(85, _live + 1);
    }
    setState(() {
      _frame = f;
      _live = live;
      _match = max(_match, live);
    });
  }

  @override
  void dispose() {
    _demo?.cancel();
    _sub?.cancel();
    _cam?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final x = widget.letter.char;
    final perfect = _match >= 80;
    final current = _tips.indexWhere((t) => _match < t.$2);
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 12, AppSpacing.screen, 24),
          children: [
            const Center(
              child: KidPill('تطبيق عملي ذكي ✨',
                  bg: AppColors.secondaryLight, fg: kidPurple),
            ),
            const SizedBox(height: 12),
            const Text.rich(
              TextSpan(children: [
                TextSpan(text: 'جرّب الإشارة ', style: TextStyle(color: kidTitle)),
                TextSpan(text: 'بالكاميرا', style: TextStyle(color: kidTeal)),
              ]),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: switch (widget.letter.unit) {
                  JourneyUnit.letters => 'اصنع إشارة حرف ',
                  JourneyUnit.colors => 'اصنع إشارة اللون ',
                  JourneyUnit.numbers => 'اصنع إشارة الرقم ',
                  JourneyUnit.sentences => 'اصنع إشارات جملة ',
                }),
                TextSpan(
                    text: x,
                    style: const TextStyle(
                        color: kidPurple,
                        fontWeight: FontWeight.w900,
                        decoration: TextDecoration.underline,
                        decorationColor: kidPurple)),
                const TextSpan(text: ' حتى تتقنها'),
              ]),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: kidTealDark),
            ),
            const SizedBox(height: 16),
            KidTipAnchor(
              childName: widget.childName,
              id: 'lesson-camera',
              text: 'دورك! اصنع الإشارة أمام الكاميرا 📷',
              gesture: AbberGesture.point,
              child: _cameraCard(x, perfect),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < _tips.length; i++)
                  _tipChip(_tips[i].$1, done: _match >= _tips[i].$2, current: i == current),
              ],
            ),
            const SizedBox(height: 16),
            perfect
                ? _mascotSays('ممتاز! 🎉', mood: MascotMood.cheer, size: 130)
                : _mascotSays('اقتربت كثيرًا! حاول مرة أخرى',
                    sub: current >= 0 ? _tips[current].$3 : null,
                    mood: MascotMood.thinking,
                    // بالتصميم: إيدين مشبوكين قدّامه
                    gesture: AbberGesture.clasp,
                    size: 130),
            const SizedBox(height: 20),
            // الطفل ما لازم يعلق أبداً: الزر شغّال دايماً
            KidButton(text: 'الخطوة التالية', icon: Icons.arrow_forward_rounded, onTap: widget.onNext),
          ],
        ),
        if (perfect) const Positioned.fill(child: KidConfetti(seed: 9)),
      ],
    );
  }

  Widget _cameraCard(String x, bool perfect) {
    final cam = _camera;
    return Semantics(
      label: 'تدريب بالكاميرا. تطابق الحركة $_live بالمية',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: AspectRatio(
          aspectRatio: 4 / 5,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (cam != null && cam.value.isInitialized)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: cam.value.previewSize?.height ?? 300,
                    height: cam.value.previewSize?.width ?? 400,
                    child: CameraPreview(cam),
                  ),
                )
              else
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.primaryLightActive, AppColors.primaryLight],
                    ),
                  ),
                  child: Align(
                    alignment: Alignment(0, 0.6),
                    child: Icon(Icons.child_care, size: 150, color: Colors.white),
                  ),
                ),
              // نقاط اليد الحقيقية (أو الرسمة التوضيحية بلا تتبّع)
              Positioned.fill(
                child: _tracking
                    ? CustomPaint(
                        painter: HandOverlayPainter(
                          frame: _frame,
                          aspect: _cam!.aspect,
                          mirrored: _cam!.mirrored,
                          color: perfect ? AppColors.success : kidTeal,
                        ),
                      )
                    : const CustomPaint(painter: _HandTrackingPainter()),
              ),
              const Positioned.fill(
                child: FractionallySizedBox(
                  widthFactor: 0.62,
                  heightFactor: 0.5,
                  alignment: Alignment(0, 0.5),
                  child: CustomPaint(painter: _BracketsPainter()),
                ),
              ),
              const Align(
                alignment: Alignment(0, -0.42),
                child: KidPill('● تتبّع ذكي لليد', bg: kidTeal, fg: Colors.white),
              ),
              Positioned(
                left: 14,
                top: 14,
                child: _overlayCard(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.letter.unit == JourneyUnit.letters ? '● حرف $x' : '● ${itemLabel(widget.letter)}',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w900, color: kidTeal)),
                      const SizedBox(height: 4),
                      const Icon(Icons.sign_language, size: 26, color: kidPurple),
                      const Text('الإشارة الصح',
                          style: TextStyle(fontSize: 10, color: kidGrey)),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 14,
                top: 14,
                child: _overlayCard(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('مطابقة الحركة',
                              style: TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.w800, color: kidInk)),
                          Text(perfect ? 'ممتاز!' : 'اقتربت كثيرًا!',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: kidTeal)),
                        ],
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: _live / 100,
                              strokeWidth: 4,
                              backgroundColor: AppColors.neutralLightActive,
                              color: perfect ? AppColors.success : kidTeal,
                            ),
                            Text('$_live%',
                                style: const TextStyle(
                                    fontSize: 9, fontWeight: FontWeight.w900, color: kidInk)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 14,
                bottom: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('الكاميرا الحية',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      SizedBox(width: 6),
                      CircleAvatar(radius: 4, backgroundColor: AppColors.success),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _overlayCard(Widget child) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      );

  Widget _tipChip(String text, {required bool done, required bool current}) => Semantics(
        label: '$text${done ? '، انتهى' : ''}',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: done
                ? AppColors.primaryLight
                : current
                    ? AppColors.secondaryLight
                    : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: done
                    ? kidTeal
                    : current
                        ? kidPurple
                        : AppColors.neutralLightActive),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (done)
                const Icon(Icons.check, size: 16, color: kidTeal)
              else
                CircleAvatar(
                    radius: 4,
                    backgroundColor: current ? kidPurple : AppColors.neutral),
              const SizedBox(width: 6),
              Text(text,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: done ? kidTealDark : current ? kidPurple : kidGrey)),
            ],
          ),
        ),
      );
}

/// نقاط وخطوط تتبّع اليد (DEMO ثابتة)
class _HandTrackingPainter extends CustomPainter {
  const _HandTrackingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    Offset p(double x, double y) => Offset(size.width * x, size.height * y);
    final wrist = p(0.5, 0.78);
    final fingers = [
      [p(0.38, 0.68), p(0.32, 0.6), p(0.3, 0.53)],
      [p(0.44, 0.6), p(0.43, 0.5), p(0.43, 0.43)],
      [p(0.5, 0.58), p(0.5, 0.47), p(0.5, 0.4)],
      [p(0.56, 0.6), p(0.57, 0.5), p(0.58, 0.44)],
      [p(0.62, 0.64), p(0.65, 0.57), p(0.67, 0.51)],
    ];
    final line = Paint()
      ..color = kidTeal.withValues(alpha: 0.9)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = Colors.white;
    final ring = Paint()
      ..color = kidTeal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final f in fingers) {
      var prev = wrist;
      for (final j in f) {
        canvas.drawLine(prev, j, line);
        prev = j;
      }
    }
    for (final j in [wrist, ...fingers.expand((f) => f)]) {
      canvas.drawCircle(j, 4.5, dot);
      canvas.drawCircle(j, 4.5, ring);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// زوايا بيضا حوالين الكاميرا
class _BracketsPainter extends CustomPainter {
  const _BracketsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pnt = Paint()
      ..color = kidTeal
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 22.0;
    final w = size.width, h = size.height;
    for (final (o, dx, dy) in [
      (Offset.zero, 1.0, 1.0),
      (Offset(w, 0), -1.0, 1.0),
      (Offset(0, h), 1.0, -1.0),
      (Offset(w, h), -1.0, -1.0),
    ]) {
      canvas.drawLine(o, o.translate(l * dx, 0), pnt);
      canvas.drawLine(o, o.translate(0, l * dy), pnt);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ===================================================================
// Step 3 — Quiz
// ===================================================================

/// خيارات السؤال: الحرف الصح + 3 حروف عشوائية (ثابتة لكل حرف)
List<int> quizOptions(int index) {
  final r = Random(index * 31 + 7);
  // من نفس المرحلة: لون مع ألوان، رقم مع أرقام، جملة مع جمل
  final others = sameUnit(index)..shuffle(r);
  return [index, ...others.take(3)]..shuffle(r);
}

class _QuizStep extends StatefulWidget {
  const _QuizStep({super.key, required this.index, required this.onNext});
  final int index;

  /// true = صح من أول محاولة
  final ValueChanged<bool> onNext;

  @override
  State<_QuizStep> createState() => _QuizStepState();
}

class _QuizStepState extends State<_QuizStep> {
  late final _options = quizOptions(widget.index);
  final _wrong = <int>{};
  bool _correct = false;
  Timer? _auto;

  @override
  void dispose() {
    _auto?.cancel();
    super.dispose();
  }

  void _pick(int i) {
    if (_correct) return;
    if (i == widget.index) {
      setState(() => _correct = true);
      abber.sequence([AbberGesture.cheer, AbberGesture.thumbsUp]);
      // صح ← بنكمّل لحالنا بعد ثانية
      _auto = Timer(const Duration(seconds: 1), () {
        if (mounted) widget.onNext(_wrong.isEmpty);
      });
    } else {
      // غلط ← أحمر ناعم، والصح بيبيّن، وبيقدر يجرّب كمان مرة
      setState(() => _wrong.add(i));
      abber.sequence([AbberGesture.clasp, AbberGesture.encourage]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final letter = journeyItems[widget.index];
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 12, AppSpacing.screen, 24),
      children: [
        Text(quizQuestion(letter.unit),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kidTitle)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            children: [
              SignVideoPlayer(
                assetPath: signVideo(signKey(letter)),
                fallbackImage: signImage(letter),
                semanticLabel: 'إشارة غامضة',
              ),
              const SizedBox(height: 10),
              Text(letter.unit == JourneyUnit.letters ? 'شاهد الإشارة واختر الحرف' : 'شاهد الإشارة واختر الإجابة',
                  style: const TextStyle(fontSize: 12, color: AppColors.neutral)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (var r = 0; r < 4; r += 2) ...[
          if (r > 0) const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _tile(_options[r])),
              const SizedBox(width: 12),
              Expanded(child: _tile(_options[r + 1])),
            ],
          ),
        ],
        if (_wrong.isNotEmpty && !_correct) ...[
          const SizedBox(height: 16),
          _mascotSays('محاولة جميلة! اضغط على الأخضر 💚', mood: MascotMood.gentle),
        ],
      ],
    );
  }

  Widget _tile(int i) {
    final l = journeyItems[i];
    final isAnswer = i == widget.index;
    final showGreen = isAnswer && (_correct || _wrong.isNotEmpty);
    final red = _wrong.contains(i);
    final (bg, border) = showGreen
        ? (AppColors.successLightHover, AppColors.success)
        : red
            ? (AppColors.errorLight, AppColors.errorLightActive)
            : (AppColors.surface, AppColors.primaryLightActive);
    return Semantics(
      key: ValueKey('quiz-${l.id}'),
      button: true,
      label: l.unit == JourneyUnit.letters ? 'حرف ${l.name}' : itemLabel(l),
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
              border: Border.all(color: border, width: showGreen ? 3 : 2),
            ),
            padding: const EdgeInsets.all(6),
            child: FittedBox(child: SignItemFace(l)),
          ),
        ),
      ),
    );
  }
}

// ===================================================================
// Well done!
// ===================================================================

/// الحروف مقسومة لوحدات، كل وحدة 4 حروف (أ ب ت ث، ج ح خ د، …)
const unitSize = 4;

class _WellDone extends StatelessWidget {
  const _WellDone({
    required this.letterChar,
    required this.letterIndex,
    required this.progress,
    required this.hasNext,
    required this.reviewNext,
    required this.onStartReview,
    required this.onNextLetter,
    required this.onReturn,
    required this.item,
    required this.nextIsLetter,
  });

  /// المحطة اللي خلصت (حرف، لون، رقم أو جملة)
  final SignLetter item;

  /// المحطة الجاية حرف؟ ("الحرف التالي" بدل "التالي")
  final bool nextIsLetter;

  final String letterChar;
  final int letterIndex;
  final ChildProgress progress;
  final bool hasNext;

  /// بعد هالحرف في مراجعة (رقمها)، null = ما في
  final int? reviewNext;
  final ValueChanged<int> onStartReview;
  final VoidCallback onNextLetter, onReturn;

  @override
  Widget build(BuildContext context) {
    // الحروف: وحدات من 4. باقي المراحل: المرحلة كلها (الألوان، الأرقام، الجمل)
    final letters = item.unit == JourneyUnit.letters;
    final stage = unitStart(item.unit);
    final stageSize = journeyItems.where((l) => l.unit == item.unit).length;
    final start = letters ? letterIndex ~/ unitSize * unitSize : stage;
    final total = letters ? min(unitSize, stage + stageSize - start) : stageSize;
    final done = (progress.completedLetters - start).clamp(0, total);
    final days = progress.streak;
    return Stack(
      children: [
        const Positioned.fill(child: KidConfetti(count: 24)),
        ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 32, AppSpacing.screen, 24),
          children: [
            const Center(child: MascotView(size: 230, mood: MascotMood.trophy, live: true)),
            const SizedBox(height: 18),
            const Text('أحسنت!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: kidTitle)),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                text: letters ? 'تعلّمت إشارة حرف ' : 'تعلّمت إشارة ',
                children: [
                  TextSpan(
                      text: letters ? letterChar : itemLabel(item),
                      style: const TextStyle(fontSize: 20, color: kidPurple)),
                  const TextSpan(text: '!'),
                ],
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16, height: 1.4, fontWeight: FontWeight.w800, color: kidTeal),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _stat('🔥', '+20 نقطة', 'مجموع الدرس'),
                _stat('⭐', '$days ${days == 1 ? 'يوم' : 'أيام'}', 'متتالية'),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              decoration: _cardDeco,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(letters ? 'أين وصلت في الوحدة' : 'أين وصلت في ${unitTitle(item.unit)}',
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800, color: kidTitle)),
                      ),
                      Text('$done/$total',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w900, color: kidTeal)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GradientBar(done / total),
                  const SizedBox(height: 10),
                  Text('لديك الآن ${progress.points} نقطة ⭐',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: AppColors.neutral)),
                ],
              ),
            ),
            const SizedBox(height: 28),
            if (reviewNext != null) ...[
              KidButton(
                  text: 'ابدأ المراجعة ⭐',
                  color: kidPurple,
                  onTap: () => onStartReview(reviewNext!)),
              const SizedBox(height: 6),
            ] else if (hasNext) ...[
              KidButton(text: nextIsLetter ? 'الحرف التالي' : 'التالي', onTap: onNextLetter),
              const SizedBox(height: 6),
            ],
            SizedBox(
              height: kidMinTap,
              child: TextButton(
                onPressed: onReturn,
                child: const Text('عُد إلى الرحلة',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800, color: kidPurple)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static final _cardDeco = BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(22),
    boxShadow: const [
      BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6)),
    ],
  );

  Widget _stat(String emoji, String value, String label) => Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Container(
          width: 104,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: _cardDeco,
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w900, color: kidInk)),
              ),
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.neutral)),
            ],
          ),
        ),
      );
}
