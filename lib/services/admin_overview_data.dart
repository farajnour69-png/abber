import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_data.dart';

// ===================================================================
// بيانات «نظرة عامة» (Admin 01): أعداد، تسجيلات آخر الأيام، اللي بيستنى قرار،
// اشتراكات الأخصائيين، وآخر النشاطات. كلها قراءة بس (الأدمن).
// ===================================================================

FirebaseFirestore get _db => FirebaseFirestore.instance;
DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;

/// حالة اشتراك الأخصائي (للشارة)
enum SubState { trial, endingSoon, paid, expired }

typedef SubRow = ({String name, SubState state, String detail});
typedef ActivityItem = ({String title, String subtitle, DateTime? at});
typedef DaySignups = ({DateTime day, int guardians, int therapists});

class OverviewStats {
  const OverviewStats({
    required this.guardians,
    required this.therapists,
    required this.children,
    required this.activeSubs,
    required this.newGuardians,
    required this.newTherapists,
    required this.signups,
    required this.pendingApplications,
    required this.protectionOpen,
    required this.protectionUrgent,
    required this.staleReceipts,
    required this.trialsEndingWeek,
    required this.subs,
    required this.activity,
  });

  final int guardians, therapists, children, activeSubs;

  /// جداد آخر 7 أيام (للشارة فوق الرقم)
  final int newGuardians, newTherapists;
  final List<DaySignups> signups;
  final int pendingApplications, protectionOpen, protectionUrgent, staleReceipts, trialsEndingWeek;
  final List<SubRow> subs;
  final List<ActivityItem> activity;
}

Future<int> _count(Query<Map<String, dynamic>> q) async => (await q.count().get()).count ?? 0;

DateTime _addMonths(DateTime d, int m) => DateTime(d.year, d.month + m, d.day);

const _months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

/// [days] = 7 أو 30 (مدى رسم التسجيلات)
Future<OverviewStats> loadOverview({int days = 7}) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final from = today.subtract(Duration(days: days - 1));
  final users = _db.collection('users');

  final config = await ConfigData.load();
  final results = await Future.wait<Object>([
    _count(users.where('role', isEqualTo: 'guardian')), // 0
    _count(users.where('role', isEqualTo: 'therapist')), // 1
    _count(_db.collectionGroup('children')), // 2
    users.where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from)).get(), // 3
    _count(ApplicationsData.applications.where('status', isEqualTo: 'RECEIVED')), // 4
    ProtectionData.requests.where('status', isEqualTo: 'REVIEW').get(), // 5
    _db.collection('bookings').where('status', isEqualTo: 'WAITING_CONFIRM').get(), // 6
    _db.collection('therapist_billing').get(), // 7
    _db.collection('therapists').get(), // 8
    users.orderBy('createdAt', descending: true).limit(5).get(), // 9
    ApplicationsData.applications.orderBy('sentAt', descending: true).limit(5).get(), // 10
    ProtectionData.requests.orderBy('sentAt', descending: true).limit(5).get(), // 11
    BillingData.invoices.orderBy('sentAt', descending: true).limit(5).get(), // 12
  ]);
  QuerySnapshot<Map<String, dynamic>> q(int i) => results[i] as QuerySnapshot<Map<String, dynamic>>;

  // ----- التسجيلات بالأيام -----
  final recent = q(3).docs;
  final signups = [
    for (var i = 0; i < days; i++)
      () {
        final day = from.add(Duration(days: i));
        int n(String role) => recent.where((d) {
              final c = _date(d.data()['createdAt']);
              return d.data()['role'] == role && c != null && DateTime(c.year, c.month, c.day) == day;
            }).length;
        return (day: day, guardians: n('guardian'), therapists: n('therapist'));
      }(),
  ];
  final weekAgo = today.subtract(const Duration(days: 6));
  int newSince(String role) => recent.where((d) {
        final c = _date(d.data()['createdAt']);
        return d.data()['role'] == role && c != null && !c.isBefore(weekAgo);
      }).length;

  // ----- طلبات الحماية المفتوحة -----
  final protection = [for (final d in q(5).docs) ProtectionRequestData.fromDoc(d)];

  // ----- دفعات بانتظار تأكيد الأخصائي أكتر من 48 ساعة -----
  final stale = q(6).docs.where((d) {
    final paid = _date(d.data()['paidAt']);
    return paid != null && now.difference(paid) > const Duration(hours: 48);
  }).length;

  // ----- اشتراكات الأخصائيين -----
  final names = {for (final d in q(8).docs) d.id: d.data()['name'] as String? ?? ''};
  final subs = <SubRow>[];
  var active = 0, ending = 0;
  for (final d in q(7).docs) {
    final b = TherapistBilling.fromDoc(d);
    if (b == null) continue;
    final trialEnds = _addMonths(b.joinedAt, config.freeTrialMonths);
    final left = trialEnds.difference(now).inDays;
    final paid = b.paidUntil;
    final SubState state;
    final String detail;
    if (now.isBefore(trialEnds)) {
      state = left <= 7 ? SubState.endingSoon : SubState.trial;
      detail = 'مجاني · باقي $left يوم';
      if (left <= 7) ending++;
      active++;
    } else if (paid != null && now.isBefore(paid)) {
      state = SubState.paid;
      detail = 'مدفوع · يتجدد ${paid.day} ${_months[paid.month - 1]}';
      active++;
    } else {
      state = SubState.expired;
      detail = 'انتهت الفترة المجانية';
    }
    subs.add((name: names[d.id]?.isNotEmpty == true ? names[d.id]! : 'أخصائي', state: state, detail: detail));
  }
  // الأهم أول: منتهي، قرّب يخلص، مجاني، مدفوع
  subs.sort((a, b) => [SubState.expired, SubState.endingSoon, SubState.trial, SubState.paid]
      .indexOf(a.state)
      .compareTo([SubState.expired, SubState.endingSoon, SubState.trial, SubState.paid].indexOf(b.state)));

  // ----- آخر النشاطات -----
  final activity = <ActivityItem>[
    for (final d in q(9).docs)
      (
        title: d.data()['role'] == 'therapist'
            ? 'انضم أخصائي جديد: ${d.data()['name'] ?? ''}'
            : 'سجّل ولي أمر جديد: ${d.data()['name'] ?? ''}',
        subtitle: d.data()['email'] as String? ?? '',
        at: _date(d.data()['createdAt']),
      ),
    for (final d in q(10).docs)
      (
        title: 'طلب انضمام جديد: ${d.data()['name'] ?? ''}',
        subtitle: '${d.data()['title'] ?? ''} · ${d.data()['years'] ?? ''}',
        at: _date(d.data()['sentAt']),
      ),
    for (final d in q(11).docs)
      (
        title: 'طلب حماية طفل',
        subtitle: 'من ${d.data()['therapistName'] ?? 'أخصائي'}${d.data()['urgent'] == true ? ' · أولوية عالية' : ''}',
        at: _date(d.data()['sentAt']),
      ),
    for (final d in q(12).docs)
      (
        title: 'إيصال اشتراك شهري',
        subtitle: '${d.data()['therapistName'] ?? ''} · ${d.data()['month'] ?? ''}',
        at: _date(d.data()['sentAt']),
      ),
  ]..sort((a, b) => (b.at ?? DateTime(0)).compareTo(a.at ?? DateTime(0)));

  return OverviewStats(
    guardians: results[0] as int,
    therapists: results[1] as int,
    children: results[2] as int,
    activeSubs: active,
    newGuardians: newSince('guardian'),
    newTherapists: newSince('therapist'),
    signups: signups,
    pendingApplications: results[4] as int,
    protectionOpen: protection.length,
    protectionUrgent: protection.where((p) => p.urgent).length,
    staleReceipts: stale,
    trialsEndingWeek: ending,
    subs: subs,
    activity: activity.take(6).toList(),
  );
}
