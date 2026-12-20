import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'admin_data.dart';

// ===================================================================
// بيانات شاشات الأدمن بالتطبيق: كل الحسابات والأطفال والحجوزات والدفعات
// والجلسات والتقارير، مرة وحدة (مع «اسحب للتحديث»). قراءة بس — القواعد بتسمح
// للأدمن يقرأ الكل (users، bookings، وcollectionGroup للأطفال والدفعات والجلسات
// والتقارير).
// ===================================================================

FirebaseFirestore get _db => FirebaseFirestore.instance;
DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;

class AdminChild {
  const AdminChild({
    required this.id,
    required this.guardianUid,
    required this.name,
    required this.age,
    required this.gender,
    required this.program,
    required this.level,
  });

  final String id, guardianUid, name, gender, program, level;
  final int age;

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  /// "7 سنوات · ولد"
  String get ageLabel {
    final a = switch (age) {
      1 => 'سنة',
      2 => 'سنتين',
      < 11 => '$age سنوات',
      _ => '$age سنة',
    };
    final g = gender == 'girl' || gender == 'أنثى' || gender == 'بنت' ? 'بنت' : (gender.isEmpty ? '' : 'ولد');
    return g.isEmpty ? a : '$a · $g';
  }

  static AdminChild fromDoc(DocumentSnapshot<Map<String, dynamic>> s) {
    final d = s.data() ?? const {};
    return AdminChild(
      id: s.id,
      guardianUid: s.reference.parent.parent?.id ?? '',
      name: d['name'] as String? ?? '',
      age: (d['age'] as num?)?.toInt() ?? 0,
      gender: d['gender'] as String? ?? '',
      program: d['program'] as String? ?? '',
      level: d['level'] as String? ?? '',
    );
  }
}

/// حالة الحجز (bookings/{id}.status)
enum BookingState { pending, approved, declined, waitingConfirm, paid, cancelled }

BookingState _bookingState(Object? s) => switch (s) {
      'APPROVED' => BookingState.approved,
      'DECLINED' => BookingState.declined,
      'WAITING_CONFIRM' => BookingState.waitingConfirm,
      'PAID' => BookingState.paid,
      'CANCELLED' => BookingState.cancelled,
      _ => BookingState.pending,
    };

class AdminBooking {
  const AdminBooking({
    required this.id,
    required this.guardianUid,
    required this.guardianName,
    required this.therapistUid,
    required this.therapistName,
    required this.childId,
    required this.childName,
    required this.state,
    required this.singleSession,
    required this.amountUsd,
    required this.planPriceUsd,
    required this.planSessions,
    this.sentAt,
    this.paidAt,
    this.planEnds,
    this.missingAt,
  });

  final String id, guardianUid, guardianName, therapistUid, therapistName, childId, childName;
  final BookingState state;
  final bool singleSession;
  final int amountUsd, planPriceUsd, planSessions;
  final DateTime? sentAt, paidAt, planEnds, missingAt;

  /// الطفل عنده أخصائي (الحجز ماشي: مدفوع أو بانتظار تأكيد الدفعة)
  bool get active => state == BookingState.paid || state == BookingState.waitingConfirm;

  static AdminBooking fromDoc(DocumentSnapshot<Map<String, dynamic>> s) {
    final d = s.data() ?? const {};
    final t = (d['therapist'] as Map?) ?? const {};
    final plan = (t['plan'] as Map?) ?? const {};
    final c = (d['child'] as Map?) ?? const {};
    return AdminBooking(
      id: s.id,
      guardianUid: d['guardianUid'] as String? ?? '',
      guardianName: d['guardianName'] as String? ?? '',
      therapistUid: d['therapistUid'] as String? ?? '',
      therapistName: t['name'] as String? ?? '',
      childId: c['id'] as String? ?? '',
      childName: c['name'] as String? ?? '',
      state: _bookingState(d['status']),
      singleSession: d['singleSession'] == true,
      amountUsd: (d['amountUsd'] as num?)?.toInt() ?? 0,
      planPriceUsd: (plan['price'] as num?)?.toInt() ?? 0,
      planSessions: (plan['sessions'] as num?)?.toInt() ?? 0,
      sentAt: _date(d['sentAt']),
      paidAt: _date(d['paidAt']),
      planEnds: _date(d['planEnds']),
      missingAt: _date(d['missingAt']),
    );
  }
}

class AdminSession {
  const AdminSession({required this.bookingId, required this.start, required this.minutes, this.completedAt, this.inPerson = false});
  final String bookingId;
  final DateTime start;
  final int minutes;
  final DateTime? completedAt;
  final bool inPerson;

  bool get upcoming => start.isAfter(DateTime.now());

  /// فاتت: موعدها مرق بأكتر من ساعتين وما انعلّمت مكتملة
  bool get missed => completedAt == null && DateTime.now().difference(start) > const Duration(hours: 2);
}

class AdminWeeklyReport {
  const AdminWeeklyReport({required this.bookingId, required this.child, required this.therapist, required this.period, this.progress, this.sentAt});
  final String bookingId, child, therapist, period;
  final int? progress;
  final DateTime? sentAt;
}

/// ملف الأخصائي العام (therapists/{uid})
class AdminTherapistInfo {
  const AdminTherapistInfo({required this.specialty, required this.ratingSum, required this.ratingCount, required this.published});
  final String specialty;
  final int ratingSum, ratingCount;
  final bool published;
  double? get rating => ratingCount == 0 ? null : ratingSum / ratingCount;
}

/// اشتراك الأخصائي بالمنصة (للفلاتر وشاشة المدفوعات)
enum TherapistSub { trial, endingSoon, paid, expired, none }

class AdminDirectory {
  AdminDirectory({
    required this.users,
    required this.children,
    required this.bookings,
    required this.payments,
    required this.sessions,
    required this.reports,
    required this.therapistInfo,
    required this.billing,
    required this.invoices,
    required this.config,
    required this.sessionsLoaded,
    required this.reportsLoaded,
  });

  final List<AdminUserRow> users;
  final List<AdminChild> children;
  final List<AdminBooking> bookings;
  final List<BookingPayment> payments;
  final List<AdminSession> sessions;
  final List<AdminWeeklyReport> reports;
  final Map<String, AdminTherapistInfo> therapistInfo;
  final Map<String, TherapistBilling> billing;
  final List<TherapistInvoice> invoices;
  final AppConfig config;

  /// false = القواعد لسا ما بتسمح (firestore.rules مش منشورة) ← الشاشة بتوضّح
  final bool sessionsLoaded, reportsLoaded;

  List<AdminUserRow> get guardians => users.where((u) => u.role == 'guardian').toList();
  List<AdminUserRow> get therapists => users.where((u) => u.role == 'therapist').toList();
  List<AdminUserRow> get admins => users.where((u) => u.role == 'admin' && !u.disabled).toList();

  AdminUserRow? user(String uid) => users.where((u) => u.uid == uid).firstOrNull;

  List<AdminChild> childrenOf(String guardianUid) => children.where((c) => c.guardianUid == guardianUid).toList();
  List<AdminBooking> bookingsOf(String guardianUid) => bookings.where((b) => b.guardianUid == guardianUid).toList();
  List<AdminBooking> bookingsOfTherapist(String uid) => bookings.where((b) => b.therapistUid == uid).toList();

  /// الحجز الماشي لهالطفل (null = بدون أخصائي)
  AdminBooking? activeBookingOf(AdminChild c) => bookings
      .where((b) => b.active && b.guardianUid == c.guardianUid && (b.childId == c.id || (b.childId.isEmpty && b.childName == c.name)))
      .firstOrNull;

  bool guardianHasTherapist(String uid) => bookings.any((b) => b.active && b.guardianUid == uid);

  AdminBooking? booking(String id) => bookings.where((b) => b.id == id).firstOrNull;

  List<BookingPayment> paymentsOf(String guardianUid) =>
      payments.where((p) => p.bookingId.startsWith('${guardianUid}_')).toList()
        ..sort((a, b) => _at(b).compareTo(_at(a)));

  List<AdminSession> sessionsOf(String guardianUid) =>
      sessions.where((s) => s.bookingId.startsWith('${guardianUid}_')).toList();

  List<AdminSession> sessionsOfTherapist(String uid) {
    final ids = {for (final b in bookingsOfTherapist(uid)) b.id};
    return sessions.where((s) => ids.contains(s.bookingId)).toList();
  }

  /// آخر جلسة صارت لهالحجز
  DateTime? lastSessionOf(String bookingId) {
    final past = sessions.where((s) => s.bookingId == bookingId && !s.upcoming).map((s) => s.start).toList()..sort();
    return past.isEmpty ? null : past.last;
  }

  static DateTime _at(BookingPayment p) => p.confirmedAt ?? p.paidAt ?? DateTime(0);

  TherapistSub subOf(String therapistUid) {
    final b = billing[therapistUid];
    if (b == null) return TherapistSub.none;
    final now = DateTime.now();
    final trialEnds = DateTime(b.joinedAt.year, b.joinedAt.month + config.freeTrialMonths, b.joinedAt.day);
    if (now.isBefore(trialEnds)) {
      return trialEnds.difference(now).inDays <= 7 ? TherapistSub.endingSoon : TherapistSub.trial;
    }
    if (b.paidUntil != null && now.isBefore(b.paidUntil!)) return TherapistSub.paid;
    return TherapistSub.expired;
  }

  /// كم يوم باقي من الفترة المجانية (null = خلصت / ما في اشتراك)
  int? trialDaysLeft(String therapistUid) {
    final b = billing[therapistUid];
    if (b == null) return null;
    final trialEnds = DateTime(b.joinedAt.year, b.joinedAt.month + config.freeTrialMonths, b.joinedAt.day);
    final left = trialEnds.difference(DateTime.now()).inDays;
    return left < 0 ? null : left;
  }
}

/// للاختبارات: بيانات جاهزة بدل Firestore
@visibleForTesting
Future<AdminDirectory> Function()? adminDirectoryOverride;

Future<AdminDirectory> loadAdminDirectory() async {
  final override = adminDirectoryOverride;
  if (override != null) return override();

  Future<List<T>?> optional<T>(Future<List<T>> f) async {
    try {
      return await f;
    } on FirebaseException catch (e) {
      debugPrint('[admin] optional read failed: ${e.code}');
      return null;
    }
  }

  final results = await Future.wait<Object?>([
    _db.collection('users').get(), // 0
    _db.collectionGroup('children').get(), // 1
    _db.collection('bookings').get(), // 2
    _db.collectionGroup('payments').get(), // 3
    _db.collection('therapists').get(), // 4
    _db.collection('therapist_billing').get(), // 5
    BillingData.invoices.get(), // 6
    ConfigData.load(), // 7
    // الجلسات والتقارير: بدها القواعد الجديدة (collectionGroup للأدمن)
    optional(_db.collectionGroup('sessions').get().then((q) => [
          for (final d in q.docs)
            if (_date(d.data()['start']) case final start?)
              AdminSession(
                bookingId: d.reference.parent.parent?.id ?? '',
                start: start,
                minutes: (d.data()['minutes'] as num?)?.toInt() ?? 45,
                completedAt: _date(d.data()['completedAt']),
                inPerson: d.data()['mode'] == 'inPerson',
              ),
        ])), // 8
    optional(_db.collectionGroup('reports').get().then((q) => [
          for (final d in q.docs)
            AdminWeeklyReport(
              bookingId: d.reference.parent.parent?.id ?? '',
              child: d.data()['child'] as String? ?? '',
              therapist: d.data()['therapist'] as String? ?? '',
              period: d.data()['period'] as String? ?? '',
              progress: _progressOf(d.data()),
              sentAt: _date(d.data()['sentAt']),
            ),
        ])), // 9
  ]);
  QuerySnapshot<Map<String, dynamic>> q(int i) => results[i] as QuerySnapshot<Map<String, dynamic>>;

  final sessions = results[8] as List<AdminSession>?;
  final reports = results[9] as List<AdminWeeklyReport>?;
  return AdminDirectory(
    users: [for (final d in q(0).docs) AdminUserRow.fromDoc(d)]..sort(compareUsersNewestFirst),
    children: [for (final d in q(1).docs) AdminChild.fromDoc(d)],
    bookings: [for (final d in q(2).docs) AdminBooking.fromDoc(d)],
    payments: [for (final d in q(3).docs) BookingPayment.fromDoc(d)],
    therapistInfo: {
      for (final d in q(4).docs)
        d.id: AdminTherapistInfo(
          specialty: d.data()['specialty'] as String? ?? '',
          ratingSum: (d.data()['ratingSum'] as num?)?.toInt() ?? 0,
          ratingCount: (d.data()['ratingCount'] as num?)?.toInt() ?? 0,
          published: d.data()['published'] == true,
        ),
    },
    billing: {
      for (final d in q(5).docs) d.id: ?TherapistBilling.fromDoc(d),
    },
    invoices: [for (final d in q(6).docs) TherapistInvoice.fromDoc(d)]
      ..sort((a, b) => (b.sentAt ?? DateTime(0)).compareTo(a.sentAt ?? DateTime(0))),
    config: results[7] as AppConfig,
    sessions: sessions ?? const [],
    reports: (reports ?? const <AdminWeeklyReport>[]).toList()
      ..sort((a, b) => (b.sentAt ?? DateTime(0)).compareTo(a.sentAt ?? DateTime(0))),
    sessionsLoaded: sessions != null,
    reportsLoaded: reports != null,
  );
}

/// نسبة التقدّم من مقاييس التقرير (أول قيمة رقمية بين 0 و100)
int? _progressOf(Map<String, dynamic> d) {
  for (final m in (d['metrics'] as List? ?? const [])) {
    if (m is Map && m['v'] is num) {
      final v = (m['v'] as num).toDouble();
      return (v <= 1 ? v * 100 : v).round().clamp(0, 100);
    }
  }
  return null;
}
