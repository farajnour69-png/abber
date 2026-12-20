import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show RTCVideoView, RTCVideoViewObjectFit;
import '../../models/care_plan_data.dart' show SessionBooking, bookings;
import '../../models/child_progress.dart';
import '../../services/firestore_sync.dart' show bookingSync;
import '../../services/video_call.dart';
import '../../models/helper_chat.dart';
import '../../theme/app_colors.dart';
import '../../widgets/child_avatar.dart';
import '../../widgets/mascot_image.dart' show feelingFacePath;
import '../../widgets/mascot_view.dart';
import '../../services/video_notes.dart' show sendChildVideoNote;
import '../../widgets/note_bubble.dart';
import '../../widgets/video_note.dart';
import '../link_therapist_screens.dart' show linkRequests, videoNotesAllowed;
import '../video_session_screen.dart' show isJoinable;
import '../../widgets/sign_keyboard.dart';
import '../child_switcher_sheet.dart';
import 'kid_games.dart' show CloudBreathingScreen, KnowFeelingGameScreen, ProudBoxGameScreen;
import 'kid_widgets.dart';

// ===================================================================
// ملاحظات مع الصديق المساعد (زي ملاحظات واتساب، 3 للطفل كل 24 ساعة)
// ===================================================================

class ChildChatView extends StatefulWidget {
  const ChildChatView({super.key, required this.child, this.onBack});
  final ChildProfile child;

  /// سهم الرجوع (من 10 سنين المحادثة شاشة كاملة من أيقونة بالرئيسية)
  final VoidCallback? onBack;

  @override
  State<ChildChatView> createState() => _ChildChatViewState();
}

/// أسماء ملصقات عبر بالعربي (لقارئ الشاشة وللرسالة)
const stickerLabels = <String, String>{
  'happy': 'سعيد', 'worried': 'قلق', 'teary': 'دمعة', 'hearteyes': 'أحبك', 'laugh': 'أضحك',
  'wink': 'غمزة', 'love': 'حب', 'content': 'راضٍ', 'calm': 'هادئ', 'angry': 'غاضب',
  'crying': 'حزين جدًا', 'idea': 'لديّ فكرة', 'sleepy': 'نعسان', 'surprised': 'متفاجئ', 'stars': 'مبهور',
};

String stickerAsset(String name) => 'assets/images/stickers/$name.png';

class _ChildChatViewState extends State<ChildChatView> {
  static const _phrases = ['مرحبًا! 👋', 'أحتاج إلى مساعدة 🙋', 'أنا سعيد اليوم 😊', 'شكرًا 🙏'];

  /// الملصقات السريعة فوق خانة الكتابة (زي التصميم)
  static const _quick = ['happy', 'laugh', 'hearteyes', 'worried', 'teary', 'angry'];
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();

  /// كيبورد الإشارات مفتوحة (بدل كيبورد الجهاز)
  bool _signs = false;

  ChildProfile get _c => widget.child;

  void _toggleSigns() {
    setState(() => _signs = !_signs);
    // كيبورد الجهاز بتسكّر لما تفتح كيبورد الإشارات، وبترجع لما تسكّر
    _signs ? FocusScope.of(context).unfocus() : _focus.requestFocus();
  }

  void _typeSign(String s) {
    // الملاحظة بحد [noteMaxLength]
    if ((_text.text + s).characters.length > noteMaxLength) return;
    _text.value = TextEditingValue(
      text: _text.text + s,
      selection: TextSelection.collapsed(offset: _text.text.length + s.length),
    );
  }

  void _backspace() {
    final chars = _text.text.characters;
    if (chars.isEmpty) return;
    final t = chars.skipLast(1).toString();
    _text.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  void _send(String msg) {
    if (msg.trim().isEmpty) return;
    if (!sendChildMessage(_c, msg.trim())) return;
    _text.clear();
    _afterSend();
  }

  void _sendSticker(String name) {
    if (!sendChildMessage(_c, stickerLabels[name] ?? 'ملصق', image: stickerAsset(name))) return;
    _afterSend();
  }

  /// عم ينرفع فيديو هلق
  bool _sendingVideo = false;

  /// ملاحظة فيديو (بس إذا ولي الأمر وافق). بتنحسب من الثلاثة بس إذا انبعتت.
  Future<void> _recordVideo(HelperFriend helper) async {
    _signs = false;
    FocusScope.of(context).unfocus();
    final rec = await recordVideoNote(context, to: helper.name);
    if (rec == null || !mounted) return;
    setState(() => _sendingVideo = true);
    final ok = await sendChildVideoNote(_c, rec.$1, rec.$2);
    if (!mounted) return;
    setState(() => _sendingVideo = false);
    if (ok) {
      _afterSend();
    } else {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text('ما انبعت الفيديو. تأكد من الإنترنت وجرّب مرة ثانية.')));
    }
  }

  /// زر الفيديو (دائري بنفس حجم «+»)
  Widget _videoButton(HelperFriend helper, {double size = 44}) => Semantics(
        button: true,
        label: 'سجّل ملاحظة فيديو',
        excludeSemantics: true,
        child: Material(
          color: kidPurple,
          shape: const CircleBorder(),
          child: InkWell(
            key: const ValueKey('video-note-button'),
            customBorder: const CircleBorder(),
            onTap: () => _recordVideo(helper),
            child: SizedBox.square(
              dimension: size,
              child: Icon(Icons.videocam_rounded, color: Colors.white, size: size * .5),
            ),
          ),
        ),
      );

  /// ملاحظة: فيديو بدائرة، أو فقاعة نص/ملصق
  Widget _note(ChatMsg m, DateTime now, {required bool mine, String? from, Widget? footer}) {
    final video = m.video;
    if (video == null) {
      return NoteBubble(
          text: m.text, image: m.image, age: noteAge(m.time, now), mine: mine, semanticsFrom: from, footer: footer);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VideoNoteCircle(video: video, secs: m.secs, size: 180, ring: mine ? kidPurple : kidTeal),
        const SizedBox(height: 4),
        Text(noteAge(m.time, now), style: const TextStyle(fontSize: 11, color: AppColors.neutralDark)),
      ],
    );
  }

  /// بعد الإرسال: ملاحظاتي بتطلع فوق قائمتي، وإذا خلصت الثلاثة بتسكّر الكيبورد
  void _afterSend() {
    if (childNotesLeft(_c) == 0) {
      _signs = false;
      FocusScope.of(context).unfocus();
    }
    setState(() {});
    _toEnd();
  }

  /// "+": جمل جاهزة وكل ملصقات عبر المفتوحة
  Future<void> _more() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('جمل جاهزة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kidInk)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in _phrases)
                        _chip(p, () {
                          Navigator.pop(ctx);
                          _send(p);
                        }),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('ملصقاتي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kidInk)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      // بس المفتوحة (كل نشاط بيفتح ملصق، زي «جوائزي»)
                      for (final s in _openStickers)
                        _stickerButton(s, () {
                          Navigator.pop(ctx);
                          _sendSticker(s);
                        }),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final helper = helperOf(_c);
    if (helper == null) {
      return Column(
        children: [
          if (widget.onBack != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: KidRoundButton(icon: Icons.chevron_left_rounded, label: 'رجوع', onTap: widget.onBack!),
              ),
            ),
          const Expanded(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.screen),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // "قادم قريبًا" ← عبر جاي ماشي
                    MascotView(size: 100, mood: MascotMood.gentle, live: true, gif: 'walk'),
                    SizedBox(height: 14),
                    Text('صديقك المساعد قادم قريبًا 💙',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kidInk)),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }
    return ValueListenableBuilder(
      valueListenable: cameraSessions,
      builder: (context, _, _) {
        final session = cameraSessionOf(_c);
        return Column(
          children: [
            _header(helper, session),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: chatChanged,
                builder: (context, _, _) => _messages(helper, session),
              ),
            ),
            // الحصّة (3 كل 24 ساعة) بتتغيّر مع كل ملاحظة ← خانة الكتابة بتسمع كمان
            ValueListenableBuilder(
              valueListenable: chatChanged,
              builder: (context, _, _) => _composer(helper),
            ),
          ],
        );
      },
    );
  }

  /// الهيدر: رجوع، صورة الأخصائي، الاسم و"رفيقي 💗"، والفيديو لما يشغّله
  Widget _header(HelperFriend helper, CameraSession? session) {
    final live = childCallOpen(_c);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x0F0F6661), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          if (widget.onBack != null) ...[
            KidRoundButton(icon: Icons.chevron_left_rounded, label: 'رجوع', onTap: widget.onBack!),
            const SizedBox(width: 12),
          ],
          HelperAvatar(helper: helper, size: 48, online: true),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(helper.name, style: const TextStyle(fontSize: 17, height: 1.3, color: kidInk)),
                const Row(
                  children: [
                    Text('رفيقي', style: TextStyle(fontSize: 12, color: kidPurple)),
                    SizedBox(width: 4),
                    Icon(Icons.favorite_rounded, size: 13, color: Color(0xFFEC4899)),
                  ],
                ),
              ],
            ),
          ),
          // الكاميرا بتبيّن بس لما الصديق يشغّلها (بعد موافقة ولي الأمر)
          if (live)
            Semantics(
              button: true,
              label: 'ادخل مكالمة فيديو مع ${helper.name}',
              excludeSemantics: true,
              child: Material(
                color: kidTeal,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ChildVideoCallScreen(child: _c, helper: helper)),
                  ),
                  child: const SizedBox(
                    width: 52,
                    height: 52,
                    child: Icon(Icons.videocam_rounded, size: 26, color: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// ملاحظات (زي واتساب) بدل المحادثة: ملاحظات الرفيق فوق، وملاحظاتي تحت،
  /// وكلها بتختفي بعد 24 ساعة
  Widget _messages(HelperFriend helper, CameraSession? session) {
    final notes = notesOf(_c).reversed.toList(); // الأحدث أول
    final theirs = [for (final m in notes) if (!m.fromChild) m];
    final mine = [for (final m in notes) if (m.fromChild) m];
    final now = childModeClock();
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 16, AppSpacing.screen, 12),
      children: [
        if (session != null && session.status == CameraStatus.approved) _videoTimeCard(helper, session),
        _sectionTitle('ملاحظات ${helper.name}'),
        if (theirs.isEmpty)
          _emptyLine('لا توجد ملاحظات جديدة من ${helper.name} اليوم')
        else
          for (final m in theirs)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: HelperAvatar(helper: helper, size: 40),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: _note(
                      m,
                      now,
                      mine: false,
                      from: 'من ${helper.name}',
                      footer: switch (chatActivity(m.activity)) {
                        final a? => _activityCard(a),
                        null => null,
                      },
                    ),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _sectionTitle('ملاحظاتي')),
            _quota(),
          ],
        ),
        if (mine.isEmpty)
          _emptyLine('اكتب ملاحظة لـ${helper.name}! 👋')
        else
          for (final m in mine)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: _note(m, now, mine: true),
              ),
            ),
        const SizedBox(height: 6),
        const Text('⏳ الملاحظات تختفي بعد 24 ساعة',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.neutralDark)),
      ],
    );
  }

  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kidInk)),
      );

  Widget _emptyLine(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(t, style: const TextStyle(fontSize: 13, color: AppColors.neutralDark)),
      );

  /// "باقي 2 من 3" بنقاط: كل نقطة ملوّنة = ملاحظة باقية
  Widget _quota() {
    final left = childNotesLeft(_c);
    return Semantics(
      label: 'باقي لك $left من $childNotesPerDay ملاحظات',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          key: const ValueKey('notes-quota'),
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < childNotesPerDay; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: CircleAvatar(radius: 5, backgroundColor: i < left ? kidPurple : AppColors.neutralLightActive),
              ),
            const SizedBox(width: 4),
            Text('باقي $left من $childNotesPerDay',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kidPurple)),
          ],
        ),
      ),
    );
  }

  /// خلصت الـ 3: بطاقة بدل خانة الكتابة، فيها وقت رجوع الملاحظة الجاية
  Widget _lockedComposer() {
    final at = nextChildNoteAt(_c);
    return Container(
      key: const ValueKey('notes-locked'),
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x0F0F6661), blurRadius: 12, offset: Offset(0, -4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('أرسلت 3 ملاحظات اليوم 🌙',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kidInk)),
          if (at != null) ...[
            const SizedBox(height: 4),
            Text('تقدر ترسل ملاحظة جديدة ${friendlyTime(at)}',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.neutralDark)),
          ],
        ],
      ),
    );
  }

  Widget _videoTimeCard(HelperFriend helper, CameraSession s) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.secondaryLight, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: [
            const Text('📹', style: TextStyle(fontSize: 26)),
            const SizedBox(width: 10),
            Expanded(
              child: Text('وقت الفيديو مع ${helper.name}: ${friendlyTime(s.time)}. وافق الكبار! 🎉',
                  style: const TextStyle(fontSize: 13, height: 1.35, fontWeight: FontWeight.w700, color: kidPurple)),
            ),
          ],
        ),
      );

  /// بطاقة نشاط من الأخصائي ← بتفتح اللعبة
  Widget _activityCard((String, String, String) a) {
    final (id, title, sub) = a;
    return Semantics(
      button: true,
      label: 'افتح $title',
      excludeSemantics: true,
      child: Material(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey('chat-activity-$id'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => switch (id) {
                'feelings' => KnowFeelingGameScreen(child: _c),
                'proud' => ProudBoxGameScreen(child: _c),
                _ => CloudBreathingScreen(child: _c),
              },
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primaryLightActive),
            ),
            child: Row(
              children: [
                Image.asset('$_mascotDir/${id == 'cloud' ? 'pose_breathe' : 'pose_gaming'}.png', width: 40, height: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kidInk)),
                      Text(sub, style: const TextStyle(fontSize: 11, color: kidTealDark)),
                    ],
                  ),
                ),
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: kidTeal,
                  child: Icon(Icons.play_arrow_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, VoidCallback onTap) => Semantics(
        button: true,
        label: 'أرسل $label',
        excludeSemantics: true,
        child: Material(
          color: AppColors.surface,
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
                border: Border.all(color: AppColors.primaryLightActive),
              ),
              child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kidTealDark)),
            ),
          ),
        ),
      );

  Widget _stickerButton(String name, VoidCallback onTap, {double size = 44}) => Semantics(
        button: true,
        label: 'أرسل ملصق ${stickerLabels[name]}',
        excludeSemantics: true,
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Container(
              width: size,
              height: size,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primaryLightActive),
              ),
              child: Image.asset(stickerAsset(name), fit: BoxFit.contain),
            ),
          ),
        ),
      );

  /// الملصقات اللي فتحها الطفل: كل نشاط بيفتح ملصق (نفس ترتيب «جوائزي»).
  /// أول ملصق ('happy') دايماً مفتوح عشان الطفل الصغير يقدر يرسل من أول يوم.
  List<String> get _openStickers =>
      stickerNames.take(stickersUnlocked(progressOf(_c)).clamp(1, stickerNames.length)).toList();

  /// الصف السريع فوق الكتابة: من المفتوحة بس
  List<String> get _quickOpen {
    final open = _openStickers;
    return [for (final s in _quick) if (open.contains(s)) s];
  }

  /// باقي ملصقات مقفلة؟ ← تلميح "أكمل نشاطًا لتفتح ملصقًا جديدًا"
  bool get _moreToUnlock => _openStickers.length < stickerNames.length;

  /// تحت [chatTypingAge]: ملصقات بس (بلا كتابة ولا جمل)، صف كبير بينزلق
  Widget _stickerComposer(HelperFriend helper) => Container(
        key: const ValueKey('chat-stickers-only'),
        padding: EdgeInsets.fromLTRB(0, 12, 0, 12 + MediaQuery.paddingOf(context).bottom),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [BoxShadow(color: Color(0x0F0F6661), blurRadius: 12, offset: Offset(0, -4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('أرسل ملصقًا كملاحظة 💬', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kidTealDark)),
            if (_moreToUnlock)
              const Text('أكمل نشاطًا لتفتح ملصقًا جديدًا ⭐',
                  style: TextStyle(fontSize: 12, color: AppColors.neutralDark)),
            const SizedBox(height: 10),
            SizedBox(
              height: 64,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  // ملاحظة فيديو أول الصف (إذا ولي الأمر وافق)
                  if (videoNotesAllowed(_c))
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: _videoButton(helper, size: 64),
                    ),
                  for (final s in _openStickers)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: _stickerButton(s, () => _sendSticker(s), size: 64),
                    ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _composer(HelperFriend helper) {
    if (_sendingVideo) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kidPurple)),
            SizedBox(width: 10),
            Text('جاري إرسال الفيديو…', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kidPurple)),
          ],
        ),
      );
    }
    if (childNotesLeft(_c) == 0) return _lockedComposer();
    if (!childCanType(_c.age)) return _stickerComposer(helper);
    return Container(
      padding: EdgeInsets.fromLTRB(0, 10, 0, 12 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        children: [
          // ملصقات عبر السريعة
          LayoutBuilder(
            builder: (context, c) {
              const gap = 8.0;
              final quick = _quickOpen;
              final size = ((c.maxWidth - 32 - gap * (_quick.length - 1)) / _quick.length).clamp(36.0, 48.0);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (var i = 0; i < quick.length; i++) ...[
                      if (i > 0) const SizedBox(width: gap),
                      _stickerButton(quick[i], () => _sendSticker(quick[i]), size: size),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.primaryLightActive),
          const SizedBox(height: 10),
          ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // + : جمل جاهزة وكل الملصقات
                  Semantics(
                    button: true,
                    label: 'جمل وملصقات',
                    excludeSemantics: true,
                    child: Material(
                      color: AppColors.surface,
                      shape: const CircleBorder(side: BorderSide(color: kidTeal)),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _more,
                        child: const SizedBox.square(
                          dimension: 44,
                          child: Icon(Icons.add_rounded, color: kidTealDark),
                        ),
                      ),
                    ),
                  ),
                  if (videoNotesAllowed(_c)) ...[
                    const SizedBox(width: 8),
                    _videoButton(helper),
                  ],
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      focusNode: _focus,
                      // كيبورد الإشارات مفتوحة ← ما بتطلع كيبورد الجهاز
                      readOnly: _signs,
                      showCursor: true,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      maxLength: noteMaxLength,
                      decoration: InputDecoration(
                        hintText: 'ملاحظة لـ${helper.name}…',
                        counterText: '',
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        suffixIcon: IconButton(
                          tooltip: _signs ? 'أغلق لوحة الإشارات' : 'لوحة الإشارات',
                          onPressed: _toggleSigns,
                          icon: Icon(_signs ? Icons.keyboard_hide_rounded : Icons.sign_language, color: kidInk),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: kidTeal),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: kidTeal, width: 2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: 'أرسل الملاحظة',
                    excludeSemantics: true,
                    child: Material(
                      color: kidTeal,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _send(_text.text),
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          // سهم الإرسال بيأشّر لليسار بالعربي
                          child: Icon(Icons.send_rounded, color: Colors.white, textDirection: TextDirection.rtl),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_signs) ...[
              const SizedBox(height: 8),
              SignKeyboard(
                onText: _typeSign,
                onBackspace: _backspace,
                onSubmit: () => _send(_text.text),
                onSwitchKeyboard: _toggleSigns,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

const _mascotDir = 'assets/images/mascot';


// ===================================================================
// مكالمة الفيديو (بس لما الصديق يشغّلها بعد موافقة ولي الأمر)
// ===================================================================

// مكالمة حقيقية (WebRTC، services/video_call.dart) بنفس غرفة ولي الأمر:
// وضع الطفل شغّال على جوال ولي الأمر وبحسابه، فالطفل بيرد على عرض الأخصائي
// بنفس الحجز ونفس الجلسة (bookings/{id}/calls/s<موعد الجلسة>). ما في تسجيل.
// الديمو والاختبارات (بلا Firestore): معاينة الكاميرا بس.

/// الطفل بيقدر يدخل مكالمة هلّأ؟ وقت فيديو موافَق عليه، أو جلسة فيديو محجوزة
/// مفتوحة هلّأ (حتى لو انحجزت من جوال تاني وإجت من Firestore).
bool childCallOpen(ChildProfile child) =>
    (cameraSessionOf(child)?.isLiveNow ?? false) ||
    bookings.value.any((b) => b.childName == child.name && isJoinable(b));

/// "د. ملك المسلاتي جاية بعد شوي…" ← اسم الأخصائي من الحجز (مش ثابت)،
/// وإذا ما في حجز من الصديق المساعد
String childCallComingText(SessionBooking? booking, HelperFriend helper) {
  final t = booking?.therapist;
  if (t == null) return '${helper.name} جاي بعد شوي… خلّيك هون 💙';
  return '${t.name} ${t.isFemale ? 'جاية' : 'جاي'} بعد شوي… خلّيك هون 💙';
}

/// الجلسة المحجوزة (فيديو) اللي بتخص وقت الفيديو هلّأ
SessionBooking? childCallBooking(ChildProfile child) {
  final s = cameraSessionOf(child);
  SessionBooking? best;
  for (final b in bookings.value) {
    if (b.childName != child.name || b.inPerson) continue;
    if (b.start == s?.time) return b;
    if (isJoinable(b)) best = b;
  }
  return best;
}

class ChildVideoCallScreen extends StatefulWidget {
  const ChildVideoCallScreen({super.key, required this.child, required this.helper});
  final ChildProfile child;
  final HelperFriend helper;

  @override
  State<ChildVideoCallScreen> createState() => _ChildVideoCallScreenState();
}

class _ChildVideoCallScreenState extends State<ChildVideoCallScreen> {
  CameraController? _camera;
  bool _mic = true;
  VideoCall? _call;

  /// الجلسة المحجوزة (منها اسم الأخصائي اللي جاي)
  late final SessionBooking? _booking = childCallBooking(widget.child);

  String get _comingText => childCallComingText(_booking, widget.helper);

  @override
  void initState() {
    super.initState();
    final link = linkRequests.value[widget.child.name];
    final booking = _booking;
    if (bookingSync != null && link != null && link.id.isNotEmpty && booking != null) {
      _call = VideoCall(
        bookingId: link.id,
        sessionId: 's${booking.start.millisecondsSinceEpoch}',
        isTherapist: false,
      )..start(mic: _mic).ignore();
    } else {
      _openCamera();
    }
  }

  Future<void> _openCamera() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) return;
      final front = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cams.first);
      final c = CameraController(front, ResolutionPreset.low, enableAudio: false);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _camera = c);
    } catch (_) {
      // ما في كاميرا: بنعرض صورة الطفل
    }
  }

  @override
  void dispose() {
    _camera?.dispose();
    _call?.hangUp().ignore();
    super.dispose();
  }

  /// صورة الصديق المساعد (قبل ما يوصل، أو إذا كاميرته مطفية)
  Widget _helperCard({String? status}) => FittedBox(
        // عالشاشات القصيرة بيصغر بدل ما يعمل overflow
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HelperAvatar(helper: widget.helper, size: 140, online: true),
            const SizedBox(height: 14),
            Text('${widget.helper.name} ${widget.helper.emoji}',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
            const Text('وقت الفيديو مع صديقك المساعد',
                style: TextStyle(fontSize: 14, color: AppColors.primaryLightActive)),
            if (status != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: 280,
                child: Text(status,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, height: 1.4, color: Colors.white)),
              ),
            ],
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cam = _camera;
    final call = _call;
    return Scaffold(
      backgroundColor: AppColors.callBackground,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            const KidPill('● الكاميرا تعمل · لا يوجد تسجيل',
                bg: AppColors.surface, fg: AppColors.errorDark),
            Expanded(
              child: call == null
                  ? _helperCard()
                  : ListenableBuilder(
                      listenable: Listenable.merge([call.state, call.remoteVideo]),
                      builder: (context, _) {
                        // الصديق وصل وكاميرته شغّالة ← صورته على كامل الشاشة
                        if (call.state.value == CallState.connected && call.remoteVideo.value) {
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: RTCVideoView(call.remoteRenderer,
                                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
                            ),
                          );
                        }
                        return _helperCard(status: switch (call.state.value) {
                          CallState.waiting || CallState.connecting => _comingText,
                          CallState.failed => 'ما زبط الاتصال. اطلب من بابا أو ماما يساعدوك.',
                          CallState.elsewhere => 'الجلسة مفتوحة على جهاز آخر',
                          _ => null,
                        });
                      },
                    ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Container(
                margin: const EdgeInsetsDirectional.only(end: 20, bottom: 16),
                width: 96,
                height: 128,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.surface, width: 2),
                  color: AppColors.primaryLight,
                ),
                child: call != null
                    ? RTCVideoView(call.localRenderer,
                        mirror: true, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
                    : cam != null && cam.value.isInitialized
                        ? CameraPreview(cam)
                        : Center(
                            child: ChildAvatar(
                                radius: 34, name: widget.child.name, photo: widget.child.photo)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _round(_mic ? Icons.mic_rounded : Icons.mic_off_rounded,
                      _mic ? 'اكتم الصوت' : 'شغّل الصوت', Colors.white24, () {
                    setState(() => _mic = !_mic);
                    call?.setMic(_mic);
                  }),
                  const SizedBox(width: 24),
                  _round(Icons.call_end_rounded, 'اخرج من المكالمة', AppColors.error,
                      () => Navigator.pop(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _round(IconData icon, String label, Color bg, VoidCallback onTap) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: bg,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
                width: 68, height: 68, child: Icon(icon, size: 30, color: Colors.white)),
          ),
        ),
      );
}

BoxDecoration _card() => BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6)),
      ],
    );

// ===================================================================
// Profile
// ===================================================================

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key, required this.child, this.onMessage});
  final ChildProfile child;

  /// "Message" عند الصديق المساعد ← تبويب الشات (null = ما في محادثة تحت 10 سنين)
  final VoidCallback? onMessage;

  @override
  Widget build(BuildContext context) {
    final p = progressOf(child);
    final total = journeyItems.length;
    final badges = badgesOf(p).where((b) => b.earned).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 24),
      children: [
        const Center(child: Text('ملفي', style: TextStyle(fontSize: 16, color: kidInk))),
        const SizedBox(height: 16),
        // بطاقة الطفل: الصورة، الاسم، العمر، المستوى
        Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: _card(),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(color: kidTeal, shape: BoxShape.circle),
                child: ChildAvatar(radius: 46, name: child.name, photo: child.photo),
              ),
              const SizedBox(height: 10),
              Text(child.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kidInk)),
              Text('${child.age} سنوات', style: const TextStyle(fontSize: 13, color: kidGrey)),
              const SizedBox(height: 8),
              KidPill('⭐ المستوى ${levelOf(p.points)}', bg: AppColors.warningLight, fg: AppColors.warningDarker),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _stat(Icons.star_rounded, AppColors.warning, '${p.points}', 'نقطة'),
            const SizedBox(width: 10),
            _stat(Icons.local_fire_department_rounded, AppColors.warningDark, '${p.streak}', streakDaysLabel(p.streak)),
            const SizedBox(width: 10),
            _stat(Icons.military_tech_rounded, kidPurple, '$badges', 'أوسمة'),
          ],
        ),
        const SizedBox(height: 14),
        _helperCard(),
        const SizedBox(height: 14),
        _feelingsWeek(p),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('رحلتي', style: TextStyle(fontSize: 16, color: kidInk))),
                  Text('${p.completedLetters} من $total إشارة',
                      style: const TextStyle(fontSize: 12, color: AppColors.primaryDarkHover)),
                ],
              ),
              const SizedBox(height: 10),
              GradientBar(p.completedLetters / total),
            ],
          ),
        ),
      ],
    );
  }

  /// "مشاعري هالأسبوع": وجه عبر لكل يوم من آخر 7 أيام (اليوم محوّط)
  Widget _feelingsWeek(ChildProgress p) {
    const days = ['أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'];
    final now = childModeClock();
    final today = DateTime(now.year, now.month, now.day);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(child: Text('مشاعري', style: TextStyle(fontSize: 16, color: kidInk))),
              Text('هذا الأسبوع', style: TextStyle(fontSize: 12, color: kidGrey)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 6; i >= 0; i--)
                Expanded(child: _dayFace(p, today.subtract(Duration(days: i)), days[today.subtract(Duration(days: i)).weekday % 7], i == 0)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dayFace(ChildProgress p, DateTime day, String label, bool isToday) {
    CheckIn? c;
    for (final x in p.checkIns) {
      if (x.time.year == day.year && x.time.month == day.month && x.time.day == day.day) c = x;
    }
    return Semantics(
      label: c == null ? '$label: لا يوجد' : '$label: ${c.feeling.name}',
      excludeSemantics: true,
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c == null ? AppColors.neutralLight : AppColors.primaryLight,
              border: Border.all(color: isToday ? kidTeal : Colors.transparent, width: 2),
            ),
            child: c == null ? null : Image.asset(feelingFacePath(c.feeling.name), cacheWidth: 96),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(fontSize: 10, color: isToday ? kidInk : kidGrey, fontWeight: isToday ? FontWeight.w700 : null)),
        ],
      ),
    );
  }
  Widget _stat(IconData icon, Color color, String value, String label) => Expanded(
        child: Semantics(
          label: '$value $label',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            decoration: _card(),
            child: Column(
              children: [
                Icon(icon, size: 28, color: color),
                const SizedBox(height: 6),
                Text(value,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.neutral)),
              ],
            ),
          ),
        ),
      );

  Widget _cardTitle(IconData icon, Color color, String text) => Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: kidTitle)),
          ),
        ],
      );

  /// "My Helper Friend": الأخصائي كشخصية كرتونية وصديق
  Widget _helperCard() {
    final helper = helperOf(child);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _cardTitle(Icons.person_rounded, kidPurple, 'صديقي المساعد')),
              const Icon(Icons.favorite_rounded, size: 18, color: Color(0xFFEC4899)),
            ],
          ),
          const SizedBox(height: 12),
          if (helper == null)
            const Text('صديقك المساعد قادم قريبًا 💙',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kidGrey))
          else
            ValueListenableBuilder(
              valueListenable: cameraSessions,
              builder: (context, _, _) {
                final s = cameraSessionOf(child);
                final sub = s != null && s.status == CameraStatus.approved
                    ? 'وقت الفيديو: ${friendlyTime(s.time)}'
                    : 'موجود دائمًا ليساعدك 💙';
                return Row(
                  children: [
                    HelperAvatar(helper: helper, size: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(helper.name,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w900, color: kidInk)),
                          Text(sub,
                              style: const TextStyle(fontSize: 12, color: AppColors.neutral)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (onMessage != null)
                    Semantics(
                      button: true,
                      label: 'اكتب لـ ${helper.name}',
                      excludeSemantics: true,
                      child: Material(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(24),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: onMessage,
                          child: const SizedBox(
                            height: 48,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.chat_rounded, size: 18, color: kidTealDark),
                                  SizedBox(width: 6),
                                  Text('رسالة',
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: kidTealDark)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
