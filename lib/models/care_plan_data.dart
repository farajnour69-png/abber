import 'notifications.dart';
import 'package:flutter/foundation.dart';

import '../demo.dart';
import '../screens/child_switcher_sheet.dart';
import '../screens/link_therapist_screens.dart';
import 'child_progress.dart';
import 'helper_chat.dart';
import 'therapist.dart';
import 'therapist_subscription.dart';
import '../screens/therapist/therapist_earnings.dart' show resetTherapistLedger;
import 'payout_methods.dart' show resetPayouts;
import '../services/inbox.dart' show scheduleSessionReminder, cancelSessionReminder;
export 'therapist_subscription.dart' show platformCommission;

// ===== الاشتراك الشهري =====

class CareSubscription {
  const CareSubscription({
    required this.childName,
    required this.therapist,
    required this.start,
    required this.ends,
  });

  final String childName;
  final Therapist therapist;
  final DateTime start, ends;

  CarePlan get plan => therapist.carePlan;

  bool get isActive => childModeClock().isBefore(ends);
}

/// خطة كل طفل، حتى اللي انتهت (المفتاح اسم الطفل)
final subscriptions = ValueNotifier<Map<String, CareSubscription>>(_demoSubscriptions());

// DEMO: Adam مربوط مع Dr. Malak، فإله خطة فعّالة وجلسة محجوزة
Map<String, CareSubscription> _demoSubscriptions() {
  if (!demoMode) return const {};
  final now = childModeClock();
  final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 18));
  return {
    'آدم حسن': CareSubscription(
      childName: 'آدم حسن',
      therapist: demoTherapists.first,
      start: start,
      ends: DateTime(start.year, start.month + 1, start.day),
    ),
  };
}

List<SessionBooking> _demoBookings() {
  if (!demoMode) return const [];
  final now = childModeClock();
  // الثلاثاء الجاي الساعة 4
  final days = (DateTime.tuesday - now.weekday + 7) % 7;
  final d = DateTime(now.year, now.month, now.day + (days == 0 ? 7 : days), 16);
  return [
    SessionBooking(
        childName: 'آدم حسن',
        therapist: demoTherapists.first,
        start: d,
        minutes: demoTherapists.first.carePlan.sessionMinutes),
  ];
}

/// الخطة الفعّالة (اللي انتهت ما بتفتح الحجز لحد ما الأخصائي يفعّلها من جديد)
CareSubscription? subscriptionOf(ChildProfile child) {
  final s = subscriptions.value[child.name];
  return s != null && s.isActive ? s : null;
}

/// الدفعة وصلت (PAID عن طريق Webhook من مزوّد الدفع): بنفعّل الخطة شهر
/// والطفل بينربط بالأخصائي ربط دائم.
// TODO: Firestore
CareSubscription activatePlan(ChildProfile child, Therapist therapist) {
  final now = childModeClock();
  final start = DateTime(now.year, now.month, now.day);
  final ends = DateTime(start.year, start.month + 1, start.day);
  final sub = CareSubscription(
    childName: child.name,
    therapist: therapist,
    start: start,
    ends: ends,
  );
  subscriptions.value = {...subscriptions.value, child.name: sub};
  // الطفل صار مربوط بالأخصائي ("Therapist Linked" + الصديق المساعد بـ Child Mode)
  updateChild(child.copyWith(therapist: therapist.name));
  markLinked(child);
  notify(NoticeKind.plan, 'تم تفعيل خطة الرعاية',
      'وصلت دفعتك، وأصبح ${child.firstName} مرتبطاً بـ ${therapist.name}. الخطة فعّالة حتى ${longDate(ends)}.',
      childName: child.name);
  return sub;
}

/// تجديد الخطة بعد ما توصل دفعة الشهر الجديد: بتكمّل من آخر يوم بالفترة
/// الحالية (أو من اليوم إذا كانت خلصت)
CareSubscription renewPlan(ChildProfile child) {
  final old = subscriptions.value[child.name]!;
  final now = childModeClock();
  final today = DateTime(now.year, now.month, now.day);
  final start = old.ends.isAfter(today) ? old.ends : today;
  final ends = DateTime(start.year, start.month + 1, start.day);
  final sub = CareSubscription(childName: child.name, therapist: old.therapist, start: start, ends: ends);
  subscriptions.value = {...subscriptions.value, child.name: sub};
  notify(NoticeKind.plan, 'تم تجديد خطة الرعاية',
      'وصلت دفعتك، وخطة ${child.firstName} مع ${old.therapist.name} فعّالة حتى ${longDate(ends)}.',
      childName: child.name);
  return sub;
}

// ===== حجز الجلسات =====

class SessionBooking {
  const SessionBooking({
    required this.childName,
    required this.therapist,
    required this.start,
    required this.minutes,
    this.note = '',
    this.remind = true,
    this.completedAt,
    this.singlePaidUsd,
    this.inPerson = false,
  });

  final String childName;
  final Therapist therapist;
  final DateTime start;
  final int minutes;
  final String note;
  final bool remind;

  /// جلسة حضورية (بعيادة الأخصائي، [Therapist.inPersonAddress]) بدل مكالمة فيديو
  final bool inPerson;

  /// نوع الجلسة للعرض
  String get modeLabel => inPerson ? 'جلسة حضورية' : 'جلسة فيديو';

  /// جلسة مدفوعة لحالها (بدون خطة شهرية): سعرها. null = ضمن الخطة
  final int? singlePaidUsd;

  /// ولي الأمر كبس "تمت الجلسة" (COMPLETED) ← بتتحوّل حصة الأخصائي
  final DateTime? completedAt;

  DateTime get end => start.add(Duration(minutes: minutes));
  bool get completed => completedAt != null;

  SessionBooking markCompleted(DateTime at) => SessionBooking(
        childName: childName,
        therapist: therapist,
        start: start,
        minutes: minutes,
        note: note,
        remind: remind,
        completedAt: at,
        singlePaidUsd: singlePaidUsd,
        inPerson: inPerson,
      );
}

// ===== ملخّص الجلسة (بيكتبه الأخصائي بعد الجلسة) =====

class SessionSummary {
  const SessionSummary({
    required this.moods,
    required this.summary,
    required this.goals,
    required this.homework,
  });

  /// مزاج الطفل خلال الجلسة ("مرتاح"، "خجول بالبداية"...)
  final List<String> moods;
  final String summary;

  /// التقدّم في أهداف الجلسة (الهدف، 0..1)
  final List<(String, double)> goals;

  /// تمارين للبيت
  final List<String> homework;
}

/// ملخّصات الجلسات (المفتاح من الطفل وموعد الجلسة). TODO: Firestore (appointments.report)
final sessionSummaries = ValueNotifier<Map<String, SessionSummary>>(const {});

String _summaryKey(SessionBooking b) => '${b.childName}|${b.start.toIso8601String()}';

void saveSessionSummary(SessionBooking b, SessionSummary s) {
  sessionSummaries.value = {...sessionSummaries.value, _summaryKey(b): s};
  onSummarySaved?.call(b, s);
}

/// ملخّص جاي من Firestore (ما بيرجع ينكتب)
void applyRemoteSummary(String childName, DateTime start, SessionSummary s) =>
    sessionSummaries.value = {...sessionSummaries.value, '$childName|${start.toIso8601String()}': s};

/// بيوصل ملخّص الجلسة لـ Firestore (bookings/{id}/sessions) — بيعيّنه care_sync
void Function(SessionBooking b, SessionSummary s)? onSummarySaved;

/// تغيّر حجز جلسة: before=null حجز جديد، after=null إلغاء — بيعيّنه care_sync
void Function(SessionBooking? before, SessionBooking? after)? onSessionChanged;

/// جلسات طفل جاية من Firestore (بتحل محل جلساته بالذاكرة)
void applyRemoteSessions(String childName, List<SessionBooking> list) {
  bookings.value = [
    for (final b in bookings.value)
      if (b.childName != childName) b,
    ...list,
  ];
}

/// خطة جاية من Firestore (بداية الخطة = تأكيد الأخصائي للدفعة)
void applyRemotePlan(String childName, Therapist t, DateTime start) {
  final s = DateTime(start.year, start.month, start.day);
  subscriptions.value = {
    ...subscriptions.value,
    childName: CareSubscription(
        childName: childName, therapist: t, start: s, ends: DateTime(s.year, s.month + 1, s.day)),
  };
}

/// نهاية الخطة جاية من Firestore (بعد ما الأخصائي أكّد دفعة تجديد)
void setPlanEnds(String childName, DateTime ends) {
  final s = subscriptions.value[childName];
  if (s == null || s.ends == ends) return;
  final start = DateTime(ends.year, ends.month - 1, ends.day);
  subscriptions.value = {
    ...subscriptions.value,
    childName: CareSubscription(childName: childName, therapist: s.therapist, start: start, ends: ends),
  };
}

/// ملخّص الجلسة (null = الأخصائي لسا ما كتبه). بالـ Demo كل جلسة خلصت إلها ملخّص.
SessionSummary? summaryOf(SessionBooking b) {
  final saved = sessionSummaries.value[_summaryKey(b)];
  if (saved != null || !demoMode || b.end.isAfter(childModeClock())) return saved;
  final name = b.childName.split(' ').first;
  return SessionSummary(
    moods: const ['مرتاح', 'خجول بالبداية', 'مركّز'],
    summary:
        'تفاعل $name بشكل أفضل في النصف الثاني من الجلسة، واستخدم إشارتي «مبسوط» و«تعبان» دون مساعدة. ما زال يحتاج إلى تشجيع لطلب المساعدة بالإشارة.',
    goals: const [('إشارات المشاعر الأساسية', 0.70), ('طلب المساعدة بالإشارة', 0.45)],
    homework: ['اسألي $name «كيفك؟» بالإشارة كل صباح.', 'تدرّبا على إشارة «ساعدني» أثناء اللعب.'],
  );
}

// ===== الدفعات والعمولة =====

// عمولة عبّر: platformCommission بـ therapist_subscription.dart (0 = بلا عمولة،
// ودخل عبّر من اشتراك الأخصائي الشهري)

/// دفعة وصلت من مزوّد الدفع (Webhook) ← "تم السداد"
class PaymentRecord {
  const PaymentRecord({
    required this.invoice,
    required this.childName,
    required this.therapist,
    required this.amountUsd,
    required this.method,
    required this.paidAt,
    this.renewal = false,
  });

  final String invoice;
  final String childName;
  final Therapist therapist;
  final int amountUsd;
  final String method;
  final DateTime paidAt;
  final bool renewal;

  String get status => 'تم السداد';
}

/// تحويل للأخصائي بعد جلسة مكتملة (سعر الجلسة ناقص عمولة باقته وقتها)
class Payout {
  const Payout({
    required this.therapist,
    required this.childName,
    required this.session,
    required this.gross,
    required this.commissionRate,
  });

  final Therapist therapist;
  final String childName;
  final DateTime session;

  /// سعر الجلسة الوحدة من الخطة الشهرية
  final double gross;

  /// 20% (مجاني/أساسي) أو 10% (احترافي)، بتنحسب وقت ما الجلسة تكتمل
  final double commissionRate;

  double get toTherapist => gross * (1 - commissionRate);
  double get commission => gross * commissionRate;
}

/// سجل الدفعات اللي وصلت. TODO: Firestore (payments)
final payments = ValueNotifier<List<PaymentRecord>>(const []);

/// التحويلات للأخصائيين. TODO: Firestore (payouts) + تحويل فعلي من حساب عبّر
final payouts = ValueNotifier<List<Payout>>(const []);

void recordPayment(PaymentRecord p) => payments.value = [...payments.value, p];

/// دفعات طفل جاية من Firestore (bookings/{id}/payments) ← بتحل محل دفعاته بالذاكرة
void applyRemotePayments(String childName, List<PaymentRecord> list) {
  payments.value = [
    for (final p in payments.value)
      if (p.childName != childName) p,
    ...list,
  ]..sort((a, b) => a.paidAt.compareTo(b.paidAt));
}

/// أرباح الأخصائي من الجلسات المكتملة (بعد العمولة)
double therapistPayoutTotal(Therapist t) =>
    payouts.value.where((p) => p.therapist.name == t.name).fold(0.0, (a, p) => a + p.toTherapist);

/// ولي الأمر أكّد إن الجلسة صارت (COMPLETED): بنحوّل للأخصائي سعر الجلسة
/// (سعر الخطة ÷ عدد جلساتها) ناقص عمولة عبّر حسب باقته (20% أو 10%).
bool canMarkCompleted(SessionBooking b) => !b.completed && !b.end.isAfter(childModeClock());

void markSessionCompleted(SessionBooking b) {
  if (!canMarkCompleted(b)) return;
  final i = bookings.value.indexOf(b);
  if (i < 0) return;
  bookings.value = [...bookings.value]..[i] = b.markCompleted(DateTime.now());
  onSessionChanged?.call(b, bookings.value[i]);
  final plan = b.therapist.carePlan;
  payouts.value = [
    ...payouts.value,
    Payout(
      therapist: b.therapist,
      childName: b.childName,
      session: b.start,
      // جلسة مدفوعة لحالها ← سعرها؛ ضمن الخطة ← سعر الخطة ÷ جلساتها
      gross: b.singlePaidUsd?.toDouble() ?? plan.priceUsd / plan.sessionsPerMonth,
      commissionRate: commissionFor(b.therapist),
    ),
  ];
  // TODO: Cloud Function بتحوّل حصة الأخصائي لحسابه
}

final bookings = ValueNotifier<List<SessionBooking>>(_demoBookings());

List<SessionBooking> bookingsOf(ChildProfile child) =>
    [for (final b in bookings.value) if (b.childName == child.name) b];

/// الجلسات المحجوزة بفترة الاشتراك الحالية
int sessionsBooked(ChildProfile child) {
  final sub = subscriptionOf(child);
  if (sub == null) return 0;
  return bookingsOf(child)
      .where((b) => !b.start.isBefore(sub.start) && b.start.isBefore(sub.ends))
      .length;
}

int sessionsLeft(ChildProfile child) {
  final sub = subscriptionOf(child);
  if (sub == null) return 0;
  return (sub.plan.sessionsPerMonth - sessionsBooked(child)).clamp(0, 99);
}

/// أقرب جلسة جاية
SessionBooking? nextBookingOf(ChildProfile child) {
  final now = childModeClock();
  final next = bookingsOf(child).where((b) => b.end.isAfter(now)).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  return next.isEmpty ? null : next.first;
}

/// بيحجز الجلسة. ولي الأمر هو اللي حجز جلسة الفيديو = موافقته على الكاميرا
/// عند الطفل بهالوقت.
// TODO: Firestore + تقويم الأخصائي
SessionBooking bookSession(
  ChildProfile child,
  Therapist therapist,
  DateTime start, {
  String note = '',
  bool remind = true,
  int? singlePaidUsd,
  bool inPerson = false,
}) {
  final b = SessionBooking(
    childName: child.name,
    therapist: therapist,
    start: start,
    minutes: therapist.carePlan.sessionMinutes,
    note: note,
    remind: remind,
    singlePaidUsd: singlePaidUsd,
    inPerson: inPerson,
  );
  bookings.value = [...bookings.value, b];
  onSessionChanged?.call(null, b);
  // الكاميرا بوضع الطفل بس لجلسة الفيديو
  if (!inPerson) scheduleApprovedCameraSession(child, therapist.name, start, minutes: b.minutes);
  notify(NoticeKind.session, 'تم حجز الجلسة',
      '${b.modeLabel} لـ ${child.firstName} مع ${therapist.name} يوم ${fullDate(start)} الساعة ${clockOnly(start)}.',
      childName: child.name);
  // تذكير محلي قبل الجلسة بنص ساعة (لو ولي الأمر طلبه)
  if (remind) scheduleSessionReminder(start: start, child: child.name, therapist: therapist.name).ignore();
  return b;
}

/// تغيير موعد جلسة (نفس الرصيد، بدون رسوم). TODO: Firestore + إشعار للأخصائي
SessionBooking rescheduleSession(ChildProfile child, SessionBooking old, DateTime start,
    {String note = '', bool remind = true, bool? inPerson}) {
  final cam = cameraSessionOf(child);
  if (cam != null && cam.time == old.start) clearCameraSession(child);
  final b = SessionBooking(
    childName: child.name,
    therapist: old.therapist,
    start: start,
    minutes: old.minutes,
    note: note,
    remind: remind,
    singlePaidUsd: old.singlePaidUsd,
    inPerson: inPerson ?? old.inPerson,
  );
  bookings.value = [...bookings.value]..remove(old)..add(b);
  onSessionChanged?.call(old, null);
  onSessionChanged?.call(null, b);
  cancelSessionReminder(start: old.start, child: child.name).ignore();
  if (remind) scheduleSessionReminder(start: start, child: child.name, therapist: old.therapist.name).ignore();
  if (!b.inPerson) scheduleApprovedCameraSession(child, old.therapist.name, start, minutes: b.minutes);
  notify(NoticeKind.session, 'تم تغيير موعد الجلسة',
      'نُقلت جلسة ${child.firstName} إلى ${fullDate(start)} الساعة ${clockOnly(start)}.',
      childName: child.name);
  return b;
}

/// إلغاء جلسة (مسموح لحد 12 ساعة قبلها). بترجع للرصيد الشهري.
// TODO: Firestore + إشعار للأخصائي
bool canCancelBooking(SessionBooking b) =>
    b.start.difference(childModeClock()).inHours >= 12;

void cancelBooking(ChildProfile child, SessionBooking b) {
  bookings.value = [...bookings.value]..remove(b);
  onSessionChanged?.call(b, null);
  cancelSessionReminder(start: b.start, child: child.name).ignore();
  final cam = cameraSessionOf(child);
  if (cam != null && cam.time == b.start) clearCameraSession(child);
  notify(NoticeKind.session, 'تم إلغاء الجلسة',
      'أُعيدت جلسة ${fullDate(b.start)} إلى رصيد خطتك الشهرية.',
      childName: child.name);
}

/// تغيير اسم الطفل: الخطة والحجوزات بتنتقل للاسم الجديد
void moveChildPlans(String from, String to) {
  final s = subscriptions.value[from];
  if (s != null) {
    final m = {...subscriptions.value}..remove(from);
    m[to] = CareSubscription(
      childName: to,
      therapist: s.therapist,
      start: s.start,
      ends: s.ends,
    );
    subscriptions.value = m;
  }
  bookings.value = [
    for (final b in bookings.value)
      b.childName != from
          ? b
          : SessionBooking(
              childName: to,
              therapist: b.therapist,
              start: b.start,
              minutes: b.minutes,
              note: b.note,
              remind: b.remind),
  ];
}

/// حذف الطفل: الخطة بتنلغى والحجوزات بتنمسح
void forgetChildPlans(String name) {
  subscriptions.value = {...subscriptions.value}..remove(name);
  bookings.value = [for (final b in bookings.value) if (b.childName != name) b];
}

/// للاختبارات ولما يطلع ولي الأمر
void resetCarePlanData() {
  subscriptions.value = _demoSubscriptions();
  bookings.value = _demoBookings();
  payments.value = const [];
  payouts.value = const [];
  sessionSummaries.value = const {};
  resetTherapistSubscriptions();
  resetTherapistLedger();
  resetPayouts();
}

// ===== تنسيق التواريخ =====

// أسماء الأشهر الشامية (المستعملة بالأردن)
const arabicMonths = [
  'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران', 'تموز',
  'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول',
];
// بنفس ترتيب DateTime.weekday (الإثنين = 1)
const arabicWeekdays = [
  'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
];

/// أسماء الأيام مختصرة، من الأحد (0) للسبت (6)
const arabicDaysFromSunday = ['أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'];

String monthName(int m) => arabicMonths[m - 1];

/// "6 تشرين الأول 2026"
String longDate(DateTime d) => '${d.day} ${arabicMonths[d.month - 1]} ${d.year}';

/// "الثلاثاء، 6 تشرين الأول 2026"
String fullDate(DateTime d) => '${arabicWeekdays[d.weekday - 1]}، ${longDate(d)}';

/// "27 أيلول – 27 تشرين الأول 2026"
String shortRange(DateTime a, DateTime b) => longRange(a, b);

/// "27 أيلول – 27 تشرين الأول 2026"
String longRange(DateTime a, DateTime b) =>
    '${a.day} ${arabicMonths[a.month - 1]} – ${b.day} ${arabicMonths[b.month - 1]} ${b.year}';

/// "4:00 م – 4:45 م"
String timeRange(DateTime a, DateTime b) => '${clockOnly(a)} – ${clockOnly(b)}';
