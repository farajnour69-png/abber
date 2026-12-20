import 'dart:math';

import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../theme/app_colors.dart';
import '../widgets/abber_mascot.dart';
import '../widgets/mascot_view.dart';
import '../widgets/screen_header.dart';
import '../widgets/sign_video_player.dart';
import 'add_child_screens.dart';
import 'child_switcher_sheet.dart';
import 'main_shell.dart';

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _purple = AppColors.secondary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;

/// أقل مساحة كبس للأطفال
const _minTap = 56.0;

/// seed لخلط الخيارات (null = عشوائي كل جولة). الاختبارات بتثبّته.
int? levelCheckSeed;

// ===================================================================
// البيانات
// ===================================================================

/// مراحل رحلة التعلّم (8)
const learningStages = [
  (1, 'الحروف والأساسيات', 'ابدأ بالأبجدية والإشارات البسيطة.', Icons.abc),
  (2, 'التحيات', 'مرحبا، مع السلامة وتحيات كل يوم.', Icons.waving_hand_outlined),
  (3, 'إشارات يومية', 'كلمات كل يوم زي أكل، شرب، نوم ولعب.', Icons.wb_sunny_outlined),
  (4, 'المشاعر والاحتياجات', 'احكِ عن مشاعرك واطلب اللي بدك ياه.', Icons.favorite_border),
  (5, 'العيلة', 'إشارات لأقرب الناس إلك.', Icons.family_restroom),
  (6, 'كلمات المدرسة', 'أغراض الصف وروتين المدرسة.', Icons.school_outlined),
  (7, 'القصص', 'تابع واحكِ قصص قصيرة بالإشارة.', Icons.menu_book_outlined),
  (8, 'بطل الإشارة', 'تواصل براحتك بحياتك اليومية.', Icons.emoji_events_outlined),
];

/// النتيجة (من 5) ← مرحلة البداية
int stageForScore(int score) => score <= 1
    ? 1
    : score <= 3
        ? 2
        : score == 4
            ? 3
            : 4;

/// نوع كل نشاط (بنستعمله لـ "What you did well" و "Let's practice more")
enum ActivityType { wordMeaning, signRecognition, matching, feelings, fingerspelling }

const activitySkill = {
  ActivityType.wordMeaning: 'إشارات الكلمات',
  ActivityType.signRecognition: 'التعرّف على الإشارة',
  ActivityType.matching: 'التوصيل',
  ActivityType.feelings: 'المشاعر',
  ActivityType.fingerspelling: 'تهجئة الأصابع',
};

/// ترتيب الأنشطة الخمسة
const levelCheckActivities = [
  ActivityType.wordMeaning,
  ActivityType.signRecognition,
  ActivityType.matching,
  ActivityType.feelings,
  ActivityType.fingerspelling,
];

/// خيار (id, نص, إيموجي, لون الخلفية)
typedef _Option = (String id, String label, String emoji, Color bg);

const _a1Options = <_Option>[
  ('hello', 'مرحبا', '👋', AppColors.warningLightHover),
  ('help', 'مساعدة', '🤝', AppColors.primaryLight),
  ('water', 'ماي', '💧', AppColors.secondaryLight),
  ('thank_you', 'شكراً', '🙏', AppColors.successLightHover),
];
const _a1Answer = 'help';

const _a2Videos = <_Option>[
  ('water', 'ماي', '💧', AppColors.primaryLight),
  ('eat', 'أكل', '🍎', AppColors.primaryLight),
  ('sleep', 'نوم', '😴', AppColors.primaryLight),
  ('hello', 'مرحبا', '👋', AppColors.primaryLight),
];
const _a2Answer = 'water';

const _a3Pairs = <_Option>[
  ('eat', 'أكل', '🍎', AppColors.errorLight),
  ('sleep', 'نوم', '😴', AppColors.secondaryLight),
  ('play', 'لعب', '⚽', AppColors.successLightHover),
];

const _a4Faces = <_Option>[
  ('happy', 'مبسوط', '😊', AppColors.warningLightHover),
  ('sad', 'زعلان', '😢', AppColors.secondaryLight),
  ('angry', 'معصّب', '😠', AppColors.errorLight),
  ('worried', 'قلقان', '😟', AppColors.primaryLight),
];
const _a4Answer = 'happy';

const _a5Letters = <_Option>[
  ('alif', 'أ', '', AppColors.primaryLight),
  ('ba', 'ب', '', AppColors.primaryLight),
  ('ta', 'ت', '', AppColors.primaryLight),
  ('tha', 'ث', '', AppColors.primaryLight),
];
const _a5Answer = 'ba';

/// ألوان أرقام التوصيل (1، 2، 3) بنشاط Matching
const _pairColors = [AppColors.primary, AppColors.secondary, AppColors.warningDark];

// ===================================================================
// أجزاء مشتركة
// ===================================================================

// الزر الرئيسي من الديزاين سيستم (Large 56)
Widget _primaryButton(String text, VoidCallback? onTap, {IconData? trailing}) =>
    AbberButton(text, onTap: onTap, icon: trailing, iconAfter: true);

// الزر الثانوي من الديزاين سيستم (Large 56)
Widget _outlinedButton(String text, VoidCallback onTap) =>
    AbberButton.secondary(text, onTap: onTap);

/// بعد ما يخلص (أو يطلع من) الـ Level Check: طفل جديد ← شاشة النجاح، وإلا ← الـ Home
void _finishLevelCheck(BuildContext context, ChildProfile child, bool isNewChild) {
  if (isNewChild) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => ChildCreatedScreen(child: child)),
      (route) => route.isFirst,
    );
  } else {
    selectChild(child);
    goToHomeTab(context);
  }
}

// ===================================================================
// A) Quick Level Check — Intro
// ===================================================================

class LevelCheckIntroScreen extends StatelessWidget {
  const LevelCheckIntroScreen({
    super.key,
    required this.child,
    this.isNewChild = true,
    this.seed,
  });

  final ChildProfile child;

  /// جاي من Add Child (بعدها شاشة النجاح) ولا من بروفايل طفل موجود (بعدها Home)
  final bool isNewChild;

  /// لترتيب ثابت للخيارات بالاختبارات
  final int? seed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ScreenHeader(title: 'تحديد المستوى'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 8, AppSpacing.screen, 24),
              children: [
                // المسكوت ونجوم صغيرة حواليه
                SizedBox(
                  height: 170,
                  child: Stack(
                    alignment: Alignment.center,
                    children: const [
                      MascotView(size: 140, mood: MascotMood.happy, live: true, gesture: AbberGesture.welcome),
                      Positioned(
                          left: 30,
                          top: 16,
                          child: Icon(Icons.star_rounded,
                              size: 22, color: AppColors.warning)),
                      Positioned(
                          right: 36,
                          top: 30,
                          child: Icon(Icons.star_rounded,
                              size: 16, color: AppColors.primary)),
                      Positioned(
                          right: 52,
                          bottom: 18,
                          child: Icon(Icons.star_rounded,
                              size: 20, color: AppColors.warning)),
                      Positioned(
                          left: 46,
                          bottom: 28,
                          child: Icon(Icons.star_rounded,
                              size: 14, color: AppColors.primary)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text('يلا نلاقي من وين تبلّش',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800, color: _ink)),
                const SizedBox(height: 8),
                const Text(
                    'العب كم لعبة حلوة عشان نجهّزلك رحلة التعلّم المناسبة إلك.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, height: 1.45, color: _grey)),
                const SizedBox(height: 20),

                // الإحصائيات
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primaryLightActive),
                  ),
                  child: const IntrinsicHeight(
                    child: Row(
                      children: [
                        _Stat(Icons.star_rounded, AppColors.warningLightHover,
                            AppColors.warningDark, '5 أنشطة', 'ألعاب سريعة'),
                        VerticalDivider(
                            width: 1, color: AppColors.neutralLightActive),
                        _Stat(Icons.schedule, AppColors.secondaryLight, _purple,
                            'حوالي 3 دقايق', 'قصيرة'),
                        VerticalDivider(
                            width: 1, color: AppColors.neutralLightActive),
                        _Stat(Icons.favorite, AppColors.primaryLight, _teal,
                            'بدون وقت', 'بدون ضغط'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // "Just do your best!"
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.favorite, size: AppSpacing.icon, color: _purple),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('بس اعمل أحسن إشي بتقدر عليه!',
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: _purple)),
                            SizedBox(height: 2),
                            Text(
                                'بتقدر تعيد كل إشارة قدّ ما بدك. عادي تحاول كمان مرة!',
                                style: TextStyle(
                                    fontSize: 13, height: 1.4, color: _ink)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _primaryButton(
                  'ابدأ تحديد المستوى',
                  () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LevelCheckScreen(
                          child: child, isNewChild: isNewChild, seed: seed),
                    ),
                  ),
                  trailing: Icons.chevron_right,
                ),
                const SizedBox(height: 12),
                _outlinedButton('البدء من الأول', () {
                  final updated = updateChild(child.copyWith(stage: 1));
                  _finishLevelCheck(context, updated, isNewChild);
                }),
                const SizedBox(height: 8),
                Text('ستبدأ رحلة ${child.firstName} من المرحلة 1.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: _grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.bg, this.fg, this.value, this.label);
  final IconData icon;
  final Color bg, fg;
  final String value, label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: bg,
                child: Icon(icon, size: AppSpacing.icon, color: fg),
              ),
              const SizedBox(height: 8),
              Text(value,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: _grey)),
            ],
          ),
        ),
      );
}

// ===================================================================
// B) الأنشطة الخمسة
// ===================================================================

class LevelCheckScreen extends StatefulWidget {
  const LevelCheckScreen({
    super.key,
    required this.child,
    this.isNewChild = true,
    this.seed,
  });

  final ChildProfile child;
  final bool isNewChild;

  /// null = ترتيب عشوائي كل مرة
  final int? seed;

  @override
  State<LevelCheckScreen> createState() => _LevelCheckScreenState();
}

class _LevelCheckScreenState extends State<LevelCheckScreen> {
  late final Random _random = Random(widget.seed);

  // ترتيب الخيارات (بيتلخبط كل جولة)
  late final List<_Option> _a1 = _shuffled(_a1Options);
  late final List<_Option> _a2 = _shuffled(_a2Videos);
  late final List<_Option> _a3Pictures = _shuffled(_a3Pairs);
  late final List<_Option> _a4 = _shuffled(_a4Faces);
  late final List<_Option> _a5 = _shuffled(_a5Letters);

  List<_Option> _shuffled(List<_Option> list) => List.of(list)..shuffle(_random);

  int _index = 0;
  final _results = <bool>[];

  // حالة النشاط الحالي
  String? _selected;
  String? _pendingSign; // Matching: الإشارة اللي انكبست ولسا ما انوصلت
  final _pairs = <String, String>{}; // Matching: إشارة ← صورة
  bool _checked = false;
  bool _correct = false;

  SignVideoController _video = SignVideoController();

  ActivityType get _type => levelCheckActivities[_index];

  @override
  void dispose() {
    _video.dispose();
    super.dispose();
  }

  bool get _canCheck => _type == ActivityType.matching
      ? _pairs.length == _a3Pairs.length
      : _selected != null;

  String get _answerLabel => switch (_type) {
        ActivityType.wordMeaning =>
          _a1Options.firstWhere((o) => o.$1 == _a1Answer).$2,
        ActivityType.signRecognition =>
          'الإشارة ${_letterOf(_a2.indexWhere((o) => o.$1 == _a2Answer))}',
        ActivityType.matching => '',
        ActivityType.feelings =>
          _a4Faces.firstWhere((o) => o.$1 == _a4Answer).$2,
        ActivityType.fingerspelling =>
          _a5Letters.firstWhere((o) => o.$1 == _a5Answer).$2,
      };

  String _letterOf(int i) => const ['أ', 'ب', 'ج', 'د'][i];

  int get _matchedRight =>
      _pairs.entries.where((e) => e.key == e.value).length;

  void _check() {
    setState(() {
      _checked = true;
      _correct = switch (_type) {
        ActivityType.wordMeaning => _selected == _a1Answer,
        ActivityType.signRecognition => _selected == _a2Answer,
        // التوصيل صح إذا 2 من 3 على الأقل صح
        ActivityType.matching => _matchedRight >= 2,
        ActivityType.feelings => _selected == _a4Answer,
        ActivityType.fingerspelling => _selected == _a5Answer,
      };
    });
  }

  void _next() {
    _results.add(_correct);
    if (_index == levelCheckActivities.length - 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => LevelCheckResultsScreen(
            child: widget.child,
            results: List.of(_results),
            isNewChild: widget.isNewChild,
            seed: widget.seed,
          ),
        ),
      );
      return;
    }
    final old = _video;
    setState(() {
      _index++;
      _selected = null;
      _pendingSign = null;
      _pairs.clear();
      _checked = false;
      _correct = false;
      _video = SignVideoController();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  Future<void> _close() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('بدك تطلع من تحديد المستوى؟'),
        content: const Text('التقدّم ما رح ينحفظ.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('كمّل')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('اطلع',
                  style: TextStyle(color: AppColors.errorDark))),
        ],
      ),
    );
    if (leave == true && mounted) {
      // طفل جديد طلع بدون نتيجة: بيبلّش من Stage 1 (والأخصائي بيقدر يعدّلها)
      final child = widget.isNewChild && widget.child.stage == null
          ? updateChild(widget.child.copyWith(stage: 1))
          : widget.child;
      _finishLevelCheck(context, child, widget.isNewChild);
    }
  }

  // ===== الهيكل =====

  @override
  Widget build(BuildContext context) {
    final (title, subtitle) = switch (_type) {
      ActivityType.wordMeaning => (
          'شو معنى هالإشارة؟',
          'اتفرّج عالإشارة، وبعدين اختار جوابك.'
        ),
      ActivityType.signRecognition => (
          'أي إشارة معناها «ماي»؟',
          'اتفرّج على كل فيديو واختار الإشارة الصح.'
        ),
      ActivityType.matching => (
          'وصّل الإشارة بالصورة',
          'اكبس على إشارة، وبعدين على صورتها.'
        ),
      ActivityType.feelings => (
          'كيف حاسس هالولد؟',
          'اتفرّج عالإشارة، وبعدين اختار الشعور.'
        ),
      ActivityType.fingerspelling => (
          'أي حرف هاد؟',
          'تهجئة الأصابع — اتطلّع على شكل الإيد.'
        ),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _topBar(),
              Expanded(
                child: ListView(
                  // كل نشاط بيبلّش من فوق
                  key: ValueKey('activity-$_index'),
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen, 4, AppSpacing.screen, 16),
                  children: [
                    Text(title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: _ink)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: _grey)),
                    Center(
                      child: TextButton.icon(
                        onPressed: _video.replaySlow,
                        icon: const Icon(Icons.lightbulb_outline,
                            size: 18, color: _purple),
                        label: const Text('بدك مساعدة؟',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, color: _purple)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    switch (_type) {
                      ActivityType.wordMeaning => _activity1(),
                      ActivityType.signRecognition => _activity2(),
                      ActivityType.matching => _activity3(),
                      ActivityType.feelings => _activity4(),
                      ActivityType.fingerspelling => _activity5(),
                    },
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen, 8, AppSpacing.screen, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSlide(
                  offset: _checked ? Offset.zero : const Offset(0, 0.4),
                  duration: const Duration(milliseconds: 250),
                  child: _checked ? _feedback() : const SizedBox.shrink(),
                ),
                if (_checked) const SizedBox(height: 10),
                _checked
                    ? _primaryButton(
                        _index == levelCheckActivities.length - 1
                            ? 'شوف النتيجة'
                            : 'التالي',
                        _next)
                    : _primaryButton(
                        'تأكّد من الجواب', _canCheck ? _check : null),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    final total = levelCheckActivities.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        children: [
          SizedBox(
            height: 48,
            child: Stack(
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    button: true,
                    label: 'إغلاق تحديد المستوى',
                    child: Material(
                      color: AppColors.surface,
                      shape: const CircleBorder(
                          side: BorderSide(color: AppColors.neutralLightActive)),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _close,
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(Icons.close,
                              size: AppSpacing.icon, color: _ink),
                        ),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('تحديد المستوى',
                          style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w700,
                              color: _tealDark)),
                      Text('${_index + 1} من $total',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _ink)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < total; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: i <= _index ? _teal : AppColors.neutralLightActive,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _feedback() {
    final text = _correct
        ? 'برافو عليك! 🎉'
        : _type == ActivityType.matching
            ? 'محاولة حلوة! وصّلت $_matchedRight من 3.'
            : 'محاولة حلوة! الجواب: $_answerLabel.';
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
      decoration: BoxDecoration(
        color: _correct ? AppColors.successLightHover : AppColors.warningLightHover,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          MascotView(
              size: 84,
              mood: _correct ? MascotMood.cheer : MascotMood.thinking,
              live: true,
              // غلط ← عبر بيحك راسه محتار (مش زعلان)
              gesture: _correct ? AbberGesture.cheer : null,
              gif: _correct ? null : 'confused'),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _correct
                        ? AppColors.successDark
                        : AppColors.warningDarkHover)),
          ),
        ],
      ),
    );
  }

  // ===== ألوان الخيار بعد الفحص =====

  /// (حدود، خلفية) للخيار حسب حالته
  (Color, Color) _optionColors(String id, String answer, Color normalBg) {
    if (_checked) {
      if (id == answer) return (AppColors.success, AppColors.successLightHover);
      if (id == _selected) return (AppColors.error, AppColors.errorLight);
      return (AppColors.neutralLightActive, AppColors.surface);
    }
    if (id == _selected) return (_teal, AppColors.primaryLight);
    return (AppColors.primaryLightActive, AppColors.surface);
  }

  Widget _checkBadge(Color color) => Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.surface, width: 2),
        ),
        child: const Icon(Icons.check, size: 13, color: Colors.white),
      );

  void _select(String id) {
    if (_checked) return;
    setState(() => _selected = id);
  }

  Widget _videoControls() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _smallButton('⟳ اتفرّج كمان مرة', false, _video.restart),
          const SizedBox(width: 10),
          _smallButton('🐢 بطيء (0.5x)', _video.slowMotion,
              () => setState(() => _video.slowMotion = !_video.slowMotion)),
        ],
      );

  Widget _smallButton(String text, bool on, VoidCallback onTap) => Semantics(
        button: true,
        toggled: text.contains('بطيء') ? on : null,
        label: text,
        child: Material(
          color: on ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: on ? _teal : AppColors.neutralLightActive),
              ),
              child: Text(text,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: on ? _tealDark : _ink)),
            ),
          ),
        ),
      );

  // ===== نشاط 1: معنى الإشارة =====
  Widget _activity1() => Column(
        children: [
          SignVideoPlayer(
            assetPath: signVideo(_a1Answer),
            controller: _video,
            semanticLabel: 'فيديو الإشارة',
          ),
          const SizedBox(height: 10),
          _videoControls(),
          const SizedBox(height: 16),
          _grid([for (final o in _a1) _wordOption(o, _a1Answer)]),
        ],
      );

  Widget _grid(List<Widget> items) => Column(
        children: [
          for (var r = 0; r < items.length; r += 2) ...[
            if (r > 0) const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: items[r]),
                  const SizedBox(width: 10),
                  Expanded(child: items[r + 1]),
                ],
              ),
            ),
          ],
        ],
      );

  Widget _wordOption(_Option o, String answer) {
    final (border, bg) = _optionColors(o.$1, answer, o.$4);
    final selected = _selected == o.$1;
    return Semantics(
      key: ValueKey('option-${o.$1}'),
      button: true,
      selected: selected,
      label: o.$2,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _select(o.$1),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border, width: selected ? 2 : 1.2),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: o.$4,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(o.$3, style: const TextStyle(fontSize: 24)),
                      ),
                      const SizedBox(height: 8),
                      Text(o.$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _ink)),
                    ],
                  ),
                ),
                if (selected && !_checked)
                  Positioned(right: -4, top: -4, child: _checkBadge(_teal)),
                if (_checked && o.$1 == answer)
                  Positioned(
                      right: -4, top: -4, child: _checkBadge(AppColors.success)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== نشاط 2: أي فيديو هو "Water" =====
  Widget _activity2() => Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primaryLightActive),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const Text('💧', style: TextStyle(fontSize: 28)),
                ),
                const SizedBox(width: 12),
                const Text('ماي',
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800, color: _ink)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _grid([
            for (var i = 0; i < _a2.length; i++) _videoOption(_a2[i], i),
          ]),
        ],
      );

  Widget _videoOption(_Option o, int i) {
    final (border, bg) = _optionColors(o.$1, _a2Answer, AppColors.surface);
    final selected = _selected == o.$1;
    final letter = _letterOf(i);
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: selected ? 2 : 1.2),
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        children: [
          // الكبس على الفيديو بيشغّله، والكبس تحت بيختار
          SignVideoPlayer(
            assetPath: signVideo(o.$1),
            controller: _video,
            compact: true,
            semanticLabel: 'فيديو الإشارة $letter',
          ),
          Semantics(
            key: ValueKey('option-${o.$1}'),
            button: true,
            selected: selected,
            label: 'اختيار الإشارة $letter',
            child: InkWell(
              onTap: () => _select(o.$1),
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 44,
                child: Row(
                  children: [
                    const SizedBox(width: 6),
                    Text(letter,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _ink)),
                    const Spacer(),
                    selected || (_checked && o.$1 == _a2Answer)
                        ? _checkBadge(_checked && o.$1 == _a2Answer
                            ? AppColors.success
                            : _checked
                                ? AppColors.error
                                : _teal)
                        : Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.neutral, width: 1.5),
                            ),
                          ),
                    const SizedBox(width: 6),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== نشاط 3: توصيل الإشارة بالصورة =====
  Widget _activity3() {
    // رقم ولون كل زوج حسب ترتيب التوصيل
    final order = _pairs.keys.toList();
    int? tagOfSign(String s) => order.contains(s) ? order.indexOf(s) : null;
    int? tagOfPicture(String p) {
      for (final e in _pairs.entries) {
        if (e.value == p) return order.indexOf(e.key);
      }
      return null;
    }

    Color? resultColor(String sign) {
      if (!_checked || !_pairs.containsKey(sign)) return null;
      return _pairs[sign] == sign ? AppColors.success : AppColors.error;
    }

    return Column(
      children: [
        for (var i = 0; i < _a3Pairs.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _matchSign(_a3Pairs[i].$1, tagOfSign(_a3Pairs[i].$1),
                      resultColor(_a3Pairs[i].$1)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _matchPicture(
                    _a3Pictures[i],
                    tagOfPicture(_a3Pictures[i].$1),
                    () {
                      // لون الصورة بعد الفحص حسب الإشارة اللي انوصلت فيها
                      for (final e in _pairs.entries) {
                        if (e.value == _a3Pictures[i].$1) {
                          return resultColor(e.key);
                        }
                      }
                      return null;
                    }(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _tapSign(String sign) {
    if (_checked) return;
    setState(() {
      if (_pairs.containsKey(sign)) {
        _pairs.remove(sign); // كبسة تانية = تراجع
      } else {
        _pendingSign = _pendingSign == sign ? null : sign;
      }
    });
  }

  void _tapPicture(String picture) {
    if (_checked) return;
    setState(() {
      final existing =
          _pairs.entries.where((e) => e.value == picture).map((e) => e.key);
      if (existing.isNotEmpty) {
        _pairs.remove(existing.first); // تراجع
      } else if (_pendingSign != null) {
        _pairs[_pendingSign!] = picture;
        _pendingSign = null;
      }
    });
  }

  Widget _tag(int? tag) => tag == null
      ? const SizedBox(width: 24, height: 24)
      : CircleAvatar(
          radius: 12,
          backgroundColor: _pairColors[tag % 3],
          child: Text('${tag + 1}',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white)),
        );

  Widget _matchSign(String sign, int? tag, Color? result) {
    final pending = _pendingSign == sign;
    final border = result ??
        (tag != null
            ? _pairColors[tag % 3]
            : pending
                ? _teal
                : AppColors.primaryLightActive);
    return Semantics(
      key: ValueKey('sign-$sign'),
      button: true,
      selected: pending || tag != null,
      label: 'فيديو الإشارة ${sign == 'eat' ? 1 : sign == 'sleep' ? 2 : 3}',
      child: Material(
        color: pending ? AppColors.primaryLight : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => _tapSign(sign),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: _minTap),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border, width: 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: IgnorePointer(
                    child: SignVideoPlayer(
                      assetPath: signVideo(sign),
                      controller: _video,
                      compact: true,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _tag(tag),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _matchPicture(_Option o, int? tag, Color? result) {
    final border = result ??
        (tag != null ? _pairColors[tag % 3] : AppColors.primaryLightActive);
    return Semantics(
      key: ValueKey('picture-${o.$1}'),
      button: true,
      selected: tag != null,
      label: o.$2,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => _tapPicture(o.$1),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: _minTap),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border, width: 2),
            ),
            child: Row(
              children: [
                _tag(tag),
                const SizedBox(width: 8),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: o.$4,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(o.$3, style: const TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(o.$2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _ink)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== نشاط 4: الشعور =====
  Widget _activity4() => Column(
        children: [
          SignVideoPlayer(
            assetPath: signVideo(_a4Answer),
            controller: _video,
            semanticLabel: 'فيديو إشارة الشعور',
          ),
          const SizedBox(height: 10),
          _videoControls(),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < _a4.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(child: _faceOption(_a4[i])),
              ],
            ],
          ),
        ],
      );

  Widget _faceOption(_Option o) {
    final (border, bg) = _optionColors(o.$1, _a4Answer, o.$4);
    final selected = _selected == o.$1;
    return Semantics(
      key: ValueKey('option-${o.$1}'),
      button: true,
      selected: selected,
      label: o.$2,
      child: InkWell(
        onTap: () => _select(o.$1),
        borderRadius: BorderRadius.circular(40),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                constraints:
                    const BoxConstraints(minWidth: _minTap, minHeight: _minTap),
                decoration: BoxDecoration(
                  color: bg == AppColors.surface ? o.$4 : bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: border, width: selected ? 3 : 1.5),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(o.$3, style: const TextStyle(fontSize: 30)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(o.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? _tealDark : _ink)),
          ],
        ),
      ),
    );
  }

  // ===== نشاط 5: الحرف =====
  Widget _activity5() => Column(
        children: [
          SignVideoPlayer(
            assetPath: signVideo('letter_$_a5Answer'),
            controller: _video,
            semanticLabel: 'فيديو تهجئة الأصابع',
          ),
          const SizedBox(height: 10),
          _videoControls(),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < _a5.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _letterOption(_a5[i])),
              ],
            ],
          ),
        ],
      );

  Widget _letterOption(_Option o) {
    final (border, bg) = _optionColors(o.$1, _a5Answer, o.$4);
    final selected = _selected == o.$1;
    return Semantics(
      key: ValueKey('option-${o.$1}'),
      button: true,
      selected: selected,
      label: 'حرف ${o.$2}',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _select(o.$1),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 72,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border, width: selected ? 2.5 : 1.2),
            ),
            alignment: Alignment.center,
            child: Text(o.$2,
                style: const TextStyle(
                    fontSize: 32, fontWeight: FontWeight.w800, color: _ink)),
          ),
        ),
      ),
    );
  }
}

// ===================================================================
// C) النتيجة — "Level Check Complete"
// ===================================================================

class LevelCheckResultsScreen extends StatelessWidget {
  const LevelCheckResultsScreen({
    super.key,
    required this.child,
    required this.results,
    this.isNewChild = true,
    this.seed,
  });

  final ChildProfile child;

  /// صح/غلط لكل نشاط بالترتيب
  final List<bool> results;
  final bool isNewChild;
  final int? seed;

  int get score => results.where((r) => r).length;

  void _goHome(BuildContext context) {
    selectChild(child);
    goToHomeTab(context);
  }

  @override
  Widget build(BuildContext context) {
    final stageNumber = stageForScore(score);
    final stage = learningStages[stageNumber - 1];
    final good = [
      for (var i = 0; i < results.length; i++)
        if (results[i]) activitySkill[levelCheckActivities[i]]!,
    ];
    final practice = [
      for (var i = 0; i < results.length; i++)
        if (!results[i]) activitySkill[levelCheckActivities[i]]!,
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Stack(
            children: [
              const Positioned.fill(child: IgnorePointer(child: _Dots())),
              ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen, 8, AppSpacing.screen, 24),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Semantics(
                      button: true,
                      label: 'إغلاق والرجوع للرئيسية',
                      child: IconButton(
                        icon: const Icon(Icons.close,
                            size: AppSpacing.icon, color: _ink),
                        onPressed: () => _goHome(context),
                      ),
                    ),
                  ),
                  const Center(
                      child: MascotView(size: 140, mood: MascotMood.cheer, live: true, gif: 'celebrate')),
                  const SizedBox(height: 14),
                  Text('شغل رهيب يا ${child.firstName}! 🎉',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _ink)),
                  const SizedBox(height: 6),
                  const Text('لقينا أحسن مكان تبلّش منه رحلتك.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: _grey)),
                  const SizedBox(height: 16),

                  // النتيجة
                  Semantics(
                    label: '$score من ${results.length} صح',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final r in results)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: CircleAvatar(
                              radius: 12,
                              backgroundColor:
                                  r ? _teal : AppColors.neutralLightActive,
                              child: r
                                  ? const Icon(Icons.check,
                                      size: 14, color: Colors.white)
                                  : null,
                            ),
                          ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text('$score من ${results.length} صح',
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _ink)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // المرحلة المقترحة
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: AppColors.primaryLightActive, width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('نقطة البداية',
                              style: TextStyle(
                                  fontSize: 11,
                                  letterSpacing: 0.8,
                                  fontWeight: FontWeight.w700,
                                  color: _purple)),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(stage.$4,
                                  size: AppSpacing.icon, color: _tealDark),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('المرحلة ${stage.$1} · ${stage.$2}',
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: _ink)),
                                  Text(stage.$3,
                                      style: const TextStyle(
                                          fontSize: 12, color: _grey)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _Roadmap(current: stageNumber),
                      ],
                    ),
                  ),
                  if (good.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text('شو عملت منيح',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _ink)),
                    const SizedBox(height: 8),
                    _chips(good, AppColors.successLightHover, AppColors.successDark),
                  ],
                  if (practice.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text('يلا نتدرّب أكتر',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _ink)),
                    const SizedBox(height: 8),
                    _chips(practice, AppColors.warningLightHover,
                        AppColors.warningDarkHover),
                  ],
                  const SizedBox(height: 24),
                  _primaryButton('يلا نتعلّم', () {
                    final updated =
                        updateChild(child.copyWith(stage: stageNumber));
                    _finishLevelCheck(context, updated, isNewChild);
                  }),
                  const SizedBox(height: 12),
                  _outlinedButton(
                    'حاول كمان مرة',
                    () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LevelCheckScreen(
                            child: child, isNewChild: isNewChild, seed: seed),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('أخصائيك بيقدر يعدّل المستوى بأي وقت.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: _grey)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chips(List<String> items, Color bg, Color fg) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final i in items)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(i,
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
            ),
        ],
      );
}

/// خريطة صغيرة للمراحل الثمانية، والمرحلة الحالية مميزة
class _Roadmap extends StatelessWidget {
  const _Roadmap({required this.current});
  final int current;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'المرحلة $current من ${learningStages.length}',
        child: Row(
          children: [
            for (var i = 1; i <= learningStages.length; i++) ...[
              if (i > 1)
                Expanded(
                  child: Container(
                    height: 2,
                    color: i <= current ? _teal : AppColors.neutralLightActive,
                  ),
                ),
              i == current
                  ? CircleAvatar(
                      radius: 12,
                      backgroundColor: _teal,
                      child: Text('$i',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                    )
                  : CircleAvatar(
                      radius: 5,
                      backgroundColor:
                          i < current ? _teal : AppColors.neutralLightActive,
                    ),
            ],
          ],
        ),
      );
}

/// نقاط ملوّنة ثابتة (كونفيتي)
class _Dots extends StatelessWidget {
  const _Dots();

  static const _pieces = [
    (0.06, 30.0, AppColors.primary, 8.0),
    (0.2, 80.0, AppColors.warning, 6.0),
    (0.3, 20.0, AppColors.secondary, 7.0),
    (0.72, 26.0, AppColors.error, 6.0),
    (0.84, 90.0, AppColors.primaryLightActive, 9.0),
    (0.9, 40.0, AppColors.secondaryLightActive, 6.0),
    (0.12, 150.0, AppColors.secondaryLightActive, 5.0),
    (0.88, 160.0, AppColors.warning, 5.0),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => Stack(
          children: [
            for (final p in _pieces)
              Positioned(
                left: c.maxWidth * p.$1,
                top: p.$2,
                child: CircleAvatar(radius: p.$4 / 2, backgroundColor: p.$3),
              ),
          ],
        ),
      );
}
