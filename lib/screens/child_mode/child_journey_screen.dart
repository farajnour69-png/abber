import '../../models/helper_chat.dart';
import 'dart:ui';

import 'package:flutter/material.dart';
import '../../models/child_progress.dart';
import '../../theme/app_colors.dart';
import '../../widgets/abber_mascot.dart';
import '../../widgets/mascot_image.dart';
import '../../widgets/mascot_view.dart';
import '../child_switcher_sheet.dart';
import 'feelings_sheets.dart';
import 'kid_home.dart';
import 'kid_tabs.dart';
import 'sign_item_view.dart';
import 'kid_widgets.dart';
import 'lesson_screen.dart';
import 'review_screen.dart';
import 'rewards_tab.dart';
import 'sleep_screen.dart';
import 'kid_tips.dart';

/// بيت وضع الطفل: الرئيسية (حكايات، يلا نلعب، رحلتي) + خريطة رحلة الحروف + التابات
class ChildJourneyScreen extends StatefulWidget {
  const ChildJourneyScreen({super.key, required this.child, this.openMap = false});
  final ChildProfile child;

  /// يفتح على خريطة الرحلة مباشرة (بدل الرئيسية)
  final bool openMap;

  @override
  State<ChildJourneyScreen> createState() => _ChildJourneyScreenState();
}

class _ChildJourneyScreenState extends State<ChildJourneyScreen>
    with TickerProviderStateMixin {
  int _tab = 0;
  bool _blur = false;

  /// بتاب الرئيسية: الخريطة ظاهرة (رحلتي) ولا الكروت
  late bool _showMap = widget.openMap;

  /// المحادثة للأطفال من 10 سنين وفوق بس (زي التصميم)
  /// المحادثة لكل الأعمار (الصغار بملصقات بس، شوف [childCanType])
  bool get _chatOn => true;

  /// طلع من التطبيق ورجع ← وضع السكون
  late final ChildModeSleepWatcher _sleep;
  final _currentKey = GlobalKey();
  final _scroll = ScrollController();

  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final _celebrate = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  /// المحطة اللي انفتحت جديد ('L3' حرف، 'R0' مراجعة) للاحتفال الصغير
  String? _celebrated;

  /// وين عبر الحي (3D): فوق جنب الترحيب، عم ينطّ، أو قاعد عالمحطة الحالية.
  /// بعد ما يخلص الطفل محطة، عبر بينطّ من فوق للمحطة الجاية وبيضل هناك.
  _AbberAt _abberAt = _AbberAt.header;

  /// عدد مرات النزول عالمحطة (الفقاعة بتنكتب من جديد مع كل نزلة)
  int _landings = 0;
  final _headerMascotKey = GlobalKey();
  final _stationMascotKey = GlobalKey();
  final _viewportKey = GlobalKey();
  OverlayEntry? _flight;

  /// عبر المحطة كامل جوّا الخريطة؟ (Unity بينرسم فوق التطبيق، فلما يطلع برّا
  /// بنعرض صورته الثابتة عشان ما يغطّي الهيدر أو البار التحتاني)
  bool _stationVisible = true;

  ChildProfile get _c => widget.child;
  ChildProgress get _p => progressOf(_c);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_checkStationVisible);
    _sleep = ChildModeSleepWatcher(() {
      if (mounted) sendChildModeToSleep(context, widget.child);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_showMap) _scrollToCurrent(animate: false);
      // أول فتحة باليوم بس (أو إذا اختار "Maybe later")
      if (_p.todayCheckIn == null) await _askFeelings();
      if (_showMap) await _mapTip();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (kidMotionOn(context)) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _flight?.remove();
    _sleep.dispose();
    _pulse.dispose();
    _celebrate.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToCurrent({bool animate = true}) {
    final ctx = _currentKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(ctx,
        alignment: 0.45,
        duration: animate ? const Duration(milliseconds: 400) : Duration.zero);
  }

  Future<void> _askFeelings() async {
    if (!mounted) return;
    setState(() => _blur = true);
    final feeling = await showFeelingsSheet(context, _c);
    if (feeling != null && mounted) {
      final checkIn = _p.addCheckIn(_c.name, feeling);
      if (negativeFeelings.contains(feeling)) {
        final r = await showTopicSheet(context,
            checkIn: checkIn, therapistFirstName: _chatOn ? therapistFirstNameOf(_c) : null);
        if (r == TopicResult.talk && mounted) setState(() => _tab = _chatOn ? 2 : 3);
      }
    }
    if (mounted) setState(() => _blur = false);
  }

  void _hint(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openLetter(int i) async {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    if (!_p.letterUnlocked(i)) {
      _hint(i <= _p.completedLetters && _p.reviewNeededBefore(i)
          ? 'أنهِ المراجعة أولًا ليُفتح هذا الحرف! ⭐'
          : 'أنهِ الحروف التي قبله ليُفتح! 🔒');
      return;
    }
    final r = await Navigator.push<JourneyExit>(
      context,
      MaterialPageRoute(builder: (_) => LessonScreen(child: _c, letterIndex: i)),
    );
    await _afterStep(r);
  }

  Future<void> _openReview(int k) async {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    if (!_p.reviewUnlocked(k)) {
      _hint('أنهِ هذه الحروف الثلاثة أولًا لتُفتح المراجعة! ⭐');
      return;
    }
    final r = await Navigator.push<JourneyExit>(
      context,
      MaterialPageRoute(builder: (_) => ReviewScreen(child: _c, review: k)),
    );
    await _afterStep(r);
  }

  /// رجع من درس/مراجعة: احتفال بالمحطة اللي انفتحت، عبر بينطّ لعندها،
  /// وإذا طلب مراجعة بنفتحها
  Future<void> _afterStep(JourneyExit? r) async {
    if (!mounted) return;
    setState(() => _celebrated = r?.celebrate);
    if (r?.celebrate != null) {
      _celebrate.forward(from: 0);
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
      if (r?.startReview == null) await _jumpToStation();
    }
    if (r?.startReview case final k?) {
      await _openReview(k);
    } else {
      // أول مرة الجاي مراجعة ← تلميح
      WidgetsBinding.instance.addPostFrameCallback((_) => _mapTip());
    }
  }

  Rect? _rectOf(GlobalKey k) {
    final box = k.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _checkStationVisible() {
    if (_abberAt != _AbberAt.station) return;
    final s = _rectOf(_stationMascotKey), area = _rectOf(_viewportKey);
    // المحتوى بيوقف فوق البار التحتاني (بلا extendBody)، فالمساحة كلها ظاهرة
    final v = area == null
        ? null
        : Rect.fromLTRB(area.left - 1, area.top - 1, area.right + 1, area.bottom + 1);
    final visible = s != null && v != null && v.contains(s.topLeft) && v.contains(s.bottomRight);
    if (visible != _stationVisible && mounted) setState(() => _stationVisible = visible);
  }

  /// عبر بينطّ من جنب الترحيب (فوق) لعند المحطة الجاية، وبيقعد هناك حي.
  /// بالطيران بنستعمل صورته (Unity نسخة وحدة، وما بينفع ينتقل بنص الشاشة).
  Future<void> _jumpToStation() async {
    if (_p.finishedAll || _p.currentStep == null) return;
    if (!kidMotionOn(context)) {
      setState(() {
        _abberAt = _AbberAt.station;
        _landings++;
      });
      return;
    }
    // نستنّى السكرول للمحطة يخلص
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    final from = _rectOf(_headerMascotKey);
    final to = _rectOf(_stationMascotKey);
    final overlay = Overlay.maybeOf(context);
    if (from == null || to == null || overlay == null) {
      setState(() {
        _abberAt = _AbberAt.station;
        _landings++;
      });
      return;
    }
    setState(() => _abberAt = _AbberAt.flying);
    final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
    final t = CurvedAnimation(parent: c, curve: Curves.easeInOutCubic);
    // قوس النطّة: نقطة تحكّم أعلى من الطرفين
    final top = (from.center.dy < to.center.dy ? from.center.dy : to.center.dy) - 140;
    final ctrl = Offset((from.center.dx + to.center.dx) / 2, top);
    final jumpSize = from.shortestSide > to.shortestSide ? from.shortestSide : to.shortestSide;
    Offset at(double v) {
      final a = Offset.lerp(from.center, ctrl, v)!, b = Offset.lerp(ctrl, to.center, v)!;
      return Offset.lerp(a, b, v)!;
    }

    _flight = OverlayEntry(
      builder: (_) => AnimatedBuilder(
        animation: t,
        builder: (_, _) {
          final v = t.value;
          final size = lerpDouble(from.shortestSide, to.shortestSide, v)!;
          final p = at(v);
          return Positioned(
            left: p.dx - size / 2,
            top: p.dy - size / 2,
            width: size,
            height: size,
            child: IgnorePointer(
              child: Transform.rotate(
                angle: (v < 0.5 ? v : 1 - v) * 0.5, // لفّة خفيفة بالهوا
                // حركة النطّة (حجم ثابت عشان ما تنفك الفريمات من جديد كل فريم)
                child: FittedBox(
                  child: MascotGif('jump',
                      size: jumpSize,
                      fallback: MascotImage(v < 0.85 ? 'pose_celebrate' : 'pose_wave', size: jumpSize)),
                ),
              ),
            ),
          );
        },
      ),
    );
    overlay.insert(_flight!);
    await c.forward();
    _flight?.remove();
    _flight = null;
    c.dispose();
    if (!mounted) return;
    setState(() {
      _abberAt = _AbberAt.station;
      _stationVisible = true;
      _landings++;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkStationVisible());
  }

  /// عبر الحي عم يحكي (تمّه بيتحرك) وقت ما الفقاعة عم تنكتب
  void _talking(bool on) {
    if (_abberAt == _AbberAt.station) abber.talk(on);
  }

  /// تلميح الخريطة: عبر بيأشّر على المحطة الحالية. الطفل بيكبسها ← بتنفتح.
  Future<void> _mapTip() async {
    final step = _p.currentStep;
    if (!mounted || step == null || _tab != 0 || !_showMap) return;
    final first = !step.review && _p.completedLetters == 0;
    final tapped = await showKidTip(
      context,
      childName: _c.name,
      id: step.review ? 'map-review' : 'map',
      text: step.review
          ? 'وقت المراجعة! اضغط على النجمة لتتذكّر حروفك ⭐'
          : first
              ? 'هذا أول حرف لك! اضغط عليه لتبدأ 👆'
              : 'اضغط على الدائرة اللامعة لتتعلّم الإشارة التالية 👆',
      target: _currentKey,
      // أول حرف: لازم يكبسه (بيتعلّم كيف يبلّش)
      mustTapTarget: first,
    );
    if (!tapped || !mounted) return;
    step.review ? await _openReview(step.index) : await _openLetter(step.index);
  }

  /// أول مرة بيفتح تاب
  void _tabTip(int tab) {
    final (id, text) = switch (tab) {
      1 => ('rewards', 'هنا نجومك وأوسمتك! اضغط على أي بطاقة لتعرف ما هي 🏅'),
      2 when therapistFirstNameOf(_c) != null =>
        ('chat', 'تحدّث مع صديقك المساعد من هنا! أرسل ملصقًا أو رسالة 💬'),
      3 => ('profile', 'هذا أنت! شاهد حروفك وأيامك وصديقك المساعد 😊'),
      _ => (null, ''),
    };
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showKidTip(context, childName: _c.name, id: id, text: text, gesture: AbberGesture.point);
    });
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_tab) {
      0 => _showMap ? _map() : _home(),
      1 => RewardsTab(child: _c),
      2 => ChildChatView(child: _c, onBack: () => setState(() => _tab = 0)),
      _ => ProfileTab(child: _c, onMessage: _chatOn ? () => setState(() => _tab = 2) : null),
    };
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // من الخريطة بنرجع للرئيسية، ومن الرئيسية بنطلع (برمز ولي الأمر)
        if (_tab == 0 && _showMap) {
          setState(() => _showMap = false);
        } else if (_tab == 2) {
          setState(() => _tab = 0); // من المحادثة ← الرئيسية
        } else {
          exitChildMode(context, _c);
        }
      },
      child: Scaffold(
        // المحتوى بيوقف فوق البار التحتاني (مسافة أمان، ما في إشي بيختفي وراه).
        // لون آخر الخلفية ورا زوايا البار المدوّرة
        extendBody: false,
        backgroundColor: AppColors.primaryLight,
        body: KidBackground(
          child: ImageFiltered(
            enabled: _blur,
            imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: SafeArea(bottom: false, child: body),
          ),
        ),
        // المحادثة شاشة كاملة (بسهم رجوع) بلا البار التحتاني، زي التصميم
        bottomNavigationBar: _tab == 2 ? null : _bottomNav(),
      ),
    );
  }

  /// آخر ملاحظة (لسا ما اختفت) من الصديق المساعد ولسا الطفل ما رد ← نقطة على الأيقونة
  bool get _chatUnread {
    final msgs = notesOf(_c);
    return msgs.isNotEmpty && !msgs.last.fromChild;
  }

  // ===== الرئيسية =====

  Widget _home() => KidHomeView(
        child: _c,
        onExit: () => exitChildMode(context, _c),
        onChat: _chatOn
            ? () {
                setState(() => _tab = 2);
                _tabTip(2);
              }
            : null,
        chatBadge: _chatOn && _chatUnread,
        onOpenJourney: () {
          setState(() => _showMap = true);
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            _scrollToCurrent(animate: false);
            await _mapTip();
          });
        },
      );

  // ===== الخريطة =====

  Widget _map() {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Column(
      children: [
        // قفل ولي الأمر (صغير، ضغط مطوّل) فوق يمين، وتحته المسكوت + الترحيب + النقاط
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            children: [
              Row(
                children: [
                  KidRoundButton(
                    icon: Icons.chevron_left_rounded,
                    label: 'رجوع للرئيسية',
                    onTap: () => setState(() => _showMap = false),
                  ),
                  const Spacer(),
                  GuardianLock(onUnlock: () => exitChildMode(context, _c)),
                ],
              ),
              Row(
                children: [
                  // عبر الحي فوق، لحد ما ينطّ للمحطة (وبعدها بيفضى مكانه)
                  AnimatedSize(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOut,
                    child: _abberAt == _AbberAt.station
                        ? const SizedBox(height: 124)
                        : Padding(
                            padding: const EdgeInsetsDirectional.only(end: 10),
                            child: SizedBox.square(
                              key: _headerMascotKey,
                              dimension: 124,
                              child: _abberAt == _AbberAt.header
                                  ? const MascotView(
                                      size: 124,
                                      mood: MascotMood.wave,
                                      live: true,
                                      gesture: AbberGesture.welcome)
                                  : null, // عم يطير
                            ),
                          ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('مرحبًا يا ${_c.firstName}!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w900, color: kidTitle)),
                        const Text('هل أنت مستعد لمغامرة الحروف؟',
                            maxLines: 2,
                            style: TextStyle(fontSize: 13, color: kidTealDark)),
                        const SizedBox(height: 10),
                        ValueListenableBuilder(
                          valueListenable: progressChanged,
                          builder: (context, _, _) => Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              KidPill('⭐ ${_p.points}',
                                  fg: AppColors.warningDarkHover,
                                  semantic: '${_p.points} نقطة'),
                              KidPill('🔥 ${_p.streak}',
                                  fg: AppColors.errorDark,
                                  semantic: '${_p.streak} ${streakDaysLabel(_p.streak)}'),
                              KidPill('💚 ${_p.hearts}',
                                  fg: kidTealDark, semantic: '${_p.hearts} قلوب'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // وقت جلسة الفيديو مع الصديق (ولي الأمر حجزها أو وافق عليها)
        ValueListenableBuilder(
          valueListenable: cameraSessions,
          builder: (context, _, _) => _videoTimeBanner(),
        ),
        Expanded(
          key: _viewportKey,
          child: ValueListenableBuilder(
            valueListenable: progressChanged,
            builder: (context, _, _) => SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 12, AppSpacing.screen, 24),
              child: Column(
                children: [
                  const _MethodCard(),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, c) => _path(c.maxWidth, arabic),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _videoTimeBanner() {
    final helper = helperOf(_c);
    if (helper == null || !childCallOpen(_c)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Semantics(
        button: true,
        label: 'وقت الفيديو مع ${helper.name}. ادخل الآن',
        excludeSemantics: true,
        child: Material(
          color: kidPurple,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ChildVideoCallScreen(child: _c, helper: helper))),
            child: Container(
              constraints: const BoxConstraints(minHeight: kidMinTap),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  HelperAvatar(helper: helper, size: 44, online: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('وقت الفيديو مع ${helper.name}! 📹',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                  const Icon(Icons.videocam_rounded, color: Colors.white, size: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _rowH = 150.0;
  static const _top = 70.0;

  Offset _nodeAt(int i, double w) =>
      Offset(i.isEven ? w * 0.3 : w * 0.7, _top + i * _rowH);

  Widget _path(double w, bool arabic) {
    final steps = journeySteps;
    final current = _p.currentStep;
    final centers = [for (var i = 0; i < steps.length; i++) _nodeAt(i, w)];
    _NodeState stateOf(JourneyStep s) {
      if (current != null && current.review == s.review && current.index == s.index) {
        return _NodeState.current;
      }
      final done = s.review ? _p.reviewsDone.contains(s.index) : s.index < _p.completedLetters;
      if (done) return _NodeState.done;
      // حساب الديمو: مفتوحة للتجربة حتى لو اللي قبلها ما خلص
      final open = s.review ? _p.reviewUnlocked(s.index) : _p.letterUnlocked(s.index);
      return open ? _NodeState.open : _NodeState.locked;
    }

    return SizedBox(
      width: w,
      height: _top + steps.length * _rowH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: CustomPaint(painter: _PathPainter(centers))),
          // عنوان كل مرحلة جديدة (الألوان، الأرقام، الجمل) فوق أول محطة فيها
          for (var i = 0; i < steps.length; i++)
            if (!steps[i].review &&
                steps[i].index > 0 &&
                steps[i].index == unitStart(journeyItems[steps[i].index].unit))
              _stageBanner(journeyItems[steps[i].index].unit, centers[i], w),
          for (var i = 0; i < steps.length; i++)
            steps[i].review
                ? _reviewNode(steps[i].index, i, centers[i], w, state: stateOf(steps[i]), arabic: arabic)
                : _node(steps[i].index, centers[i], w,
                    state: stateOf(steps[i]), arabic: arabic, slot: i),
        ],
      ),
    );
  }

  /// "المرحلة 2 · الألوان 🎨" فوق أول محطة بالمرحلة (بنفس جهتها)
  Widget _stageBanner(JourneyUnit u, Offset c, double w) {
    const width = 170.0;
    final emoji = switch (u) {
      JourneyUnit.letters => '🔤',
      JourneyUnit.colors => '🎨',
      JourneyUnit.numbers => '🔢',
      JourneyUnit.sentences => '💬',
    };
    return Positioned(
      key: ValueKey('stage-${u.name}'),
      left: (c.dx - width / 2).clamp(8.0, w - width - 8),
      top: c.dy - 84,
      width: width,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.warningLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.warningLightActive, width: 2),
        ),
        child: Text('المرحلة ${u.index + 1} · ${unitTitle(u)} $emoji',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.warningDarker)),
      ),
    );
  }

  /// محطة المراجعة (بنفسجي + نجمة)
  Widget _reviewNode(int k, int slot, Offset c, double w,
      {required _NodeState state, required bool arabic}) {
    final items = [for (final i in reviewLetters(k)) journeyItems[i]];
    // الحروف والأرقام بشكلها، والألوان بأسمائها، والجمل باسم المرحلة
    final letters = switch (items.first.unit) {
      JourneyUnit.letters || JourneyUnit.numbers => items.map((l) => l.char).join(' '),
      JourneyUnit.colors => items.map((l) => l.name).join('، '),
      JourneyUnit.sentences => unitTitle(JourneyUnit.sentences),
    };
    final size = state == _NodeState.current ? 84.0 : 68.0;
    final label = arabic ? 'مراجعة ⭐' : 'Review ⭐';
    Widget circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: switch (state) {
          _NodeState.done => kidPurple,
          _NodeState.current || _NodeState.open => AppColors.surface,
          _NodeState.locked => AppColors.neutralLight,
        },
        border: switch (state) {
          _NodeState.current => Border.all(color: kidPurple, width: 5),
          _NodeState.open => Border.all(color: AppColors.secondaryLightActive, width: 3),
          _ => Border.all(color: AppColors.surface, width: 3),
        },
        boxShadow: [
          BoxShadow(
            color: switch (state) {
              _NodeState.done => AppColors.secondaryDark,
              _NodeState.current || _NodeState.open => AppColors.secondaryLightActive,
              _NodeState.locked => AppColors.neutralLightActive,
            },
            offset: const Offset(0, 6),
          ),
          BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 10)),
        ],
      ),
      alignment: Alignment.center,
      child: switch (state) {
        _NodeState.done => const Icon(Icons.emoji_events_rounded, size: 32, color: Colors.white),
        _NodeState.current => const Icon(Icons.star_rounded, size: 40, color: kidPurple),
        _NodeState.open => const Icon(Icons.star_rounded, size: 32, color: kidPurple),
        _NodeState.locked => const Icon(Icons.lock_rounded, size: 26, color: AppColors.neutralHover),
      },
    );
    if (state == _NodeState.current) {
      circle = ScaleTransition(scale: Tween(begin: 1.0, end: 1.08).animate(_pulse), child: circle);
    }
    final semantic = switch (state) {
      _NodeState.done => 'مراجعة $letters، انتهت',
      _NodeState.current || _NodeState.open => 'مراجعة $letters، ابدأ المراجعة',
      _NodeState.locked => 'مراجعة $letters، مقفلة',
    };
    final left = slot.isEven;
    return Positioned(
      left: c.dx - 70,
      top: c.dy - size / 2,
      width: 140,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Column(
            key: state == _NodeState.current ? _currentKey : null,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                key: ValueKey('review-node-$k'),
                button: true,
                label: semantic,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => _openReview(k),
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(width: size + 8, height: size + 8, child: Center(child: circle)),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: state == _NodeState.locked ? AppColors.neutralLight : AppColors.secondaryLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: state == _NodeState.locked ? AppColors.neutralLightActive : AppColors.secondaryLightActive),
                ),
                child: Text('$label  $letters',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: state == _NodeState.locked ? kidGrey : kidPurple)),
              ),
            ],
          ),
          if (_celebrated == 'R$k') _celebrationStars(),
          if (state == _NodeState.current)
            _stationAbber('وقت المراجعة! ⭐', MascotMood.cheer, w: w, left: left),
        ],
      ),
    );
  }

  Widget _celebrationStars() => Positioned(
        top: -16,
        child: FadeTransition(
          opacity: ReverseAnimation(_celebrate),
          child: const IgnorePointer(
            child: SizedBox(
              width: 120,
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Icon(Icons.star_rounded, size: 18, color: AppColors.warning),
                  Icon(Icons.auto_awesome, size: 16, color: kidPurple),
                  Icon(Icons.star_rounded, size: 22, color: AppColors.warning),
                ],
              ),
            ),
          ),
        ),
      );
  Widget _node(int i, Offset c, double w,
      {required _NodeState state, required bool arabic, required int slot}) {
    final letter = journeyItems[i];
    final size = state == _NodeState.current ? 84.0 : 64.0;
    final label = letter.unit == JourneyUnit.letters ? letterLabel(letter, arabic: arabic) : itemLabel(letter);
    final left = slot.isEven; // العقدة عاليسار ← المسكوت عاليمين

    Widget circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: switch (state) {
          _NodeState.done => kidTeal,
          _NodeState.current || _NodeState.open => AppColors.surface,
          _NodeState.locked => AppColors.neutralLight,
        },
        border: switch (state) {
          _NodeState.current => Border.all(color: kidTeal, width: 5),
          _NodeState.open => Border.all(color: AppColors.primaryLightActive, width: 3),
          _ => Border.all(color: AppColors.surface, width: 3),
        },
        // قاعدة غامقة تحت الدائرة (شكل ثلاثي الأبعاد)
        boxShadow: [
          BoxShadow(
            color: switch (state) {
              _NodeState.done => AppColors.primaryDarkHover,
              _NodeState.current || _NodeState.open => AppColors.primaryLightActive,
              _NodeState.locked => AppColors.neutralLightActive,
            },
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: switch (state) {
        _NodeState.done => const Icon(Icons.check_rounded, size: 34, color: Colors.white),
        _NodeState.current || _NodeState.open => Padding(
            padding: const EdgeInsets.all(10),
            child: FittedBox(child: SignItemFace(letter, size: 34, color: kidTeal)),
          ),
        _NodeState.locked => const Icon(Icons.lock_rounded, size: 26, color: AppColors.neutralHover),
      },
    );
    if (state == _NodeState.current) {
      circle = ScaleTransition(
        scale: Tween(begin: 1.0, end: 1.08).animate(_pulse),
        child: circle,
      );
    }

    final semantic = switch (state) {
      _NodeState.done => '$label، انتهى',
      _NodeState.current || _NodeState.open => '$label، ابدأ الدرس',
      _NodeState.locked => '$label، مقفل',
    };

    return Positioned(
      left: c.dx - 70,
      top: c.dy - size / 2,
      width: 140,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Column(
            key: state == _NodeState.current ? _currentKey : null,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                key: ValueKey('letter-node-$i'),
                button: true,
                label: semantic,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => _openLetter(i),
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: size + 8,
                    height: size + 8,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        circle,
                        if (state == _NodeState.done)
                          const Positioned(
                            right: 0,
                            top: 0,
                            child: CircleAvatar(
                              radius: 12,
                              backgroundColor: kidPurple,
                              child: Icon(Icons.star_rounded, size: 15, color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: state == _NodeState.locked ? AppColors.neutralLight : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: state == _NodeState.locked
                          ? AppColors.neutralLightActive
                          : AppColors.primaryLightActive),
                ),
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: state == _NodeState.locked ? kidGrey : kidTealDark)),
              ),
            ],
          ),
          // احتفال صغير عالحرف اللي انفتح جديد
          if (_celebrated == 'L$i') _celebrationStars(),
          if (state == _NodeState.current && !_p.finishedAll)
            _stationAbber('هيا نتعلّم إشارة جديدة! 👋', MascotMood.wave, w: w, left: left),
        ],
      ),
    );
  }

  /// عبر جنب المحطة الحالية مع فقاعة الكلام.
  /// - عبر لسا فوق: صورة ثابتة والفقاعة كاملة.
  /// - عم يطير: مكانه فاضي (لحد ما ينزل).
  /// - نزل: عبر الحي (3D) بيفرح، وبيحكي والفقاعة عم تنكتب حرف حرف.
  Widget _stationAbber(String text, MascotMood mood,
      {required double w, required bool left}) {
    final here = _abberAt == _AbberAt.station;
    const size = 88.0;
    return Positioned(
      top: -70,
      left: left ? 110 : null,
      right: left ? null : 110,
      child: SizedBox(
        width: w * 0.45,
        child: Column(
          crossAxisAlignment: left ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: [
            if (_abberAt == _AbberAt.flying)
              Opacity(opacity: 0, child: SpeechBubble(text, maxWidth: w * 0.45))
            else if (here)
              TypingSpeechBubble(text,
                  key: ValueKey('typing-$_landings'), maxWidth: w * 0.45, onTyping: _talking)
            else
              SpeechBubble(text, maxWidth: w * 0.45),
            const SizedBox(height: 4),
            SizedBox.square(
              key: _stationMascotKey,
              dimension: size,
              child: switch (_abberAt) {
                _AbberAt.flying => null,
                _AbberAt.header => MascotView(size: size, mood: mood),
                // Unity بينرسم فوق التطبيق: لما يطلع برّا الخريطة بنعرض صورته
                _AbberAt.station => MascotView(
                    size: size,
                    mood: mood,
                    live: _stationVisible,
                    gesture: AbberGesture.cheer),
              },
            ),
          ],
        ),
      ),
    );
  }

  // ===== البار التحتاني =====

  Widget _bottomNav() => KidNavBar(
        tab: _tab,
        chat: _chatOn,
        onTab: (i) {
          setState(() {
            _tab = i;
            if (i == 0) _showMap = false;
          });
          _tabTip(i);
        },
      );
}
/// open = مفتوحة بس مش التالية (حساب الديمو): بيضا بلا قفل ولا نبض
enum _NodeState { done, current, open, locked }

enum _AbberAt { header, flying, station }

/// الطريق المنقّط بين الحروف
class _PathPainter extends CustomPainter {
  const _PathPainter(this.points);
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final midY = (a.dy + b.dy) / 2;
      path.cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = kidTeal.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30
        ..strokeCap = StrokeCap.round,
    );
    final dot = Paint()..color = kidTeal.withValues(alpha: 0.85);
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 14) {
        final t = m.getTangentForOffset(d);
        if (t != null) canvas.drawCircle(t.position, 3.2, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.points != points;
}

/// "Learning method for each letter": Learn / AI Camera / Quiz
class _MethodCard extends StatelessWidget {
  const _MethodCard();

  @override
  Widget build(BuildContext context) {
    Widget method(IconData icon, String label, Color bg, Color fg, String tip) =>
        Expanded(
          child: Tooltip(
            message: tip,
            triggerMode: TooltipTriggerMode.tap,
            child: Semantics(
              button: true,
              label: '$label. $tip',
              excludeSemantics: true,
              child: SizedBox(
                height: 84,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: bg,
                        boxShadow: [
                          BoxShadow(
                              color: fg.withValues(alpha: 0.18),
                              blurRadius: 8,
                              offset: const Offset(0, 4)),
                        ],
                      ),
                      child: Icon(icon, size: 24, color: fg),
                    ),
                    const SizedBox(height: 4),
                    Text(label,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800, color: kidInk)),
                  ],
                ),
              ),
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('كيف نتعلّم كل حرف',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kidInk)),
          const SizedBox(height: 4),
          Row(
            children: [
              method(Icons.menu_book_outlined, 'تعلّم', AppColors.secondaryLightActive,
                  AppColors.secondaryDark, 'شاهد إشارة الحرف'),
              method(Icons.photo_camera_outlined, 'الكاميرا الذكية', AppColors.successLightActive,
                  AppColors.successDarkHover, 'جرّب الإشارة بالكاميرا'),
              method(Icons.question_mark_rounded, 'اختبار', AppColors.primaryLightActive,
                  kidTealDark, 'اختر الحرف الصحيح'),
            ],
          ),
        ],
      ),
    );
  }
}
