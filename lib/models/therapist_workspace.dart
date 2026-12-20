// بيانات تطبيق الأخصائي (الأطفال، الجلسات، التنبيهات، الرسائل).
//
// طلبات الربط حقيقية: نفس linkRequests اللي بيبعتها ولي الأمر، والقبول/الرفض
// بيوصل لولي الأمر كإشعار. الباقي تجريبي للأخصائي التجريبي.
// TODO: Firestore (therapists/{uid}/children, sessions, flags, chats)
library;

import 'package:flutter/foundation.dart';

import '../demo.dart' show demoMode;
import '../screens/child_switcher_sheet.dart';
import '../screens/link_therapist_screens.dart';
import 'care_plan_data.dart';
import 'child_progress.dart';
import 'helper_chat.dart' show clockOnly;
import 'protection_request.dart';
import 'therapist_reports.dart';
import 'therapist.dart';

/// طفل مربوط بالأخصائي (كيف بيشوفه الأخصائي)
class TherapistChild {
  const TherapistChild({
    required this.name,
    required this.age,
    required this.level,
    required this.guardian,
    this.photo,
    this.track = 'لغة الإشارة الفلسطينية',
    this.mood,
    this.needsAttention = false,
    this.inactiveDays = 0,
    this.lastActive = '',
    this.nextSession,
    this.stage = 'المرحلة 1 · الحروف الأولى',
    this.signsDone = 0,
    this.signsTotal = 26,
    this.week = const [],
    this.lessonsThisWeek = 0,
    this.streak = 0,
    this.checkInsThisWeek = 0,
    this.planEnds,
  });

  final String name, level, guardian, track, lastActive, stage;
  final int age, inactiveDays, signsDone, signsTotal, lessonsThisWeek, streak, checkInsThisWeek;
  final String? photo;

  /// آخر شعور (null = ما سجّل)
  final Feeling? mood;
  final bool needsAttention;

  /// "Today 4:00 PM" (null = ما في جلسة محجوزة)
  final String? nextSession;

  /// مشاعر الأسبوع من الأحد للسبت (null = ما سجّل هداك اليوم)
  final List<Feeling?> week;

  /// لوين الخطة مدفوعة (null = لسا ما استلم الدفعة الأولى)
  final DateTime? planEnds;

  bool get planActive => planEnds != null && childModeClock().isBefore(planEnds!);

  String get firstName => name.split(' ').first;
  String get guardianFirstName => guardian.split(' ').first;

  TherapistChild withPlanUntil(DateTime ends) => TherapistChild(
        name: name,
        age: age,
        level: level,
        guardian: guardian,
        photo: photo,
        track: track,
        mood: mood,
        needsAttention: needsAttention,
        inactiveDays: inactiveDays,
        lastActive: lastActive,
        nextSession: nextSession,
        stage: stage,
        signsDone: signsDone,
        signsTotal: signsTotal,
        week: week,
        lessonsThisWeek: lessonsThisWeek,
        streak: streak,
        checkInsThisWeek: checkInsThisWeek,
        planEnds: ends,
      );
}

/// تقدّم الطفل الحقيقي (من Firestore، إذا ولي الأمر سامح بمشاركة التقارير)
/// ← اللي بيشوفه الأخصائي: آخر شعور، مشاعر الأسبوع، الدروس، الغياب...
TherapistChild childWithProgress(TherapistChild c, ChildProgress p, {DateTime? now}) {
  final t = now ?? childModeClock();
  final today = DateTime(t.year, t.month, t.day);
  final sunday = today.subtract(Duration(days: today.weekday % 7));
  DateTime day(DateTime x) => DateTime(x.year, x.month, x.day);
  final sorted = [...p.checkIns]..sort((a, b) => a.time.compareTo(b.time));
  // آخر شعور بكل يوم من الأحد للسبت
  final week = List<Feeling?>.filled(7, null);
  for (final ci in sorted) {
    final i = day(ci.time).difference(sunday).inDays;
    if (i >= 0 && i < 7) week[i] = ci.feeling;
  }
  final lastActive = [
    ...p.activeDays,
    for (final ci in p.checkIns) day(ci.time),
  ].fold<DateTime?>(null, (a, d) => a == null || d.isAfter(a) ? d : a);
  final idle = lastActive == null ? null : today.difference(lastActive).inDays;
  return TherapistChild(
    name: c.name,
    age: c.age,
    level: c.level,
    guardian: c.guardian,
    photo: c.photo,
    track: c.track,
    mood: sorted.isEmpty ? null : sorted.last.feeling,
    needsAttention: sorted.any((ci) => ci.needsAttention && today.difference(day(ci.time)).inDays < 7),
    inactiveDays: idle != null && idle >= 3 ? idle : 0,
    lastActive: switch (idle) {
      null => 'لم يبدأ بعد',
      0 => 'نشط اليوم',
      1 => 'نشط أمس',
      final n => 'آخر نشاط قبل $n أيام',
    },
    nextSession: c.nextSession,
    stage: c.stage,
    signsDone: p.completedLetters.clamp(0, c.signsTotal),
    signsTotal: c.signsTotal,
    week: week,
    lessonsThisWeek: p.activeDays.where((d) => !d.isBefore(sunday)).length,
    streak: p.streak,
    checkInsThisWeek: week.whereType<Feeling>().length,
    planEnds: c.planEnds,
  );
}

/// جلسة اليوم
typedef TherapistSession = ({String time, String child, String kind, bool confirmed});

/// تنبيه بيحتاج مراجعة سريرية
class AttentionFlag {
  const AttentionFlag({
    required this.child,
    required this.title,
    required this.detail,
    this.severity = 'high',
    this.reviewed = false,
    this.kind = FlagKind.worried,
    this.protection = false,
    this.reasons = const [],
    this.tag = '',
  });

  /// وسم الشعور بطلب الحماية: "حزينة · العائلة"
  final String tag;

  final String child, title, detail;

  /// 'high' (برتقالي) أو 'low' (رمادي)
  final String severity;
  final bool reviewed;
  final FlagKind kind;

  /// حالة حسّاسة (حزن بسبب العائلة...) ← الزر الأساسي "طلب حماية الطفل"
  final bool protection;

  /// أسباب طلب الحماية المقترحة مسبقًا
  final List<String> reasons;

  AttentionFlag reviewedCopy() => AttentionFlag(
        child: child,
        title: title,
        detail: detail,
        severity: severity,
        reviewed: true,
        kind: kind,
        protection: protection,
        reasons: reasons,
        tag: tag,
      );
}

/// نوع التنبيه (بيحدد الأيقونة)
enum FlagKind { sad, worried, inactive }

/// محادثة بقائمة الرسائل
typedef TherapistChat = ({
  String name,

  /// "ولية أمر آدم" / "12 سنة · ملاحظات الطفل"
  String about,
  String last,
  String time,
  int unread,
  bool withSigns,
  bool guardian,
});

// ===================================================================
// البيانات التجريبية
// ===================================================================

ChildProfile? _sample(String name) {
  for (final c in sampleChildren) {
    if (c.name == name) return c;
  }
  return null;
}

final therapistChildren = ValueNotifier<List<TherapistChild>>(_demoChildren());

/// تجريبي: خطة فعّالة لسا فيها وقت، أو خطة انتهت من أيام وبانتظار الدفع
DateTime _demoPlanEnds(int daysFromNow) => childModeClock().add(Duration(days: daysFromNow));

List<TherapistChild> _demoChildren() => [
      TherapistChild(
        planEnds: _demoPlanEnds(12),
        name: 'آدم حسن',
        age: 8,
        level: 'مبتدئ',
        guardian: 'سارة حسن (الأم)',
        photo: _sample('آدم حسن')?.photo,
        mood: Feeling.worried,
        needsAttention: true,
        lastActive: 'قبل ساعتين',
        nextSession: 'اليوم 4:00 م',
        stage: 'المرحلة 2 · الاحتياجات اليومية',
        signsDone: 18,
        week: const [
          Feeling.happy,
          Feeling.happy,
          Feeling.worried,
          Feeling.worried,
          Feeling.worried,
          Feeling.calm,
          Feeling.happy,
        ],
        lessonsThisWeek: 4,
        streak: 7,
        checkInsThisWeek: 5,
      ),
      TherapistChild(
        planEnds: _demoPlanEnds(20),
        name: 'لينا عودة',
        age: 7,
        level: 'متوسط',
        guardian: 'منى عودة (الأم)',
        mood: Feeling.happy,
        lastActive: 'قبل 4 ساعات',
        nextSession: 'اليوم 5:00 م',
        signsDone: 11,
        lessonsThisWeek: 3,
        streak: 4,
        checkInsThisWeek: 4,
      ),
      TherapistChild(
        planEnds: _demoPlanEnds(8),
        name: 'يوسف صالح',
        age: 12,
        level: 'متمكّن',
        guardian: 'خالد صالح (الأب)',
        mood: Feeling.calm,
        lastActive: 'أمس',
        nextSession: 'اليوم 6:30 م',
        stage: 'المرحلة 3 · المدرسة والأصدقاء',
        signsDone: 22,
        lessonsThisWeek: 5,
        streak: 9,
        checkInsThisWeek: 6,
      ),
      TherapistChild(
        planEnds: _demoPlanEnds(-3),
        name: 'عمر خليل',
        age: 10,
        level: 'مبتدئ',
        guardian: 'منى خليل (الأم)',
        inactiveDays: 6,
        lastActive: 'قبل 6 أيام',
        signsDone: 5,
      ),
    ];

final attentionFlags = ValueNotifier<List<AttentionFlag>>(_demoFlags());

// مرتّبة حسب الأهمية: الحالات الحساسة أولًا
List<AttentionFlag> _demoFlags() => const [
      AttentionFlag(
        child: 'لينا عودة',
        title: 'سجّلت أنها حزينة بسبب العائلة، وفاتها درسان.',
        detail: 'آخر تسجيل: اليوم، 4:05 م · فاتها تمرينان',
        kind: FlagKind.sad,
        protection: true,
        reasons: ['توتر داخل الأسرة', 'حزن متكرر'],
        tag: 'حزينة · العائلة',
      ),
      AttentionFlag(
        child: 'آدم حسن',
        title: 'شعر بالقلق 3 أيام متتالية (الخميس – السبت). السبب: المدرسة.',
        detail: 'آخر تسجيل: السبت 8:10 ص',
      ),
      AttentionFlag(
        child: 'عمر خليل',
        title: 'لم يفتح عبّر منذ 6 أيام.',
        detail: 'آخر نشاط: الأحد 27 أيلول · هدف الأسبوع: 50 دقيقة',
        severity: 'low',
        kind: FlagKind.inactive,
      ),
      AttentionFlag(
        child: 'يوسف صالح',
        title: 'متابعات قصيرة طوال الأسبوع.',
        detail: 'راجعتها د. المسلاتي في 1 تشرين الأول',
        severity: 'low',
        reviewed: true,
      ),
    ];

/// الأخصائي راجع التنبيه
void markFlagReviewed(AttentionFlag f) {
  attentionFlags.value = [
    for (final x in attentionFlags.value) identical(x, f) ? x.reviewedCopy() : x,
  ];
  reviewedFlagKeys.add(flagKey(f));
  onFlagReviewed?.call(flagKey(f));
}

/// مفتاح ثابت للتنبيه (الطفل + النوع + آخر تسجيل) — حالة جديدة = مفتاح جديد
String flagKey(AttentionFlag f) => '${f.child}|${f.kind.name}|${f.detail}';

/// التنبيهات اللي راجعها الأخصائي (بتنحفظ بـ therapists/{uid}/private/flags)
final reviewedFlagKeys = <String>{};

/// بيحفظ المراجعة على Firestore — بيعيّنه firestore_sync
void Function(String key)? onFlagReviewed;

/// تنبيهات طفل من تقدّمه الحقيقي:
/// - نفس الشعور السلبي 3 أيام ورا بعض (التطبيق بيعلّمه needsAttention) آخر 7 أيام.
///   إذا السبب العائلة ← حالة حسّاسة (طلب حماية الطفل).
/// - ما فتح عبّر 3 أيام أو أكثر.
List<AttentionFlag> flagsFromProgress(String child, ChildProgress p, {DateTime? now, bool girl = false}) {
  String g(String boy, String g) => girl ? g : boy;
  final t = now ?? childModeClock();
  final today = DateTime(t.year, t.month, t.day);
  DateTime day(DateTime x) => DateTime(x.year, x.month, x.day);
  String when(DateTime x) {
    final d = today.difference(day(x)).inDays;
    final clock = '${x.hour > 12 ? x.hour - 12 : (x.hour == 0 ? 12 : x.hour)}:${x.minute.toString().padLeft(2, '0')} '
        '${x.hour < 12 ? 'ص' : 'م'}';
    return switch (d) { 0 => 'اليوم، $clock', 1 => 'أمس، $clock', _ => 'قبل $d أيام، $clock' };
  }

  final first = child.split(' ').first;
  final out = <AttentionFlag>[];
  final recent = [
    for (final c in p.checkIns)
      if (c.needsAttention && today.difference(day(c.time)).inDays < 7) c,
  ]..sort((a, b) => a.time.compareTo(b.time));
  if (recent.isNotEmpty) {
    final last = recent.last;
    final label = girl ? _feelingLabelF(last.feeling) : feelingLabel(last.feeling);
    final topic = last.topic;
    final family = topic != null && topic.contains('العائلة');
    final days = p.checkIns
        .where((c) => c.feeling == last.feeling && today.difference(day(c.time)).inDays < 7)
        .map((c) => day(c.time))
        .toSet()
        .length;
    out.add(AttentionFlag(
      child: child,
      title: '${g('سجّل', 'سجّلت')} $first ${g('أنه', 'أنها')} $label $days أيام هذا الأسبوع.'
          '${topic == null ? '' : ' السبب: $topic.'}',
      detail: 'آخر تسجيل: ${when(last.time)}',
      kind: last.feeling == Feeling.sad ? FlagKind.sad : FlagKind.worried,
      protection: family,
      reasons: family ? const ['توتر داخل الأسرة', 'حزن متكرر'] : const [],
      tag: family ? '$label · العائلة' : '',
    ));
  }
  final active = [...p.activeDays, for (final c in p.checkIns) day(c.time)];
  if (active.isNotEmpty) {
    final lastActive = active.reduce((a, b) => a.isAfter(b) ? a : b);
    final idle = today.difference(lastActive).inDays;
    if (idle >= 3) {
      out.add(AttentionFlag(
        child: child,
        title: 'لم ${g('يفتح', 'تفتح')} $first عبّر منذ $idle أيام.',
        detail: 'آخر نشاط: ${lastActive.day}/${lastActive.month}',
        severity: 'low',
        kind: FlagKind.inactive,
      ));
    }
  }
  return [
    for (final f in out) reviewedFlagKeys.contains(flagKey(f)) ? f.reviewedCopy() : f,
  ];
}

String _feelingLabelF(Feeling f) => switch (f) {
      Feeling.happy => 'سعيدة',
      Feeling.calm => 'هادئة',
      Feeling.sad => 'حزينة',
      Feeling.worried => 'قلقة',
      Feeling.angry => 'غاضبة',
      Feeling.tired => 'متعبة',
    };

/// تنبيهات طفل جديدة (من تقدّمه) بتحل محل تنبيهاته القديمة. الحساسة أولًا.
void applyChildFlags(String child, List<AttentionFlag> flags) {
  final all = [
    for (final f in attentionFlags.value)
      if (f.child != child) f,
    ...flags,
  ];
  int rank(AttentionFlag f) => f.reviewed ? 3 : (f.protection ? 0 : (f.severity == 'high' ? 1 : 2));
  attentionFlags.value = all..sort((a, b) => rank(a).compareTo(rank(b)));
}

const List<TherapistSession> todaySessions = [
  (time: '4:00 م', child: 'آدم حسن', kind: 'جلسة فيديو', confirmed: true),
  (time: '5:00 م', child: 'لينا عودة', kind: 'مراجعة التقدّم', confirmed: true),
  (time: '6:30 م', child: 'يوسف صالح', kind: 'متابعة مع ولي الأمر', confirmed: false),
];

/// زي التصميم (Therapist 22): الأهل + محادثات الأطفال من 10 لـ 16 سنة بس
const List<TherapistChat> therapistChats = [
  (name: 'سارة حسن', about: 'ولية أمر آدم', last: 'كان مبسوطًا جدًا، وبدأ يستخدم إشارة «ساعدني» في البيت.',
      time: '10:20 ص', unread: 1, withSigns: false, guardian: true),
  (name: 'يوسف صالح', about: '12 سنة · ملاحظات الطفل', last: 'عندي امتحان بكرة وأنا قلقان شوي.',
      time: 'أمس', unread: 1, withSigns: true, guardian: false),
  (name: 'منى عودة', about: 'ولية أمر لينا', last: 'شكرًا دكتورة، سنجرّب التمرين اليوم.',
      time: 'الأحد', unread: 0, withSigns: false, guardian: true),
];

/// رسالة أول المحادثة (قبل أي رسالة حقيقية)
String chatIntro(String name) => 'يمكنك الآن التواصل مع $name 💙';

/// محادثات الأخصائي: الديمو ← [therapistChats]. الحساب الحقيقي ← وحدة لكل عائلة
/// مرتبطة (بتنضاف لحالها أول ما يتأكد الحجز)، ومحادثة الطفل حسب عمره.
/// ما في "رسالة جديدة": المحادثات بتيجي من الحجوزات بس.
List<TherapistChat> therapistChatList() {
  if (demoMode) return therapistChats;
  return [
    for (final c in therapistChildren.value) ...[
      (
        name: c.guardian.split(' (').first,
        about: 'وليّ أمر ${c.firstName}',
        last: chatIntro(c.guardian.split(' (').first),
        time: '',
        unread: 0,
        withSigns: false,
        guardian: true,
      ),
      if (childChatAllowed(c.age))
        (
          name: c.name,
          about: '${c.age} سنة · ملاحظات الطفل',
          last: chatIntro(c.firstName),
          time: '',
          unread: 0,
          withSigns: true,
          guardian: false,
        ),
    ],
  ];
}

/// ملاحظة سريعة من الأخصائي لولي الأمر (Therapist 13.1): بتظهر بصفحة ولي
/// الأمر الرئيسية. المفتاح اسم الطفل. على Firestore: bookings/{id}.therapistNote
typedef TherapistNote = ({String text, String therapist, DateTime at});

final therapistNotes = ValueNotifier<Map<String, TherapistNote>>(const {});

/// أقصى طول للملاحظة
const therapistNoteMax = 200;

void sendTherapistNote(String childName, String therapist, String text) {
  final note = (text: text.trim(), therapist: therapist, at: DateTime.now());
  therapistNotes.value = {...therapistNotes.value, childName: note};
  onTherapistNoteSent?.call(childName, note);
}

/// بيوصل الملاحظة لولي الأمر (Firestore + إشعار) — بيعيّنه firestore_sync
void Function(String childName, TherapistNote note)? onTherapistNoteSent;

/// ملاحظة جاية من Firestore (ما بترجع تنكتب)
void applyRemoteTherapistNote(String childName, TherapistNote note) {
  final old = therapistNotes.value[childName];
  if (old != null && old.text == note.text && !note.at.isAfter(old.at)) return;
  therapistNotes.value = {...therapistNotes.value, childName: note};
}

/// اسم الأخصائي لطفل (الأخصائي الداخل، أو التجريبي)
String therapistNameFor(String childName) =>
    linkRequests.value[childName]?.therapist.name ?? demoTherapists.first.name;

/// محادثة الطفل لكل الأعمار لحد 16 سنة (وولي الأمر بيقدر يشوفها).
/// تحت [chatTypingAge]: الطفل بيبعت ملصقات بس، والأخصائي بيرد بتشجيع جاهز.
bool childChatAllowed(int age) => age <= 16;

/// إجمالي الشهر (أرباح، جلسات مكتملة)
const therapistMonth = (earnings: 420, change: 12, completed: 28);

// ===================================================================
// الجدول (حسب اليوم)
// ===================================================================

/// جلسات يوم معيّن. الحساب الحقيقي ← الجلسات المحجوزة فعلًا (من Firestore، فيديو
/// أو حضوري). الديمو ← اليوم = جلسات اليوم، وباقي الأيام تجريبية حسب أيام الدوام.
List<TherapistSession> sessionsOn(DateTime day, Therapist t) {
  if (!demoMode) {
    final list = [
      for (final b in bookings.value)
        if (b.start.year == day.year && b.start.month == day.month && b.start.day == day.day) b,
    ]..sort((a, b) => a.start.compareTo(b.start));
    return [
      for (final b in list) (time: clockOnly(b.start), child: b.childName, kind: b.modeLabel, confirmed: true),
    ];
  }
  final today = DateTime.now();
  if (day.year == today.year && day.month == today.month && day.day == today.day) return todaySessions;
  // DateTime.weekday: الاثنين 1 … الأحد 7 ← 0 = الأحد
  if (!t.availableDays.contains(day.weekday % 7)) return const [];
  return switch (day.weekday % 3) {
    0 => const [
        (time: '4:00 م', child: 'لينا عودة', kind: 'جلسة فيديو', confirmed: true),
        (time: '5:30 م', child: 'عمر خليل', kind: 'متابعة مع ولي الأمر', confirmed: false),
      ],
    1 => const [(time: '4:30 م', child: 'يوسف صالح', kind: 'جلسة فيديو', confirmed: true)],
    _ => const [
        (time: '4:00 م', child: 'آدم حسن', kind: 'جلسة فيديو', confirmed: true),
        (time: '6:00 م', child: 'لينا عودة', kind: 'مراجعة التقدّم', confirmed: true),
      ],
  };
}

// ===================================================================
// تحضير الجلسة (أهداف وملاحظات لكل طفل)
// ===================================================================

/// أهداف الجلسة الجاية لكل طفل (النص، خلص؟)
final sessionGoals = ValueNotifier<Map<String, List<(String, bool)>>>(_demoGoals());

Map<String, List<(String, bool)>> _demoGoals() => {
      'آدم حسن': [
        ('الحديث عن القلق من المدرسة بإشارات المشاعر', false),
        ('التدرّب على «مساعدة» و«استراحة» و«صديق»', false),
        ('مراجعة الحروف ب ت ث', true),
      ],
    };

/// ملاحظات الأخصائي الخاصة (ما بيشوفها ولي الأمر)
final sessionNotes = <String, String>{};

void toggleGoal(String child, int i) {
  final list = [...?sessionGoals.value[child]];
  if (i >= list.length) return;
  list[i] = (list[i].$1, !list[i].$2);
  sessionGoals.value = {...sessionGoals.value, child: list};
  onWorkspaceChanged?.call();
}

void addGoal(String child, String text) {
  sessionGoals.value = {...sessionGoals.value, child: [...?sessionGoals.value[child], (text, false)]};
  onWorkspaceChanged?.call();
}

/// ملاحظة الأخصائي الخاصة لتحضير جلسة طفل
void saveSessionNote(String child, String text) {
  if ((sessionNotes[child] ?? '') == text) return;
  sessionNotes[child] = text;
  onWorkspaceChanged?.call();
}

// ===== مساحة عمل الأخصائي على Firestore: therapists/{uid}/private/workspace =====
// (أهداف الجلسات، ملاحظاته الخاصة، لوحة الإشارات) — للأخصائي بس، ما بتوصل لولي الأمر.

/// تغيّر إشي بمساحة العمل ← بيحفظها firestore_sync
void Function()? onWorkspaceChanged;

Map<String, dynamic> workspaceToMap() => {
      'goals': {
        for (final MapEntry(key: child, value: list) in sessionGoals.value.entries)
          child: [for (final (t, done) in list) {'t': t, 'done': done}],
      },
      'notes': {...sessionNotes},
      'aac': [
        for (final a in aacTiles.value)
          {'emoji': a.emoji, 'label': a.label, 'category': a.category, 'visible': a.visible},
      ],
    };

/// مساحة العمل من Firestore (null = أول مرة: بيبلّش بلا أهداف ولا ملاحظات، ولوحة الإشارات الأساسية)
void applyWorkspace(Map<String, dynamic>? d) {
  final goals = (d?['goals'] as Map?)?.cast<String, dynamic>() ?? const {};
  sessionGoals.value = {
    for (final MapEntry(key: child, value: list) in goals.entries)
      child: [
        for (final g in (list as List? ?? const []))
          if (g is Map) ('${g['t']}', g['done'] == true),
      ],
  };
  sessionNotes
    ..clear()
    ..addAll({
      for (final MapEntry(key: k, value: v) in ((d?['notes'] as Map?)?.cast<String, dynamic>() ?? const {}).entries)
        k: '$v',
    });
  final aac = d?['aac'] as List?;
  aacTiles.value = aac == null
      ? _demoAac()
      : [
          for (final a in aac)
            if (a is Map)
              (
                emoji: '${a['emoji']}',
                label: '${a['label']}',
                category: '${a['category']}',
                visible: a['visible'] != false,
              ),
        ];
}

// ===================================================================
// لوحة AAC (الرموز اللي بيشوفها الطفل بالمحادثة)
// ===================================================================

typedef AacTile = ({String emoji, String label, String category, bool visible});

const aacCategories = ['المشاعر', 'الاحتياجات', 'المدرسة', 'الأشخاص'];

final aacTiles = ValueNotifier<List<AacTile>>(_demoAac());

List<AacTile> _demoAac() => const [
      (emoji: '😊', label: 'سعيد', category: 'المشاعر', visible: true),
      (emoji: '😟', label: 'قلق', category: 'المشاعر', visible: true),
      (emoji: '😢', label: 'حزين', category: 'المشاعر', visible: true),
      (emoji: '😠', label: 'غاضب', category: 'المشاعر', visible: true),
      (emoji: '🥱', label: 'متعب', category: 'المشاعر', visible: false),
      (emoji: '💧', label: 'ماء', category: 'الاحتياجات', visible: true),
      (emoji: '🍎', label: 'طعام', category: 'الاحتياجات', visible: true),
      (emoji: '🚻', label: 'حمّام', category: 'الاحتياجات', visible: true),
      (emoji: '✋', label: 'مساعدة', category: 'الاحتياجات', visible: true),
      (emoji: '⏸️', label: 'استراحة', category: 'الاحتياجات', visible: true),
      (emoji: '🏫', label: 'المدرسة', category: 'المدرسة', visible: true),
      (emoji: '📚', label: 'واجب', category: 'المدرسة', visible: true),
      (emoji: '🧑‍🏫', label: 'المعلّم', category: 'المدرسة', visible: true),
      (emoji: '👩', label: 'ماما', category: 'الأشخاص', visible: true),
      (emoji: '👨', label: 'بابا', category: 'الأشخاص', visible: true),
      (emoji: '🧒', label: 'صديق', category: 'الأشخاص', visible: true),
    ];

void toggleAacTile(AacTile tile) {
  aacTiles.value = [
    for (final t in aacTiles.value)
      identical(t, tile) ? (emoji: t.emoji, label: t.label, category: t.category, visible: !t.visible) : t,
  ];
  onWorkspaceChanged?.call();
}

void addAacTile(String emoji, String label, String category) {
  aacTiles.value = [
    ...aacTiles.value,
    (emoji: emoji, label: label, category: category, visible: true),
  ];
  onWorkspaceChanged?.call();
}

/// إشعارات الأخصائي (طلبات جديدة، تنبيهات، رسائل)
final therapistNotificationsOn = ValueNotifier<bool>(true);

// ===================================================================
// طلبات الربط (حقيقية، من linkRequests)
// ===================================================================

/// طلبات هالأخصائي حسب الحالة
List<LinkRequest> requestsFor(Therapist t, LinkStatus status) => [
      for (final r in linkRequests.value.values)
        if (r.therapist.name == t.name && r.status == status) r,
    ];

/// الأخصائي التجريبي: إذا Maya (من حساب Sarah التجريبي) لسا ما إلها طلب، بنعمل طلب
/// عشان يبيّن شو بيصير لما ولي أمر يبعت طلب (والرد بيوصل لـ Sarah).
void seedDemoTherapistRequests(Therapist t) {
  final maya = _sample('مايا حسن');
  if (maya == null || linkRequests.value.containsKey(maya.name)) return;
  // أول جلسة مطلوبة: الخميس الجاي 12:30 م
  final now = DateTime.now();
  final thu = DateTime(now.year, now.month, now.day + ((DateTime.thursday - now.weekday + 7) % 7 == 0 ? 7 : (DateTime.thursday - now.weekday + 7) % 7), 12, 30);
  sendLinkRequest(maya, t, firstSession: thu);
}

/// إعادة البيانات (الاختبارات وتسجيل الخروج)
void resetTherapistWorkspace() {
  therapistChildren.value = _demoChildren();
  attentionFlags.value = _demoFlags();
  reviewedFlagKeys.clear();
  sessionGoals.value = _demoGoals();
  sessionNotes.clear();
  aacTiles.value = _demoAac();
  therapistNotificationsOn.value = true;
  therapistNotes.value = const {};
  resetProtectionRequests();
  resetTherapistReports();
  therapistNoticesRead.value = const {};
}

/// إشعارات الأخصائي اللي انفتحت (Therapist 23)
final therapistNoticesRead = ValueNotifier<Set<String>>(const {});

void markNoticeRead(String key) => therapistNoticesRead.value = {...therapistNoticesRead.value, key};

/// Webhook من مزوّد الدفع (جوال باي / البنك / المحفظة): "تم الدفع" ← بنسجّلها
/// "تم السداد" والحالة بتصير PAID: الخطة بتتفعّل (أو بتتجدّد) والربط بيصير دائم.
// TODO: Cloud Function بتستقبل الـ Webhook وبتتحقق من توقيعه، بدل هالدالة بالتطبيق
void onPaymentWebhook(String childName) {
  final link = linkRequests.value[childName];
  final now = childModeClock();
  late final DateTime ends;
  if (renewalPayments.value.containsKey(childName)) {
    // تجديد: دفعة الشهر الجاي
    confirmRenewalPayment(childName);
    ends = subscriptions.value[childName]?.ends ?? DateTime(now.year, now.month + 1, now.day);
  } else if (link?.status == LinkStatus.paymentReview) {
    // أول خطة: بتتفعّل وأول جلسة بتنحجز
    confirmPlanPayment(childName);
    ends = subscriptions.value[childName]?.ends ?? DateTime(now.year, now.month + 1, now.day);
  } else {
    // ما في دفعة بانتظار التأكيد (Webhook مكرّر أو قديم) ← ما بنغيّر إشي
    return;
  }
  therapistChildren.value = [
    for (final c in therapistChildren.value)
      c.name == childName ? c.withPlanUntil(ends) : c,
  ];
}

/// الأخصائي قبل الطلب ← الطفل بينضاف لقائمته (بانتظار استلام الدفعة)
void acceptRequest(LinkRequest r) {
  respondToLinkRequest(r.child.name, accept: true);
  if (therapistChildren.value.any((c) => c.name == r.child.name)) return;
  therapistChildren.value = [
    ...therapistChildren.value,
    TherapistChild(
      name: r.child.name,
      age: r.child.age,
      level: r.child.level ?? 'مبتدئ',
      guardian: 'سارة حسن (الأم)',
      photo: r.child.photo,
      lastActive: 'تم الربط للتو',
    ),
  ];
}

void declineRequest(LinkRequest r) => respondToLinkRequest(r.child.name, accept: false);

String feelingLabel(Feeling f) => switch (f) {
      Feeling.happy => 'سعيد',
      Feeling.calm => 'هادئ',
      Feeling.sad => 'حزين',
      Feeling.worried => 'قلق',
      Feeling.angry => 'غاضب',
      Feeling.tired => 'متعب',
    };

String feelingEmoji(Feeling f) => switch (f) {
      Feeling.happy => '😊',
      Feeling.calm => '😌',
      Feeling.sad => '😢',
      Feeling.worried => '😟',
      Feeling.angry => '😠',
      Feeling.tired => '🥱',
    };
