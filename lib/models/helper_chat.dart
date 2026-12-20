import '../demo.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

import '../screens/child_switcher_sheet.dart';
import 'care_plan_data.dart' show arabicMonths;
import 'child_progress.dart';

// ===================================================================
// شات الطفل مع "صديقه المساعد" (الأخصائي) + جلسات الكاميرا
// TODO: Firestore — children/{childId}/helperChat و cameraSessions
// ===================================================================

class ChatMsg {
  const ChatMsg({
    required this.fromChild,
    required this.text,
    required this.time,
    this.sticker = false,
    this.image,
    this.activity,
    this.video,
    this.secs,
  });

  /// ملاحظة فيديو (زي واتساب): مسارها على Supabase، أو "file:..." على هالجوال
  final String? video;

  /// طول الفيديو بالثواني
  final int? secs;

  /// نشاط بعته الأخصائي (بطاقة بتفتح اللعبة): 'cloud' | 'feelings' | 'proud'
  final String? activity;

  final bool fromChild;
  final String text;
  final DateTime time;

  /// إيموجي/ستيكر إشارة (بيطلع كبير بدون فقاعة)
  final bool sticker;

  /// ملصق عبر (صورة من assets/images/stickers/)، [text] وصفه
  final String? image;
}

/// من هالعمر الطفل بيكتب بالمحادثة. الأصغر: ملصقات بس (اللي فتحها بالإنجازات)،
/// والأخصائي بيرد عليه بتشجيع جاهز ([praiseReplies]) بلا كتابة
const chatTypingAge = 10;
bool childCanType(int age) => age >= chatTypingAge;

/// ردود الأخصائي على طفل أصغر من [chatTypingAge]
const praiseReplies = ['برافو! 👏', 'أحسنت! ⭐', 'رائع! 🎉', 'أنا فخور بك 💙', 'استمر! 💪', 'شكرًا لك 🌟'];

final _chats = <String, List<ChatMsg>>{};

/// بيزيد كل ما تنبعت رسالة
final chatChanged = ValueNotifier<int>(0);

List<ChatMsg> chatOf(ChildProfile child) =>
    _chats.putIfAbsent(child.name, () => _demoChat(child));

// ===== ملاحظات (زي ملاحظات واتساب) بدل المحادثة =====
// كل ملاحظة سطر قصير أو ملصق، بتختفي بعد 24 ساعة. الطفل بيبعت 3 بس كل 24 ساعة
// (نافذة متحرّكة: كل خانة بترجع بعد 24 ساعة من الملاحظة اللي أخدتها).
// الأخصائي بيبعت ملاحظات كمان (بلا حد).

const noteLifetime = Duration(hours: 24);
const childNotesPerDay = 3;
const noteMaxLength = 60;

/// الملاحظات اللي لسا ما خلص عمرها (أقدم ← أحدث)
List<ChatMsg> notesOf(ChildProfile child) {
  final from = childModeClock().subtract(noteLifetime);
  return [for (final m in chatOf(child)) if (m.time.isAfter(from)) m];
}

/// ملاحظات الطفل بآخر 24 ساعة
List<ChatMsg> _childNotesInWindow(ChildProfile child) => [for (final m in notesOf(child)) if (m.fromChild) m];

/// كم ملاحظة باقية للطفل هلق
int childNotesLeft(ChildProfile child) =>
    (childNotesPerDay - _childNotesInWindow(child).length).clamp(0, childNotesPerDay);

/// إمتى بترجع أول خانة (null = في خانات فاضية)
DateTime? nextChildNoteAt(ChildProfile child) {
  if (childNotesLeft(child) > 0) return null;
  return _childNotesInWindow(child).first.time.add(noteLifetime);
}

/// النص بحد [noteMaxLength] (بالأحرف الظاهرة، عشان الإيموجي ما تنقص بالنص)
String clampNote(String text) {
  final c = text.trim().characters;
  return c.length <= noteMaxLength ? c.toString() : c.take(noteMaxLength).toString();
}

/// الطفل بيبعت ملاحظة. بيرجع false إذا خلصت ملاحظاته لهالـ 24 ساعة.
bool sendChildMessage(ChildProfile child, String text,
    {bool sticker = false, String? image, String? video, int? secs}) {
  if (childNotesLeft(child) == 0) return false;
  chatOf(child).add(ChatMsg(
    fromChild: true,
    text: clampNote(text),
    time: childModeClock(),
    sticker: sticker || image != null,
    image: image,
    video: video,
    secs: secs,
  ));
  // "Communication Star": كل رسالة/ستيكر بتنحسب
  progressOf(child).signsShared++;
  progressChanged.value++;
  chatChanged.value++;
  onChatSent?.call(child, chatOf(child).last);
  return true;
}

/// الأخصائي بعت ملاحظة للطفل (بتبيّن عند الطفل 24 ساعة)
void sendTherapistMessage(ChildProfile child, String text, {String? activity, String? video, int? secs}) {
  chatOf(child).add(ChatMsg(
      fromChild: false,
      text: clampNote(text),
      time: childModeClock(),
      activity: activity,
      video: video,
      secs: secs));
  chatChanged.value++;
  onChatSent?.call(child, chatOf(child).last);
}

/// بيوصل الرسائل الجديدة لـ Firestore (bookings/{id}/messages) — بيعيّنه care_sync
void Function(ChildProfile child, ChatMsg msg)? onChatSent;

/// الحجز المدفوع لطفل (عشان مسار فيديو الملاحظة على Supabase) — بيعيّنه care_sync.
/// null = ما في حجز (الديمو): الفيديو بيضل على الجهاز.
String? Function(String childName)? videoNoteBookingOf;

/// محادثة جاية من Firestore (بتحل محل اللي بالذاكرة)
void applyRemoteChat(String childName, List<ChatMsg> msgs) {
  _chats[childName] = msgs;
  chatChanged.value++;
}

/// أطفال مش بقائمة ولي الأمر (على جوال الأخصائي): بيعبّيهم care_sync من الحجوزات
final remoteChildren = <String, ChildProfile>{};

/// أنشطة الأخصائي اللي بيقدر يبعتها (المعرّف، الاسم، الوصف)
const chatActivities = <(String, String, String)>[
  ('cloud', 'الغيمة', 'تمرين تنفّس • 3 دقائق'),
  ('feelings', 'اعرف الشعور', 'لعبة مشاعر • 5 دقائق'),
  ('proud', 'صندوق الأشياء اللي بحبها فيّ', 'لعبة • 5 دقائق'),
];

// ===== أنشطة خاصة بالأخصائي =====
// مخفية عن الطفل، والأخصائي بيفتحها له بمفتاح من ملفه (تاب «النشاط»).
// لما تنفتح بتظهر بشاشة «هيا نلعب»، ولما تنسكّر بتختفي.
// على Firestore: bookings/{id}.therapistActivities (قائمة المعرّفات)

/// (المعرّف، الاسم، الوصف للأخصائي)
const therapistOnlyActivities = <(String, String, String)>[
  ('coloring', 'لوّن الأشكال', 'أشكال هندسية كبيرة يلوّنها الطفل بإصبعه، لتدريب التحكّم بحركة اليد'),
];

/// الأنشطة المفتوحة لكل طفل (المفتاح اسم الطفل)
final therapistActivities = ValueNotifier<Map<String, Set<String>>>(const {});

bool therapistActivityOn(String childName, String id) => therapistActivities.value[childName]?.contains(id) ?? false;

/// الأخصائي فتح/سكّر نشاط لطفل
void setTherapistActivity(String childName, String id, bool on) {
  final ids = {...?therapistActivities.value[childName]};
  if (!(on ? ids.add(id) : ids.remove(id))) return;
  therapistActivities.value = {...therapistActivities.value, childName: ids};
  onTherapistActivitiesChanged?.call(childName, ids);
}

/// بيوصل التغيير لـ Firestore — بيعيّنه firestore_sync
void Function(String childName, Set<String> ids)? onTherapistActivitiesChanged;

/// جاي من Firestore (ما بيرجع ينكتب)
void applyRemoteTherapistActivities(String childName, Set<String> ids) {
  final old = therapistActivities.value[childName] ?? const {};
  if (old.length == ids.length && old.containsAll(ids)) return;
  therapistActivities.value = {...therapistActivities.value, childName: ids};
}

(String, String, String)? chatActivity(String? id) {
  for (final a in chatActivities) {
    if (a.$1 == id) return a;
  }
  return null;
}

/// الأخصائي أعطى الطفل "وسام من رفيقي": بيتسجّل بجوائزه وبتوصله رسالة.
/// بيرجع false إذا الطفل مش على هالجهاز (لحد ما يصير Firestore).
// TODO: Firestore — children/{childId}/progress.therapistBadges
bool awardTherapistBadge(String childName, {String note = 'لأنك كنت شجاع'}) {
  final child = childNamed(childName);
  if (child == null) return false;
  progressOf(child).therapistBadges++;
  progressChanged.value++;
  sendTherapistMessage(child, '🏅 أعطيتك وسام من رفيقك $note!');
  return true;
}

/// الطفل بالاسم (الأخصائي بيعرف أطفاله بالاسم لحد ما يصير childId)
ChildProfile? childNamed(String name) {
  for (final c in demoChildren) {
    if (c.name == name) return c;
  }
  return remoteChildren[name];
}

List<ChatMsg> _demoChat(ChildProfile child) {
  if (!demoMode || child.name != 'آدم حسن') return [];
  final t = childModeClock();
  final day = DateTime(t.year, t.month, t.day, 10, 30);
  return [
    ChatMsg(
        fromChild: false,
        text: 'مرحبا آدم! كيفك اليوم؟ 😊',
        time: day),
    ChatMsg(
        fromChild: true,
        text: 'أنا قلقان شوي من المدرسة.',
        time: day.add(const Duration(minutes: 2))),
    // زي التصميم: الأخصائي بعت نشاط (بطاقة بتفتح لعبة الغيمة)
    ChatMsg(
        fromChild: false,
        text: 'شكرًا إنك حكيتلي! يلا نلعب لعبة الغيمة سوا عشان تهدى',
        activity: 'cloud',
        time: day.add(const Duration(minutes: 9))),
  ];
}

// ===== جلسات الكاميرا =====
// الكاميرا مطفية دايماً. الأخصائي بيطلب جلسة قبلها بيوم ← ولي الأمر بيوافق أو
// بيرفض ← بالوقت الأخصائي بيشغّلها. ما في تسجيل فيديو.

enum CameraStatus { pending, approved, declined }

class CameraSession {
  const CameraSession({
    required this.childName,
    required this.therapist,
    required this.time,
    this.minutes = 30,
    this.status = CameraStatus.pending,
    this.live = false,
  });

  final String childName;
  final String therapist; // الاسم الكامل (للولي)
  final DateTime time;
  final int minutes;
  final CameraStatus status;

  /// الأخصائي شغّل الجلسة هلق (بس بعد موافقة الولي)
  final bool live;

  /// الطفل بيقدر يدخل هلق؟ الأخصائي شغّلها، أو وقت جلسة موافَق عليها (من 10 دقايق قبل لآخرها)
  bool get isLiveNow {
    if (status != CameraStatus.approved) return false;
    if (live) return true;
    final now = childModeClock();
    return !now.isBefore(time.subtract(const Duration(minutes: 10))) &&
        now.isBefore(time.add(Duration(minutes: minutes)));
  }

  CameraSession copyWith({CameraStatus? status, bool? live}) => CameraSession(
        childName: childName,
        therapist: therapist,
        time: time,
        minutes: minutes,
        status: status ?? this.status,
        live: live ?? this.live,
      );
}

final cameraSessions = ValueNotifier<Map<String, CameraSession>>(_demoSessions());

CameraSession? cameraSessionOf(ChildProfile child) =>
    cameraSessions.value[child.name];

void _put(CameraSession s) =>
    cameraSessions.value = {...cameraSessions.value, s.childName: s};

/// ولي الأمر حجز جلسة فيديو بنفسه ← الجلسة موافق عليها من الأول
void scheduleApprovedCameraSession(ChildProfile child, String therapist, DateTime time,
    {int minutes = 45}) {
  _put(CameraSession(
    childName: child.name,
    therapist: therapist,
    time: time,
    minutes: minutes,
    status: CameraStatus.approved,
  ));
}

/// ولي الأمر بيوافق/بيرفض
void answerCameraSession(ChildProfile child, {required bool allow}) {
  final s = cameraSessionOf(child);
  if (s == null) return;
  _put(s.copyWith(
      status: allow ? CameraStatus.approved : CameraStatus.declined));
}

/// الأخصائي بيشغّل الجلسة (من تطبيق الأخصائي). ما بتشتغل بدون موافقة الولي.
// TODO: من تطبيق الأخصائي + WebRTC
bool startCameraSession(ChildProfile child) {
  final s = cameraSessionOf(child);
  if (s == null || s.status != CameraStatus.approved) return false;
  _put(s.copyWith(live: true));
  return true;
}

/// الجلسة انلغت ← الكاميرا ما بتشتغل
void clearCameraSession(ChildProfile child) =>
    cameraSessions.value = {...cameraSessions.value}..remove(child.name);

void endCameraSession(ChildProfile child) {
  final s = cameraSessionOf(child);
  if (s != null) _put(s.copyWith(live: false));
}

Map<String, CameraSession> _demoSessions() {
  if (!demoMode) return {};
  // DEMO: Dr. Malak طلبت جلسة كاميرا مع Adam بكرة الساعة 4
  final t = childModeClock();
  return {
    'آدم حسن': CameraSession(
      childName: 'آدم حسن',
      therapist: 'د. ملك المسلاتي',
      time: DateTime(t.year, t.month, t.day + 1, 16),
    ),
  };
}

/// تغيير اسم الطفل / حذفه
void moveChildChat(String from, String to) {
  final c = _chats.remove(from);
  if (c != null) _chats[to] = c;
  final s = cameraSessions.value[from];
  if (s != null) {
    final m = {...cameraSessions.value}..remove(from);
    m[to] = CameraSession(
        childName: to,
        therapist: s.therapist,
        time: s.time,
        minutes: s.minutes,
        status: s.status,
        live: s.live);
    cameraSessions.value = m;
  }
  chatChanged.value++;
}

void forgetChildChat(String name) {
  _chats.remove(name);
  cameraSessions.value = {...cameraSessions.value}..remove(name);
  chatChanged.value++;
}

/// للاختبارات
void resetHelperData() {
  _chats.clear();
  therapistActivities.value = const {};
  chatChanged.value = 0;
  cameraSessions.value = _demoSessions();
}

/// "غداً، 4:00 م" / "اليوم، 10:30 ص" / "18 تشرين الأول، 4:00 م"
String friendlyTime(DateTime t) {
  final now = childModeClock();
  final today = DateTime(now.year, now.month, now.day);
  final d = DateTime(t.year, t.month, t.day);
  final day = switch (d.difference(today).inDays) {
    0 => 'اليوم',
    1 => 'غداً',
    -1 => 'أمس',
    _ => '${t.day} ${arabicMonths[t.month - 1]}',
  };
  return '$day، ${clockOnly(t)}';
}

/// "4:00 م"
String clockOnly(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'ص' : 'م'}';
}
