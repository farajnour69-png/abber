import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../models/child_progress.dart' show progressOf;
import '../../theme/app_colors.dart';
import '../../widgets/abber_button.dart';
import '../../widgets/feeling_mascot.dart';
import '../../widgets/mascot_image.dart' show MascotImage, feelingFacePath;
import '../../widgets/sign_video_player.dart';
import '../child_switcher_sheet.dart';
import 'kid_widgets.dart';

// ===================================================================
// مشغّل القصص (أفقي) + ألعاب المشاعر: اعرف الشعور، الغيمة، صندوق الأشياء اللي بحبها فيّ
// ===================================================================

const _mascot = 'assets/images/mascot';
const _deep = AppColors.primaryDarker;

/// مشهد قصة: رسمة + جملة (كل كلمة بتنكبس لتشوف إشارتها)
class StoryScene {
  const StoryScene(this.image, this.sentence);
  final String image, sentence;
}

enum StoryEnding { proudBox, bodyMap }

class StoryContent {
  const StoryContent({
    required this.id,
    required this.title,
    required this.scenes,
    required this.question,
    required this.hint,
    required this.ending,
    required this.gameButton,
  });
  final String id, title, question, hint, gameButton;
  final List<StoryScene> scenes;
  final StoryEnding ending;
}

// فيديو الراوي بالإشارة لكل مشهد: assets/videos/signs/story_<id>_<n>.mp4 (n من 1 لـ 5).
// سؤال النهاية ما إله فيديو.
const storyContents = {
  'layla': StoryContent(
    id: 'layla',
    title: 'ليلى والسمّاعة الزرقاء',
    scenes: [
      StoryScene('assets/images/stories/layla_1.jpg', 'لدى ليلى سمّاعة زرقاء، وكل يوم تغطيها بشعرها.'),
      StoryScene('assets/images/stories/layla_2.jpg', 'في الاستراحة، طيّر الهواء شعرها فظهرت السمّاعة.'),
      StoryScene('assets/images/stories/layla_3.jpg', 'أشارت صديقتها سلمى: «ما هذه؟ إنها جميلة!»'),
      StoryScene('assets/images/stories/layla_4.jpg', 'أرتها ليلى كيف تساعدها السمّاعة، وعلّمتها إشارة «أزرق».'),
      StoryScene('assets/images/stories/layla_5.jpg', 'في اليوم التالي، ربطت ليلى شعرها إلى الأعلى ومشت سعيدة.'),
    ],
    question: 'ما الشيء الذي تفخر به في نفسك؟',
    hint: 'اختر صورة',
    ending: StoryEnding.proudBox,
    gameButton: 'هيا نلعب: صندوق الأشياء التي أحبها في نفسي',
  ),
  'cloud': StoryContent(
    id: 'cloud',
    title: 'الغيمة التي تكبر',
    scenes: [
      StoryScene('assets/images/stories/cloud_1.jpg', 'أخذ أخو عمر سيارته دون أن يستأذن.'),
      StoryScene('assets/images/stories/cloud_2.jpg', 'شعر عمر بغيمة رمادية تكبر في صدره، وصارت يداه قبضتين.'),
      StoryScene('assets/images/stories/cloud_3.jpg', 'رأته أمه وأشارت: «خذ نفَسًا معي»'),
      StoryScene('assets/images/stories/cloud_4.jpg', 'تنفّسا ثلاث مرات ببطء، فصغرت الغيمة شيئًا فشيئًا.'),
      StoryScene('assets/images/stories/cloud_5.jpg', 'أشار عمر لأخيه: «أنا غاضب. أعدها من فضلك». فأعادها.'),
    ],
    question: 'أين تشعر بالغيمة عندما تغضب؟',
    hint: 'أشر إلى مكان في جسمك',
    ending: StoryEnding.bodyMap,
    gameButton: 'هيا نصغّر الغيمة معًا',
  ),
};

/// "صندوق الأشياء اللي بحبها فيّ": الخيارات (الاسم، الأيقونة)
const proudThings = [
  ('سمّاعتي', Icons.hearing_outlined),
  ('إشاراتي', Icons.back_hand_outlined),
  ('رسوماتي', Icons.palette_outlined),
  ('ضحكتي', Icons.sentiment_satisfied_alt_outlined),
  ('أصدقائي', Icons.people_outline),
  ('قصصي', Icons.menu_book_outlined),
];

/// اللي اختاره الطفل لصندوقه (اسم الطفل ← الأشياء). TODO: Firestore (children/{id}/activity)
final proudBoxes = ValueNotifier<Map<String, List<String>>>({});

Widget _roundIcon(IconData icon, String label, VoidCallback? onTap, {bool filled = false, double size = 48}) => Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? 0.35 : 1,
        child: Material(
          color: filled ? AppColors.primary : AppColors.surface,
          shape: CircleBorder(side: filled ? BorderSide.none : const BorderSide(color: AppColors.primaryLightHover)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: size,
              child: Icon(icon, color: filled ? Colors.white : AppColors.textDark),
            ),
          ),
        ),
      ),
    );

Widget _primaryWide(String text, VoidCallback? onTap) =>
    AbberButton(text, onTap: onTap, size: AbberButtonSize.medium);

// ===================================================================
// مشغّل القصة
// ===================================================================

class StoryPlayerScreen extends StatefulWidget {
  const StoryPlayerScreen({super.key, required this.child, required this.storyId});
  final ChildProfile child;
  final String storyId;

  @override
  State<StoryPlayerScreen> createState() => _StoryPlayerScreenState();
}

class _StoryPlayerScreenState extends State<StoryPlayerScreen> {
  int _scene = 0;
  String? _picked;
  final _video = SignVideoController();

  StoryContent get _s => storyContents[widget.storyId]!;
  bool get _question => _scene >= _s.scenes.length;

  @override
  void initState() {
    super.initState();
    // القصة أفقية زي التصميم
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _video.dispose();
    super.dispose();
  }

  bool _counted = false;

  void _go(int i) {
    setState(() {
      _scene = i;
      _picked = null;
    });
    // وصل لسؤال النهاية = شاف القصة للآخر (مرة وحدة لكل فتحة)
    if (_question && !_counted) {
      _counted = true;
      progressOf(widget.child).finishStory();
    }
  }

  /// الكلمة ← إشارتها
  void _showWord(String word) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.surface,
        builder: (_) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(word, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 160,
                  child: SignVideoPlayer(assetPath: 'assets/videos/signs/word_$word.mp4', semanticLabel: 'إشارة $word'),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _sentence(String text) {
    final words = text.split(' ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x1F18274B), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 5,
            children: [
              for (final w in words)
                GestureDetector(
                  onTap: () => _showWord(w.replaceAll(RegExp(r'[«»،.:!؟?]'), '')),
                  child: Text(w,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                ),
            ],
          ),
          const SizedBox(height: 2),
          const Text('اضغط على أي كلمة لترى إشارتها', style: TextStyle(fontSize: 11, color: kidGrey)),
        ],
      ),
    );
  }

  Widget _narrator() => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: _deep,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: SignVideoPlayer(
                  key: ValueKey('narrator-${_s.id}-$_scene'),
                  assetPath: 'assets/videos/signs/story_${_s.id}_${_scene + 1}.mp4',
                  controller: _video,
                  semanticLabel: 'الراوي بالإشارة',
                ),
              ),
              PositionedDirectional(
                end: 12,
                bottom: 12,
                child: _roundIcon(Icons.refresh_rounded, 'إعادة الإشارة', _video.restart, size: 36),
              ),
            ],
          ),
        ),
      );

  Widget _proudChoices() => Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (name, icon) in proudThings.take(4))
            _choiceCard(name, icon, _picked == name, () => setState(() => _picked = name), width: 92),
        ],
      );

  Widget _bodyMap() {
    Widget tag(String t) {
      final on = _picked == t;
      return Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          onTap: () => setState(() => _picked = t),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: on ? AppColors.error : Colors.transparent),
            ),
            child: Text(t,
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, color: on ? AppColors.errorDark : AppColors.neutralDarkActive)),
          ),
        ),
      );
    }

    return SizedBox(
      width: 300,
      height: 150,
      child: Stack(
        children: [
          Positioned(left: 98, top: 0, width: 104, height: 150, child: Image.asset('$_mascot/pose_palm.png')),
          Positioned(left: 205, top: 14, child: tag('رأسي')),
          Positioned(left: 205, top: 66, child: tag('صدري')),
          Positioned(left: 205, top: 108, child: tag('بطني')),
          Positioned(left: 30, top: 66, child: tag('يداي')),
        ],
      ),
    );
  }

  void _toGame() {
    final next = _s.ending == StoryEnding.proudBox
        ? ProudBoxGameScreen(child: widget.child, preselected: _picked)
        : CloudBreathingScreen(child: widget.child);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) {
    final n = _s.scenes.length;
    final main = _question
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: _s.ending == StoryEnding.proudBox ? AppColors.warningLight : AppColors.errorLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_s.question,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                  const SizedBox(height: 4),
                  Text(_s.hint, style: const TextStyle(fontSize: 11, color: kidGrey)),
                  const SizedBox(height: 12),
                  _s.ending == StoryEnding.proudBox ? _proudChoices() : _bodyMap(),
                ],
              ),
            ),
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(_s.scenes[_scene].image, fit: BoxFit.cover, semanticLabel: _s.scenes[_scene].sentence),
          );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth > c.maxHeight;
            // سؤال النهاية ما إله فيديو راوي ← السؤال بياخد العرض كله
            final row = _question
                ? main
                : wide
                ? Row(
                    children: [
                      Expanded(child: main),
                      const SizedBox(width: 16),
                      SizedBox(width: c.maxWidth * 0.3, child: _narrator()),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(flex: 3, child: main),
                      const SizedBox(height: 12),
                      Expanded(flex: 2, child: _narrator()),
                    ],
                  );
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: wide ? 40 : 16, vertical: 12),
              child: Column(
                children: [
                  // البار الفوقاني: النقاط + المشهد، العنوان، إغلاق
                  Row(
                    children: [
                      _roundIcon(Icons.close_rounded, 'إغلاق القصة', () => Navigator.pop(context), size: 40),
                      Expanded(
                        child: Text(_s.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textDark)),
                      ),
                      Text(_question ? 'سؤال النهاية' : 'المشهد ${_scene + 1} من $n',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.neutralDarkActive)),
                      const SizedBox(width: 8),
                      for (var i = 0; i < n; i++)
                        Container(
                          width: i == _scene ? 20 : 8,
                          height: 8,
                          margin: const EdgeInsetsDirectional.only(start: 4),
                          decoration: BoxDecoration(
                            color: i <= _scene ? AppColors.primary : AppColors.neutralLightActive,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(child: row),
                  const SizedBox(height: 12),
                  if (_question)
                    _primaryWide(_s.gameButton, _picked == null ? null : _toGame)
                  else
                    Row(
                      children: [
                        _roundIcon(Icons.chevron_left_rounded, 'المشهد السابق', _scene == 0 ? null : () => _go(_scene - 1)),
                        const SizedBox(width: 12),
                        Expanded(child: _sentence(_s.scenes[_scene].sentence)),
                        const SizedBox(width: 12),
                        _roundIcon(Icons.chevron_right_rounded, 'المشهد التالي', () => _go(_scene + 1), filled: true),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// كرت خيار (أيقونة بدائرة + اسم + علامة صح)
Widget _choiceCard(String name, IconData icon, bool on, VoidCallback onTap, {double? width}) => Semantics(
      button: true,
      selected: on,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: width,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? AppColors.primary : AppColors.neutralLightActive, width: on ? 2 : 1),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.secondaryLight,
                      child: Icon(icon, color: AppColors.secondary),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                ],
              ),
              if (on)
                const PositionedDirectional(
                  start: -2,
                  top: -6,
                  child: CircleAvatar(
                    radius: 11,
                    backgroundColor: AppColors.primary,
                    child: Icon(Icons.check, size: 14, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

/// هيدر الألعاب: رجوع + عنوان
class _GameHeader extends StatelessWidget {
  const _GameHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
        child: Row(
          children: [
            KidRoundButton(icon: Icons.chevron_left_rounded, label: 'رجوع', onTap: () => Navigator.pop(context)),
            Expanded(
              child: Text(title,
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppColors.textDark)),
            ),
            const SizedBox(width: 44),
          ],
        ),
      );
}

Future<void> _celebrate(BuildContext context, String title, String text) => showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title, textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('$_mascot/pose_celebrate.png', height: 110),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('رائع! 💙'))],
      ),
    );

// ===================================================================
// صندوق الأشياء اللي بحبها فيّ
// ===================================================================

class ProudBoxGameScreen extends StatefulWidget {
  const ProudBoxGameScreen({super.key, required this.child, this.preselected});
  final ChildProfile child;
  final String? preselected;

  @override
  State<ProudBoxGameScreen> createState() => _ProudBoxGameScreenState();
}

class _ProudBoxGameScreenState extends State<ProudBoxGameScreen> {
  static const _max = 3;
  late final _chosen = <String>[?widget.preselected];

  void _toggle(String t) => setState(() {
        if (!_chosen.remove(t) && _chosen.length < _max) _chosen.add(t);
      });

  Future<void> _save() async {
    proudBoxes.value = {...proudBoxes.value, widget.child.name: List.of(_chosen)};
    progressOf(widget.child).finishGame();
    await _celebrate(context, 'صندوقك جاهز! 🎁', 'وضعت ${_chosen.join(' و')} في صندوقك. أنت مميّز!');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: KidBackground(
          child: SafeArea(
            child: Column(
              children: [
                const _GameHeader('صندوق الأشياء التي أحبها في نفسي'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    children: [
                      const Text('اختر 3 أشياء تحبها في نفسك، وضعها في الصندوق',
                          style: TextStyle(fontSize: 13, color: AppColors.textDark)),
                      const SizedBox(height: 14),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.5,
                        children: [
                          for (final (name, icon) in proudThings)
                            _choiceCard(name, icon, _chosen.contains(name), () => _toggle(name)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.neutralLightActive),
                        ),
                        child: Row(
                          children: [
                            Image.asset('$_mascot/pose_mystery_box.png', width: 52, height: 52),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('صندوقي',
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                                Text('اخترت ${_chosen.length} من $_max',
                                    style: const TextStyle(fontSize: 11, color: kidGrey)),
                              ],
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Wrap(
                                alignment: WrapAlignment.end,
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final t in _chosen)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                      decoration: BoxDecoration(
                                          color: AppColors.primaryLight, borderRadius: BorderRadius.circular(999)),
                                      child: Text(t,
                                          style: const TextStyle(fontSize: 11, color: AppColors.primaryDarkHover)),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _primaryWide('ضعها في الصندوق', _chosen.isEmpty ? null : _save),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

// ===================================================================
// اعرف الشعور: 3 جولات
// 1 و 2: رفيقي بيتحرك بشعور، والطفل بيعرف شو هو (4 خيارات)
// 3: موقف ← الطفل بيخبر بشو بيشعر هو (كل الأجوبة صح، ورفيقي بيشاركه شعوره)
// ===================================================================

/// (المفتاح، الاسم بالفصحى، شرح لما يجاوب صح)
const _feelings = [
  ('happy', 'سعيد', 'أحسنت! رفيقي سعيد. عندما نفرح نبتسم ونضحك.'),
  ('sad', 'حزين', 'أحسنت! رفيقي حزين. عندما نحزن قد نبكي أو نحتاج إلى حضن.'),
  ('angry', 'غاضب', 'أحسنت! رفيقي غاضب. عندما نغضب نتنفّس ببطء.'),
  ('worried', 'قلق', 'أحسنت! رفيقي قلق. عندما نقلق نتحدّث مع من نحب.'),
  ('scared', 'خائف', 'أحسنت! رفيقي خائف. عندما نخاف نذهب إلى من يحمينا.'),
  ('calm', 'هادئ', 'أحسنت! رفيقي هادئ. ما أجمل أن نكون هادئين!'),
];

/// الجولة الثالثة: مواقف من يوم الطفل
const feelingScenarios = [
  'انكسرت لعبتك المفضّلة.',
  'جاء صديقك ليلعب معك.',
  'أخذ أخوك قلمك دون أن يستأذن.',
  'غدًا أول يوم لك في مدرسة جديدة.',
  'سمعت صوت رعد قوي في الليل.',
  'جلست مع عائلتك تستمعون إلى قصة.',
];

/// ردّ رفيقي على شعور الطفل بالجولة الثالثة
const _feelingReplies = {
  'happy': 'جميل! الفرح شعور رائع، شاركه مع من تحب.',
  'calm': 'رائع أنك هادئ. الهدوء يساعدنا على التفكير.',
  'sad': 'من الطبيعي أن نحزن. يمكنك أن تطلب حضنًا من شخص تحبه.',
  'angry': 'من الطبيعي أن نغضب. لنتنفّس معًا ببطء: شهيق… زفير.',
  'worried': 'شكرًا لأنك أخبرتني. تحدّث مع شخص تثق به.',
  'scared': 'لا بأس أن نخاف. اذهب إلى شخص كبير يحميك.',
};

class KnowFeelingGameScreen extends StatefulWidget {
  const KnowFeelingGameScreen({super.key, required this.child, this.seed});
  final ChildProfile child;

  /// لاختيار الجولات (الاختبارات بتثبّته). null = عشوائي كل مرة
  final int? seed;

  /// عدد الجولات (2 تخمين + موقف)
  static const rounds = 3;

  @override
  State<KnowFeelingGameScreen> createState() => _KnowFeelingGameScreenState();
}

class _KnowFeelingGameScreenState extends State<KnowFeelingGameScreen> {
  late final _rand = Random(widget.seed);

  /// شعوري رفيقي بالجولتين الأولى والتانية (مختلفين)
  late final List<(String, String, String)> _guess = ([..._feelings]..shuffle(_rand)).take(2).toList();
  late final String _scenario = feelingScenarios[_rand.nextInt(feelingScenarios.length)];
  late final List<List<(String, String, String)>> _options = [
    for (final f in _guess)
      ([f, ...([for (final o in _feelings) if (o.$1 != f.$1) o]..shuffle(_rand)).take(3)]..shuffle(_rand)),
  ];

  int _round = 0, _score = 0, _replay = 0;
  String? _answer;

  bool get _isScenario => _round == 2;
  (String, String, String)? get _target => _isScenario ? null : _guess[_round];

  /// الجولة 1 و 2: الجواب الصح. الجولة 3: أي شعور
  bool get _done => _isScenario ? _answer != null : _answer == _target!.$1;

  void _pick(String key) {
    if (!_isScenario && _done) return;
    setState(() {
      _answer = key;
      _replay++;
      if (!_isScenario && key == _target!.$1) _score++;
    });
    if (!_isScenario && key == _target!.$1) progressOf(widget.child).correctFeelingAnswer();
  }

  Future<void> _next() async {
    if (_round < KnowFeelingGameScreen.rounds - 1) {
      setState(() {
        _round++;
        _answer = null;
        _replay++;
      });
      return;
    }
    progressOf(widget.child).finishGame();
    await _celebrate(context, 'أنهيت اللعبة! 🎉',
        'عرفت شعور رفيقي $_score من 2، وأخبرتنا بما تشعر. أحسنت!');
    if (mounted) Navigator.pop(context);
  }

  /// شو بيعمل رفيقي هلأ: بيعيش شعور السؤال، وبالموقف بيشارك الطفل شعوره
  String get _mascotFeeling => _isScenario ? (_answer ?? 'wave') : _target!.$1;

  Widget _option((String, String, String) o) {
    final picked = _answer == o.$1;
    final good = _isScenario || o.$1 == _target!.$1;
    return Semantics(
      button: true,
      label: o.$2,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => _pick(o.$1),
        child: Container(
          decoration: BoxDecoration(
            color: picked ? (good ? AppColors.successLight : AppColors.errorLight) : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: picked ? (good ? AppColors.success : AppColors.error) : AppColors.neutralLightActive,
              width: picked ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(feelingFacePath(o.$1), width: 30, height: 30, cacheWidth: 90),
              const SizedBox(width: 8),
              Text(o.$2, style: const TextStyle(fontSize: 15, color: AppColors.textDark)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = _isScenario ? _feelings : _options[_round];
    final right = _done;
    final reply = _answer == null
        ? null
        : _isScenario
            ? _feelingReplies[_answer]!
            : right
                ? _target!.$3
                : 'اقتربت! حاول مرة أخرى 💙';
    return Scaffold(
      body: KidBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              Row(
                children: [
                  KidRoundButton(icon: Icons.close_rounded, label: 'إغلاق', onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('الجولة ${_round + 1} من ${KnowFeelingGameScreen.rounds}',
                            style: const TextStyle(fontSize: 11, color: kidGrey)),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: (_round + 1) / KnowFeelingGameScreen.rounds,
                            minHeight: 8,
                            backgroundColor: AppColors.secondaryLight,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(_isScenario ? 'وأنت، بماذا تشعر؟' : 'بماذا يشعر رفيقي؟',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textDark)),
              const SizedBox(height: 12),
              if (_isScenario)
                Container(
                  key: const ValueKey('feeling-scenario'),
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_stories_outlined, color: AppColors.secondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('تخيّل: $_scenario',
                            style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.textDark)),
                      ),
                    ],
                  ),
                ),
              // رفيقي بيتحرك بالشعور
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.neutralLightActive),
                ),
                child: Center(
                  child: FeelingMascot(
                    key: const ValueKey('game-mascot'),
                    feeling: _mascotFeeling,
                    size: 170,
                    replay: _replay,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.4,
                children: [for (final o in options) _option(o)],
              ),
              const SizedBox(height: 16),
              if (reply != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: right ? AppColors.successLight : AppColors.warningLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Image.asset(MascotImage.path(right ? 'face_laugh' : 'face_calm'),
                          width: 44, height: 44, cacheWidth: 132),
                      const SizedBox(width: 10),
                      Expanded(child: Text(reply, style: const TextStyle(fontSize: 13, color: AppColors.textDark))),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              _primaryWide(_round == KnowFeelingGameScreen.rounds - 1 ? 'إنهاء' : 'الجولة التالية',
                  right ? _next : null),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================================================================
// الغيمة: الغيمة سودة وزعلانة (بتشتّي). الطفل بيضغط عليها ومكمّل ضاغط
// = شهيق ← بتكبر. بيشيل إيده = زفير ← بتصغر. كل نفَس كامل بيفتّح لونها
// شوي، لحد ما تصير بيضا وتطلع الشمس.
// ===================================================================

class CloudBreathingScreen extends StatefulWidget {
  const CloudBreathingScreen({super.key, required this.child});
  final ChildProfile child;

  /// عدد الأنفاس لحد ما الغيمة تصير بيضا
  static const breaths = 5;

  /// مدة الشهيق (وكمان الزفير) لما الغيمة تكبر/تصغر للآخر
  static const breathTime = Duration(seconds: 4);

  /// أقل نسبة شهيق بتنحسب نفَس (أقل من هيك: "خلّيك ضاغط أطول")
  static const minInhale = 0.6;

  /// لون الغيمة بعد كل نفَس: سودة ← رمادي ← فاتح ← بيضا
  static const colors = [
    Color(0xFF3A3F4B),
    Color(0xFF59606E),
    Color(0xFF7E8695),
    Color(0xFFA9B2BF),
    Color(0xFFD3DAE2),
    Color(0xFFFFFFFF),
  ];

  @override
  State<CloudBreathingScreen> createState() => _CloudBreathingScreenState();
}

enum _Breath { idle, inhale, exhale }

class _CloudBreathingScreenState extends State<CloudBreathingScreen> with SingleTickerProviderStateMixin {
  /// حجم النفَس: 0 = فاضي، 1 = أكبر شي
  late final _size = AnimationController(vsync: this, duration: CloudBreathingScreen.breathTime)
    ..addListener(() => setState(() {}))
    ..addStatusListener(_onStatus);
  _Breath _state = _Breath.idle;
  int _done = 0;
  bool _counting = false; // الشهيق كان كافي ← لما الزفير يخلص بينحسب نفَس
  bool _tooShort = false;

  bool get _finished => _done >= CloudBreathingScreen.breaths;

  @override
  void dispose() {
    _size.dispose();
    super.dispose();
  }

  void _inhale() {
    if (_finished) return;
    HapticFeedback.lightImpact();
    setState(() {
      _state = _Breath.inhale;
      _tooShort = false;
    });
    _size.animateTo(1, duration: CloudBreathingScreen.breathTime * (1 - _size.value), curve: Curves.linear);
  }

  void _exhale() {
    if (_state != _Breath.inhale) return;
    final enough = _size.value >= CloudBreathingScreen.minInhale;
    setState(() {
      _state = _Breath.exhale;
      _counting = enough;
      _tooShort = !enough;
    });
    _size.animateBack(0, duration: CloudBreathingScreen.breathTime * _size.value, curve: Curves.linear);
  }

  void _onStatus(AnimationStatus s) {
    if (s != AnimationStatus.dismissed || _state != _Breath.exhale) return;
    setState(() {
      _state = _Breath.idle;
      if (_counting) _done++;
      _counting = false;
    });
    if (_finished) progressOf(widget.child).finishBreathing();
  }

  String get _title {
    if (_finished) return 'أحسنت! صارت الغيمة بيضاء ☀️';
    return switch (_state) {
      _Breath.inhale => 'شهيق… أدخل الهواء من أنفك',
      _Breath.exhale => 'زفير… أخرج الهواء ببطء',
      _Breath.idle => _tooShort ? 'استمر بالضغط مدة أطول قليلًا 😊' : 'اضغط على الغيمة واستمر بالضغط',
    };
  }

  String get _hint => _finished
      ? 'توقّف المطر وأشرقت الشمس'
      : _state == _Breath.idle
          ? 'خذ نفَسًا وأنت تضغط، وأخرجه عندما ترفع يدك'
          : 'يصبح لون الغيمة أفتح مع كل نفَس';

  @override
  Widget build(BuildContext context) {
    final v = _size.value;
    final colors = CloudBreathingScreen.colors;
    final calm = _done / CloudBreathingScreen.breaths; // 0 زعلانة ← 1 رايقة
    // الثانية الحالية من الشهيق/الزفير (1..4)
    final secs = (v * CloudBreathingScreen.breathTime.inSeconds).ceil().clamp(1, CloudBreathingScreen.breathTime.inSeconds);
    return Scaffold(
      body: KidBackground(
        child: Stack(
          children: [
            // السما غامقة شوي وبتفتح مع كل نفَس
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 800),
                  color: const Color(0xFF2E3440).withValues(alpha: 0.28 * (1 - calm)),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  const _GameHeader('الغيمة'),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      children: [
                        Text(_title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                        Text(_hint, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: kidGrey)),
                        const SizedBox(height: 16),
                        _cloud(v, secs, calm),
                        const SizedBox(height: 12),
                        // الأنفاس: كل دائرة بلون الغيمة بعد هالنفَس
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < CloudBreathingScreen.breaths; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 400),
                                margin: const EdgeInsets.symmetric(horizontal: 5),
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i < _done ? colors[i + 1] : Colors.transparent,
                                  border: Border.all(
                                      color: i < _done ? AppColors.primary : AppColors.neutralLightActive, width: 2),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                            _finished
                                ? 'أكملت ${CloudBreathingScreen.breaths} أنفاس'
                                : 'النفَس ${_done + 1} من ${CloudBreathingScreen.breaths}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12, color: AppColors.primaryDarkHover)),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.neutralLightActive),
                                ),
                                child: Text(_finished ? 'أنت هادئ ومرتاح الآن 💙' : 'أنا معك، تنفّس ببطء 💙',
                                    style: const TextStyle(fontSize: 13, color: AppColors.textDark)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Image.asset('$_mascot/pose_breathe.png', width: 64, height: 64),
                          ],
                        ),
                        if (_finished) ...[
                          const SizedBox(height: 16),
                          Center(
                            child: AbberButton.secondary('انتهيت',
                                onTap: () => Navigator.pop(context),
                                size: AbberButtonSize.medium,
                                expand: false),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// الغيمة: بتكبر مع الشهيق وبتصغر مع الزفير، لونها حسب الأنفاس، والشتوة بتخف
  Widget _cloud(double v, int secs, double calm) {
    final colors = CloudBreathingScreen.colors;
    final dark = colors[_done.clamp(0, colors.length - 1)];
    // بنص النفَس اللون بيقرّب من اللون الجاي (بيحس إنها عم تفتح)
    final next = colors[(_done + 1).clamp(0, colors.length - 1)];
    final color = _state == _Breath.idle ? dark : Color.lerp(dark, next, v * 0.5)!;
    final hex = color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2);
    final textColor = color.computeLuminance() > 0.5 ? AppColors.textDark : Colors.white;
    return Semantics(
      button: true,
      label: _finished ? 'صارت الغيمة بيضاء' : 'الغيمة. اضغط مطوّلًا للشهيق، وارفع يدك للزفير',
      excludeSemantics: true,
      child: Listener(
        key: const ValueKey('breath-cloud'),
        onPointerDown: (_) => _inhale(),
        onPointerUp: (_) => _exhale(),
        onPointerCancel: (_) => _exhale(),
        child: SizedBox(
          height: 280,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // الشمس بتطلع ورا الغيمة كل ما ترتاح
              Positioned(
                top: 6,
                right: 40,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 800),
                  opacity: calm,
                  child: const Icon(Icons.wb_sunny_rounded, size: 72, color: Color(0xFFFFC94D)),
                ),
              ),
              // الشتوة: كل ما الغيمة تفتح بتخف
              for (final (dx, dy) in const [(-60.0, 70.0), (-20.0, 92.0), (25.0, 78.0), (62.0, 96.0)])
                Transform.translate(
                  offset: Offset(dx, dy + 6 * v),
                  child: Opacity(
                    opacity: (1 - calm) * 0.8,
                    child: const Icon(Icons.water_drop_rounded, size: 18, color: Color(0xFF7FB3E6)),
                  ),
                ),
              Transform.scale(
                key: const ValueKey('cloud-scale'),
                scale: 0.72 + 0.48 * v,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SvgPicture.string(
                      _cloudSvg.replaceFirst('#777777', '#$hex'),
                      width: 220,
                      height: 138,
                      fit: BoxFit.contain,
                    ),
                    if (!_finished && _state != _Breath.idle)
                      Padding(
                        padding: const EdgeInsets.only(top: 22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_state == _Breath.inhale ? 'شهيق' : 'زفير',
                                style: TextStyle(fontSize: 16, color: textColor)),
                            Text('$secs', style: TextStyle(fontSize: 34, height: 1.1, color: textColor)),
                          ],
                        ),
                      )
                    else if (!_finished)
                      Padding(
                        padding: const EdgeInsets.only(top: 22),
                        child: Icon(Icons.touch_app_rounded, size: 34, color: textColor),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شكل الغيمة (نفس assets/images/kid_nav/cloud.svg) بلون بنغيّره
const _cloudSvg = '<svg width="30" height="18.75" viewBox="0 0 30 18.75" fill="none" xmlns="http://www.w3.org/2000/svg">'
    '<path d="M15 0C18.0785 0 20.7214 1.85579 21.877 4.50879C21.9839 4.50311 22.0918 4.5 22.2002 4.5C25.5138 4.5001 28.2002 7.18636 28.2002 10.5C28.2002 10.8098 28.1761 11.114 28.1309 11.4111C28.2556 11.6237 28.3641 11.8466 28.4561 12.0781C29.3765 12.5904 30 13.572 30 14.7002C29.9999 16.357 28.6568 17.7002 27 17.7002C26.9821 17.7002 26.9642 17.6986 26.9463 17.6982C26.1155 18.3557 25.0666 18.75 23.9248 18.75H6.0752C4.9269 18.75 3.87212 18.3518 3.03906 17.6875C1.33872 17.5544 0.000200863 16.1349 0 14.4004C0 13.0955 0.75734 11.9671 1.85645 11.4316C2.02832 11.1355 2.22982 10.8588 2.45801 10.6064C2.83469 8.04872 5.00454 6.07536 7.64941 6.00293C8.34319 2.57811 11.3705 2.25815e-07 15 0Z" fill="#777777" stroke="#E1E6EC" stroke-width="0.3"/>'
    '<path opacity="0.35" d="M12.7085 1.91116C12.9785 1.80542 13.2831 1.93854 13.3888 2.20852C13.4945 2.4785 13.3614 2.78305 13.0914 2.88879C12.3778 3.16827 11.7377 3.60735 11.2198 4.17229C10.7019 4.73722 10.3201 5.41307 10.1036 6.14822C10.0217 6.42634 9.72986 6.58546 9.45173 6.50359C9.17361 6.42169 9.01449 6.12986 9.09636 5.85173C9.35809 4.96294 9.8197 4.14571 10.4458 3.46272C11.0718 2.77975 11.8458 2.24903 12.7085 1.91116Z" fill="white"/>'
    '</svg>';
