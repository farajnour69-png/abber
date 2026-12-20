import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ===================================================================
// بيانات الإدارة — نفس الملف للتطبيق وللوحة الإدارة (Flutter Web)
// Dart + cloud_firestore بس (بلا شاشات ولا موديلات التطبيق)، عشان اللوحة
// تستعمله زي ما هو.
//
// therapist_billing/{uid}                اشتراك الأخصائي: joinedAt (مرة وحدة)، paidUntil (الأدمن)
// therapist_invoices/{uid_YYYY-MM}       فاتورة الشهر (15%) + إيصالها
//   /receipts/{rid}                      صورة الإيصال base64
// therapist_applications/{uid}           طلب انضمام أخصائي (الـ uid من دخول مجهول)
//   /documents/{d0..d3}                  الوثائق (صور base64)
// protection_requests/{id}               طلب حماية طفل (من الأخصائي للإدارة بس)
// bookings/{id}/payments/{pid}           سجل الدفعات اللي أكّدها الأخصائي
// therapists/{uid}/reviews/{bookingId}   تقييمات الأهالي (+ ratingSum/ratingCount بملف الأخصائي)
// config/app                             إعدادات المنصّة
//
// التطبيق بيكتب، والأدمن بس بيقرأ الكل وبيغيّر الحالة (firestore.rules).
// الخطة المجانية (Spark): بلا Storage ولا Cloud Functions.
// ===================================================================

FirebaseFirestore get _db => FirebaseFirestore.instance;

DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;
Timestamp? _ts(DateTime? d) => d == null ? null : Timestamp.fromDate(d);
List<String> _strs(Object? v) => [for (final x in (v as List? ?? const [])) '$x'];

/// أكبر حجم لصورة (إيصال / وثيقة) بعد التصغير — Firestore لحد 1MB للمستند
const maxImageBytes = 700 * 1024;

String _contentType(String name) => name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';

/// صورة محفوظة جوّا Firestore (إيصال أو وثيقة): "fs:<مسار المستند>"
Future<Uint8List> imageBytes(String ref) async {
  final doc = await _db.doc(ref.startsWith('fs:') ? ref.substring(3) : ref).get();
  final data = doc.data()?['data'] as String?;
  if (data == null) throw StateError('image missing');
  return base64Decode(data);
}

Future<String> _putImage(DocumentReference<Map<String, dynamic>> ref, Uint8List bytes, String name, String by) async {
  if (bytes.length > maxImageBytes) {
    throw FirebaseException(plugin: 'abber', code: 'image-too-large');
  }
  await ref.set({
    'data': base64Encode(bytes),
    'contentType': _contentType(name),
    'by': by,
    'createdAt': FieldValue.serverTimestamp(),
  });
  return 'fs:${ref.path}';
}

// ===================================================================
// 1) اشتراك الأخصائي وفواتيره
// ===================================================================

enum InvoiceStatus { underReview, approved, rejected }

const _invoiceStatus = {
  InvoiceStatus.underReview: 'UNDER_REVIEW',
  InvoiceStatus.approved: 'APPROVED',
  InvoiceStatus.rejected: 'REJECTED',
};

InvoiceStatus _invoiceStatusFrom(Object? s) =>
    _invoiceStatus.entries.where((e) => e.value == s).firstOrNull?.key ?? InvoiceStatus.underReview;

/// "2026-11"
String monthKey(DateTime m) => '${m.year}-${m.month.toString().padLeft(2, '0')}';

/// اشتراك الأخصائي: تاريخ الانضمام (بيبلّش منه الـ 6 شهور المجانية) ولوين مدفوع
class TherapistBilling {
  const TherapistBilling({required this.uid, required this.joinedAt, this.paidUntil});

  final String uid;
  final DateTime joinedAt;

  /// موعد الفاتورة الجاية بعد آخر فاتورة انقبلت (null = ولا فاتورة لسا)
  final DateTime? paidUntil;

  static TherapistBilling? fromDoc(DocumentSnapshot<Map<String, dynamic>> s) {
    final d = s.data();
    final joined = _date(d?['joinedAt']);
    if (d == null || joined == null) return null;
    return TherapistBilling(uid: s.id, joinedAt: joined, paidUntil: _date(d['paidUntil']));
  }
}

class TherapistInvoice {
  const TherapistInvoice({
    required this.id,
    required this.therapistUid,
    required this.therapistName,
    required this.month,
    required this.amountUsd,
    required this.paymentsTotalUsd,
    required this.paymentsCount,
    required this.payMethod,
    required this.receiptPath,
    required this.status,
    this.sentAt,
    this.reviewedAt,
    this.note = '',
  });

  final String id, therapistUid, therapistName, payMethod, receiptPath, note;

  /// "YYYY-MM": الشهر اللي انحسبت عليه النسبة
  final String month;

  /// المبلغ المطلوب (النسبة)، وأرباح الشهر، وعدد الدفعات المؤكدة (شاشة 08.1)
  final double amountUsd, paymentsTotalUsd;
  final int paymentsCount;
  final InvoiceStatus status;
  final DateTime? sentAt, reviewedAt;

  static TherapistInvoice fromDoc(DocumentSnapshot<Map<String, dynamic>> s) {
    final d = s.data() ?? const {};
    return TherapistInvoice(
      id: s.id,
      therapistUid: d['therapistUid'] as String? ?? '',
      therapistName: d['therapistName'] as String? ?? '',
      month: d['month'] as String? ?? '',
      amountUsd: (d['amountUsd'] as num?)?.toDouble() ?? 0,
      paymentsTotalUsd: (d['paymentsTotalUsd'] as num?)?.toDouble() ?? 0,
      paymentsCount: (d['paymentsCount'] as num?)?.toInt() ?? 0,
      payMethod: d['payMethod'] as String? ?? '',
      receiptPath: d['receiptPath'] as String? ?? '',
      status: _invoiceStatusFrom(d['status']),
      sentAt: _date(d['sentAt']),
      reviewedAt: _date(d['reviewedAt']),
      note: d['note'] as String? ?? '',
    );
  }
}

class BillingData {
  BillingData._();

  static DocumentReference<Map<String, dynamic>> billingRef(String uid) => _db.collection('therapist_billing').doc(uid);
  static CollectionReference<Map<String, dynamic>> get invoices => _db.collection('therapist_invoices');

  // ----- التطبيق (الأخصائي) -----

  /// أول دخول للأخصائي: بيسجّل تاريخ الانضمام مرة وحدة (القواعد بتمنع تغييره)
  static Future<TherapistBilling?> ensureBilling(String uid) async {
    final ref = billingRef(uid);
    final s = await ref.get();
    if (!s.exists) {
      await ref.set({'joinedAt': FieldValue.serverTimestamp()});
      return TherapistBilling.fromDoc(await ref.get());
    }
    return TherapistBilling.fromDoc(s);
  }

  static Stream<TherapistBilling?> watchBilling(String uid) => billingRef(uid).snapshots().map(TherapistBilling.fromDoc);

  /// فواتير الأخصائي (الأحدث أول)
  static Stream<List<TherapistInvoice>> watchMyInvoices(String uid) => invoices
      .where('therapistUid', isEqualTo: uid)
      .snapshots()
      .map((q) => [for (final d in q.docs) TherapistInvoice.fromDoc(d)]..sort((a, b) => b.month.compareTo(a.month)));

  /// «أرسلت الدفعة» من فاتورة الاشتراك: الإيصال + الفاتورة (قيد المراجعة)
  static Future<String> submitInvoice({
    required String uid,
    required String therapistName,
    required DateTime month,
    required double amountUsd,
    required double paymentsTotalUsd,
    required int paymentsCount,
    required String payMethod,
    required Uint8List receipt,
    required String receiptName,
  }) async {
    final id = '${uid}_${monthKey(month)}';
    final ref = invoices.doc(id);
    final receiptPath = await _putImage(ref.collection('receipts').doc(), receipt, receiptName, uid);
    await ref.set({
      'therapistUid': uid,
      'therapistName': therapistName,
      'month': monthKey(month),
      'amountUsd': amountUsd,
      'paymentsTotalUsd': paymentsTotalUsd,
      'paymentsCount': paymentsCount,
      'payMethod': payMethod,
      'receiptPath': receiptPath,
      'sentAt': FieldValue.serverTimestamp(),
      'status': 'UNDER_REVIEW',
    });
    return id;
  }

  // ----- لوحة الإدارة -----

  static Stream<List<TherapistInvoice>> watchAllInvoices({InvoiceStatus? status}) {
    Query<Map<String, dynamic>> q = invoices;
    if (status != null) q = q.where('status', isEqualTo: _invoiceStatus[status]);
    return q.snapshots().map((s) => [for (final d in s.docs) TherapistInvoice.fromDoc(d)]
      ..sort((a, b) => (b.sentAt ?? DateTime(0)).compareTo(a.sentAt ?? DateTime(0))));
  }

  /// الأدمن قبل الإيصال (الفاتورة الجاية بعد شهر) أو رفضه مع ملاحظة
  static Future<void> reviewInvoice(TherapistInvoice inv,
      {required bool approve, String note = '', required String adminUid, DateTime? nextDueAt}) async {
    final batch = _db.batch()
      ..update(invoices.doc(inv.id), {
        'status': approve ? 'APPROVED' : 'REJECTED',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminUid,
        'note': note,
      });
    if (approve && nextDueAt != null) {
      batch.set(billingRef(inv.therapistUid), {'paidUntil': Timestamp.fromDate(nextDueAt)}, SetOptions(merge: true));
    }
    await batch.commit();
  }
}

// ===================================================================
// 2) طلبات انضمام الأخصائيين
// ===================================================================

enum ApplicationStatus { received, missingDocuments, documentsReviewed, interview, approved, rejected }

const _appStatus = {
  ApplicationStatus.received: 'RECEIVED',
  ApplicationStatus.missingDocuments: 'MISSING_DOCUMENTS',
  ApplicationStatus.documentsReviewed: 'DOCUMENTS_REVIEWED',
  ApplicationStatus.interview: 'INTERVIEW',
  ApplicationStatus.approved: 'APPROVED',
  ApplicationStatus.rejected: 'REJECTED',
};

ApplicationStatus _appStatusFrom(Object? s) =>
    _appStatus.entries.where((e) => e.value == s).firstOrNull?.key ?? ApplicationStatus.received;

/// وثيقة مرفوعة: اسمها (الهوية، الشهادة...) واسم الملف ومرجعه
typedef ApplicationDocument = ({String label, String file, String path});

class TherapistApplicationData {
  const TherapistApplicationData({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.country,
    required this.city,
    required this.title,
    required this.years,
    required this.specialties,
    required this.signLevel,
    required this.licenseNo,
    required this.issuer,
    required this.documents,
    this.status = ApplicationStatus.received,
    this.sentAt,
    this.note = '',
  });

  final String uid, name, email, phone, country, city, title, years, signLevel, licenseNo, issuer, note;
  final List<String> specialties;
  final List<ApplicationDocument> documents;
  final ApplicationStatus status;
  final DateTime? sentAt;

  static TherapistApplicationData fromDoc(DocumentSnapshot<Map<String, dynamic>> s) {
    final d = s.data() ?? const {};
    String str(String k) => d[k] as String? ?? '';
    return TherapistApplicationData(
      uid: s.id,
      name: str('name'),
      email: str('email'),
      phone: str('phone'),
      country: str('country'),
      city: str('city'),
      title: str('title'),
      years: str('years'),
      specialties: _strs(d['specialties']),
      signLevel: str('signLevel'),
      licenseNo: str('licenseNo'),
      issuer: str('issuer'),
      documents: [
        for (final x in (d['documents'] as List? ?? const []))
          if (x is Map) (label: '${x['label']}', file: '${x['file']}', path: '${x['path']}'),
      ],
      status: _appStatusFrom(d['status']),
      sentAt: _date(d['sentAt']),
      note: str('note'),
    );
  }
}

class ApplicationsData {
  ApplicationsData._();

  static CollectionReference<Map<String, dynamic>> get applications => _db.collection('therapist_applications');

  // ----- التطبيق (المتقدّم، داخل بحساب مجهول) -----

  /// المتقدّم ما عنده حساب: بندخّله دخول مجهول (Anonymous، مجاني) عشان
  /// القواعد تعرف مين صاحب الطلب. بيرجّع الـ uid.
  static Future<String> signInApplicant() async {
    final auth = FirebaseAuth.instance;
    // داخل من قبل (مجهول، أو بحساب وهاد نادر) ← الطلب باسمه
    final u = auth.currentUser;
    if (u != null) return u.uid;
    return (await auth.signInAnonymously()).user!.uid;
  }

  /// بيرفع الوثائق (d0..d3) وبعدين الطلب. [uid] = حساب الدخول المجهول.
  static Future<void> submit(
    String uid,
    TherapistApplicationData a, {
    required List<({String label, String file, Uint8List bytes})> documents,
  }) async {
    final ref = applications.doc(uid);
    final docs = <Map<String, String>>[];
    for (var i = 0; i < documents.length && i < 4; i++) {
      final f = documents[i];
      final path = await _putImage(ref.collection('documents').doc('d$i'), f.bytes, f.file, uid);
      docs.add({'label': f.label, 'file': f.file, 'path': path});
    }
    await ref.set({
      'name': a.name,
      'email': a.email,
      'phone': a.phone,
      'country': a.country,
      'city': a.city,
      'title': a.title,
      'years': a.years,
      'specialties': a.specialties,
      'signLevel': a.signLevel,
      'licenseNo': a.licenseNo,
      'issuer': a.issuer,
      'documents': docs,
      'status': 'RECEIVED',
      'sentAt': FieldValue.serverTimestamp(),
    });
  }

  static Stream<TherapistApplicationData?> watch(String uid) =>
      applications.doc(uid).snapshots().map((s) => s.exists ? TherapistApplicationData.fromDoc(s) : null);

  // ----- لوحة الإدارة -----

  static Stream<List<TherapistApplicationData>> watchAll({ApplicationStatus? status}) {
    Query<Map<String, dynamic>> q = applications;
    if (status != null) q = q.where('status', isEqualTo: _appStatus[status]);
    return q.snapshots().map((s) => [for (final d in s.docs) TherapistApplicationData.fromDoc(d)]
      ..sort((a, b) => (b.sentAt ?? DateTime(0)).compareTo(a.sentAt ?? DateTime(0))));
  }

  static Future<void> setStatus(String uid, ApplicationStatus status, {String note = '', required String adminUid}) =>
      applications.doc(uid).update({
        'status': _appStatus[status],
        'note': note,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminUid,
      });
}

// ===================================================================
// 3) طلبات حماية الطفل (من الأخصائي للإدارة بس — ولي الأمر ما بيوصله إشي)
// ===================================================================

/// closed = الإدارة خلّصت المتابعة وسكّرت الطلب
enum ProtectionState { review, approved, rejected, cancelled, closed }

const _protState = {
  ProtectionState.review: 'REVIEW',
  ProtectionState.approved: 'APPROVED',
  ProtectionState.rejected: 'REJECTED',
  ProtectionState.cancelled: 'CANCELLED',
  ProtectionState.closed: 'CLOSED',
};

ProtectionState _protStateFrom(Object? s) =>
    _protState.entries.where((e) => e.value == s).firstOrNull?.key ?? ProtectionState.review;

class ProtectionRequestData {
  const ProtectionRequestData({
    required this.id,
    required this.therapistUid,
    required this.therapistName,
    required this.bookingId,
    required this.childName,
    required this.reasons,
    required this.details,
    required this.asks,
    required this.urgent,
    this.slot,
    this.status = ProtectionState.review,
    this.sentAt,
    this.note = '',
  });

  final String id, therapistUid, therapistName, bookingId, childName, details, note;
  final List<String> reasons;

  /// فهارس الطلبات (جلسة خاصة، سجل المشاعر، مراسلة مباشرة)
  final List<int> asks;
  final bool urgent;
  final DateTime? slot, sentAt;
  final ProtectionState status;

  static ProtectionRequestData fromDoc(DocumentSnapshot<Map<String, dynamic>> s) {
    final d = s.data() ?? const {};
    return ProtectionRequestData(
      id: s.id,
      therapistUid: d['therapistUid'] as String? ?? '',
      therapistName: d['therapistName'] as String? ?? '',
      bookingId: d['bookingId'] as String? ?? '',
      childName: d['childName'] as String? ?? '',
      reasons: _strs(d['reasons']),
      details: d['details'] as String? ?? '',
      asks: [for (final x in (d['asks'] as List? ?? const [])) (x as num).toInt()],
      urgent: d['urgent'] == true,
      slot: _date(d['slot']),
      status: _protStateFrom(d['status']),
      sentAt: _date(d['sentAt']),
      note: d['note'] as String? ?? '',
    );
  }
}

class ProtectionData {
  ProtectionData._();

  static CollectionReference<Map<String, dynamic>> get requests => _db.collection('protection_requests');

  // ----- التطبيق (الأخصائي) -----

  /// معرّف جديد قبل الإرسال (عشان التطبيق يربطه بالطلب المحلي فورًا)
  static String newId() => requests.doc().id;

  /// بيرجّع معرّف الطلب
  static Future<String> send({
    String? id,
    required String therapistUid,
    required String therapistName,
    required String bookingId,
    required String childName,
    required List<String> reasons,
    required String details,
    required List<int> asks,
    required bool urgent,
    DateTime? slot,
  }) async {
    final ref = requests.doc(id);
    await ref.set({
      'therapistUid': therapistUid,
      'therapistName': therapistName,
      'bookingId': bookingId,
      'childName': childName,
      'reasons': reasons,
      'details': details,
      'asks': asks,
      'urgent': urgent,
      'slot': _ts(slot),
      'status': 'REVIEW',
      'sentAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// الأخصائي بيلغي طلبه (وهو قيد المراجعة)
  static Future<void> cancel(String id) => requests.doc(id).update({'status': 'CANCELLED'});

  static Stream<List<ProtectionRequestData>> watchMine(String therapistUid) => requests
      .where('therapistUid', isEqualTo: therapistUid)
      .snapshots()
      .map((q) => [for (final d in q.docs) ProtectionRequestData.fromDoc(d)]);

  // ----- لوحة الإدارة -----

  static Stream<List<ProtectionRequestData>> watchAll({ProtectionState? status}) {
    Query<Map<String, dynamic>> q = requests;
    if (status != null) q = q.where('status', isEqualTo: _protState[status]);
    return q.snapshots().map((s) => [for (final d in s.docs) ProtectionRequestData.fromDoc(d)]
      // العاجل أول، وبعدين الأحدث
      ..sort((a, b) => a.urgent != b.urgent
          ? (a.urgent ? -1 : 1)
          : (b.sentAt ?? DateTime(0)).compareTo(a.sentAt ?? DateTime(0))));
  }

  static Future<void> setStatus(String id, ProtectionState status, {String note = '', required String adminUid}) =>
      requests.doc(id).update({
        'status': _protState[status],
        'note': note,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminUid,
      });
}

// ===================================================================
// 4) سجل المدفوعات: bookings/{id}/payments/{pid}
// الأخصائي بيكتب الدفعة لما يأكّد استلامها (أول خطة / جلسة / تجديد).
// ولي الأمر والأخصائي والأدمن بيقرأوا. ما في تعديل ولا حذف (إلا الأدمن).
// ===================================================================

enum PaymentKind { plan, single, renewal }

class BookingPayment {
  const BookingPayment({
    required this.id,
    required this.bookingId,
    required this.kind,
    required this.amountUsd,
    required this.payMethod,
    required this.invoice,
    this.paidAt,
    this.confirmedAt,
    this.receiptPath,
  });

  /// "first" لأول دفعة، و"r" + yyyymmdd للتجديد (حسب نهاية الخطة الجديدة)
  final String id, bookingId;
  final PaymentKind kind;
  final int amountUsd;
  final String payMethod, invoice;

  /// وقت ما ولي الأمر أرسل الدفعة، ووقت ما الأخصائي أكّدها
  final DateTime? paidAt, confirmedAt;
  final String? receiptPath;

  static BookingPayment fromDoc(DocumentSnapshot<Map<String, dynamic>> s) {
    final d = s.data() ?? const {};
    return BookingPayment(
      id: s.id,
      bookingId: s.reference.parent.parent?.id ?? '',
      kind: PaymentKind.values.where((k) => k.name == d['kind']).firstOrNull ?? PaymentKind.plan,
      amountUsd: (d['amountUsd'] as num?)?.toInt() ?? 0,
      payMethod: d['payMethod'] as String? ?? '',
      invoice: d['invoice'] as String? ?? '',
      paidAt: _date(d['paidAt']),
      confirmedAt: _date(d['confirmedAt']),
      receiptPath: d['receiptPath'] as String?,
    );
  }
}

class PaymentsData {
  PaymentsData._();

  static CollectionReference<Map<String, dynamic>> of(String bookingId) =>
      _db.collection('bookings').doc(bookingId).collection('payments');

  /// الأخصائي أكّد الاستلام ← بيسجّل الدفعة (المعرّف ثابت، فما بتتكرر)
  static Future<void> record(
    String bookingId, {
    required String id,
    required PaymentKind kind,
    required int amountUsd,
    required String payMethod,
    required String invoice,
    DateTime? paidAt,
    String? receiptPath,
  }) =>
      of(bookingId).doc(id).set({
        'kind': kind.name,
        'amountUsd': amountUsd,
        'payMethod': payMethod,
        'invoice': invoice,
        'paidAt': _ts(paidAt),
        'confirmedAt': FieldValue.serverTimestamp(),
        'receiptPath': ?receiptPath,
      });

  static Stream<List<BookingPayment>> watch(String bookingId) => of(bookingId).snapshots().map((q) =>
      [for (final d in q.docs) BookingPayment.fromDoc(d)]
        ..sort((a, b) => (a.confirmedAt ?? DateTime(0)).compareTo(b.confirmedAt ?? DateTime(0))));

  /// لوحة الإدارة: كل الدفعات (لمراجعة فواتير الأخصائيين)
  static Stream<List<BookingPayment>> watchAll() =>
      _db.collectionGroup('payments').snapshots().map((q) => [for (final d in q.docs) BookingPayment.fromDoc(d)]);

  /// عدد دفعات بشهر (حسب وقت التأكيد)
  static int monthCount(Iterable<BookingPayment> list, DateTime month) => list
      .where((p) => p.confirmedAt != null && p.confirmedAt!.year == month.year && p.confirmedAt!.month == month.month)
      .length;

  /// مجموع دفعات أخصائي بشهر (للأدمن: يتأكد من مبلغ الفاتورة)
  static double monthTotal(Iterable<BookingPayment> list, DateTime month) => list
      .where((p) => p.confirmedAt != null && p.confirmedAt!.year == month.year && p.confirmedAt!.month == month.month)
      .fold(0.0, (a, p) => a + p.amountUsd);
}

// ===================================================================
// 5) إعدادات المنصّة (Admin 10): config/app — الكل بيقرأ، الأدمن بس بيعدّل
// ===================================================================

class AppConfig {
  const AppConfig({
    this.sessionPriceMinUsd = 15,
    this.sessionPriceMaxUsd = 40,
    this.commission = 0.15,
    this.freeTrialMonths = 6,
  });

  /// حدود سعر الجلسة اللي بيحددها الأخصائي
  final int sessionPriceMinUsd, sessionPriceMaxUsd;

  /// نسبة اشتراك الأخصائي من أرباحه الشهرية (0.15 = 15%)
  final double commission;

  /// الفترة المجانية للأخصائي الجديد (أشهر)
  final int freeTrialMonths;

  static AppConfig fromMap(Map<String, dynamic>? d) {
    const def = AppConfig();
    if (d == null) return def;
    return AppConfig(
      sessionPriceMinUsd: (d['sessionPriceMinUsd'] as num?)?.toInt() ?? def.sessionPriceMinUsd,
      sessionPriceMaxUsd: (d['sessionPriceMaxUsd'] as num?)?.toInt() ?? def.sessionPriceMaxUsd,
      commission: (d['commission'] as num?)?.toDouble() ?? def.commission,
      freeTrialMonths: (d['freeTrialMonths'] as num?)?.toInt() ?? def.freeTrialMonths,
    );
  }

  Map<String, dynamic> toMap() => {
        'sessionPriceMinUsd': sessionPriceMinUsd,
        'sessionPriceMaxUsd': sessionPriceMaxUsd,
        'commission': commission,
        'freeTrialMonths': freeTrialMonths,
      };
}

class ConfigData {
  ConfigData._();

  static DocumentReference<Map<String, dynamic>> get ref => _db.collection('config').doc('app');

  static Stream<AppConfig> watch() => ref.snapshots().map((s) => AppConfig.fromMap(s.data()));

  static Future<AppConfig> load() async => AppConfig.fromMap((await ref.get()).data());

  /// لوحة الإدارة بس (القواعد)
  static Future<void> save(AppConfig c, {required String adminUid}) =>
      ref.set({...c.toMap(), 'updatedAt': FieldValue.serverTimestamp(), 'updatedBy': adminUid});
}

// ===================================================================
// 6) تقييمات الأخصائيين: therapists/{uid}/reviews/{bookingId}
// تقييم واحد لكل عائلة (حجز) بيتعدّل مع كل جلسة. مع كل كتابة بيتحدّث بنفس
// العملية مجموع النجوم وعددها بملف الأخصائي (ratingSum, ratingCount)،
// والقواعد بتتأكد إنه الفرق مطابق (بلا Cloud Functions).
// ===================================================================

class TherapistReview {
  const TherapistReview({
    required this.bookingId,
    required this.stars,
    required this.text,
    required this.name,
    this.updatedAt,
  });

  final String bookingId, text;

  /// اسم ولي الأمر مختصر ("سارة ح.")
  final String name;
  final int stars;
  final DateTime? updatedAt;

  static TherapistReview fromDoc(DocumentSnapshot<Map<String, dynamic>> s) {
    final d = s.data() ?? const {};
    return TherapistReview(
      bookingId: s.id,
      stars: (d['stars'] as num?)?.toInt() ?? 0,
      text: d['text'] as String? ?? '',
      name: d['name'] as String? ?? '',
      updatedAt: _date(d['updatedAt']),
    );
  }
}

/// "سارة حسن" ← "سارة ح."
String shortReviewerName(String full) {
  final parts = full.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'وليّ أمر';
  if (parts.length == 1) return parts.first;
  return '${parts.first} ${String.fromCharCode(parts[1].runes.first)}.';
}

class ReviewsData {
  ReviewsData._();

  static DocumentReference<Map<String, dynamic>> _therapist(String uid) => _db.collection('therapists').doc(uid);
  static CollectionReference<Map<String, dynamic>> of(String therapistUid) =>
      _therapist(therapistUid).collection('reviews');

  /// ولي الأمر قيّم (أول مرة أو عدّل تقييمه) ← التقييم + مجموع الأخصائي بعملية وحدة
  static Future<void> submit({
    required String therapistUid,
    required String bookingId,
    required String by,
    required int stars,
    required String name,
    String text = '',
  }) async {
    final rRef = of(therapistUid).doc(bookingId);
    final tRef = _therapist(therapistUid);
    await _db.runTransaction((tx) async {
      final old = await tx.get(rRef);
      final t = await tx.get(tRef);
      final oldStars = old.exists ? (old.data()?['stars'] as num?)?.toInt() ?? 0 : 0;
      final sum = (t.data()?['ratingSum'] as num?)?.toInt() ?? 0;
      final count = (t.data()?['ratingCount'] as num?)?.toInt() ?? 0;
      tx.set(rRef, {
        'stars': stars,
        'text': text.length > 300 ? text.substring(0, 300) : text,
        'name': name,
        'by': by,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.update(tRef, {
        'ratingSum': sum - oldStars + stars,
        'ratingCount': old.exists ? count : count + 1,
        'lastReview': bookingId,
      });
    });
  }

  /// تقييمات أخصائي (الأحدث أول)
  static Stream<List<TherapistReview>> watch(String therapistUid) => of(therapistUid).snapshots().map((q) =>
      [for (final d in q.docs) TherapistReview.fromDoc(d)]
        ..sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0))));
}

// ===================================================================
// 7) طلبات الدعم ("التواصل مع الدعم"): support_requests/{id}
// المستخدم بيبعت ويقرأ طلباته، والأدمن بيرد ويغيّر الحالة.
// ===================================================================

enum SupportStatus { open, answered, closed }

const _supportStatus = {
  SupportStatus.open: 'OPEN',
  SupportStatus.answered: 'ANSWERED',
  SupportStatus.closed: 'CLOSED',
};

class SupportRequest {
  const SupportRequest({
    required this.id,
    required this.number,
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.category,
    required this.subject,
    required this.message,
    this.status = SupportStatus.open,
    this.reply = '',
    this.createdAt,
    this.attachmentPath,
  });

  /// [role] مطابق لـ users/{uid}.role (القاعدة بتتحقق)، بس الاسم والإيميل
  /// بيكتبهم المستخدم: للعرض الدقيق بلوحة الإدارة اقرأ users/{uid}.
  final String id, number, uid, name, email, role, category, subject, message, reply;
  final SupportStatus status;
  final DateTime? createdAt;

  /// لقطة الشاشة بـ bucket "support" (للعرض: supportAttachmentUrl). null = بلا مرفق
  final String? attachmentPath;

  static SupportRequest fromDoc(DocumentSnapshot<Map<String, dynamic>> s) {
    final d = s.data() ?? const {};
    String str(String k) => d[k] as String? ?? '';
    return SupportRequest(
      id: s.id,
      number: str('number'),
      uid: str('uid'),
      name: str('name'),
      email: str('email'),
      role: str('role'),
      category: str('category'),
      subject: str('subject'),
      message: str('message'),
      status: _supportStatus.entries.where((e) => e.value == d['status']).firstOrNull?.key ?? SupportStatus.open,
      reply: str('reply'),
      createdAt: _date(d['createdAt']),
      attachmentPath: d['attachmentPath'] as String?,
    );
  }
}

class SupportData {
  SupportData._();

  static CollectionReference<Map<String, dynamic>> get requests => _db.collection('support_requests');

  /// رقم الطلب اللي بيشوفه المستخدم ("ABR-7K2Q9X") من معرّف المستند
  static String numberOf(String id) => 'ABR-${id.substring(0, 6).toUpperCase()}';

  // ----- التطبيق -----

  /// معرّف طلب جديد (قبل الإرسال، عشان المرفق ينرفع على {uid}/{id}.jpg)
  static String newId() => requests.doc().id;

  /// بيرجّع رقم الطلب. [attachmentPath] = مسار لقطة الشاشة بـ bucket "support"
  static Future<String> send({
    String? id,
    required String uid,
    required String name,
    required String email,
    required String category,
    required String subject,
    required String message,
    String? attachmentPath,
  }) async {
    final ref = requests.doc(id);
    final number = numberOf(ref.id);
    // الدور من ملفه الحقيقي (القاعدة بترفض أي دور ما بيطابق users/{uid}.role)
    final role = (await _db.collection('users').doc(uid).get()).data()?['role'] as String? ?? 'guardian';
    await ref.set({
      'attachmentPath': ?attachmentPath,
      'number': number,
      'uid': uid,
      'name': name.length > 80 ? name.substring(0, 80) : name,
      'email': email,
      'role': role,
      'category': category,
      'subject': subject.length > 120 ? subject.substring(0, 120) : subject,
      'message': message.length > 2000 ? message.substring(0, 2000) : message,
      'status': 'OPEN',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return number;
  }

  static Stream<List<SupportRequest>> watchMine(String uid) => requests
      .where('uid', isEqualTo: uid)
      .snapshots()
      .map((q) => [for (final d in q.docs) SupportRequest.fromDoc(d)]
        ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0))));

  // ----- لوحة الإدارة -----

  static Stream<List<SupportRequest>> watchAll({SupportStatus? status}) {
    Query<Map<String, dynamic>> q = requests;
    if (status != null) q = q.where('status', isEqualTo: _supportStatus[status]);
    return q.snapshots().map((s) => [for (final d in s.docs) SupportRequest.fromDoc(d)]
      ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0))));
  }

  static Future<void> reply(String id, String text, {required String adminUid, SupportStatus status = SupportStatus.answered}) =>
      requests.doc(id).update({
        'reply': text,
        'status': _supportStatus[status],
        'repliedAt': FieldValue.serverTimestamp(),
        'repliedBy': adminUid,
      });
}

// ===================================================================
// الحسابات (users) للوحة الأدمن: أولياء الأمور والأخصائيين.
// ما في orderBy('createdAt') ولا where عليه: Firestore بيخبّي أي مستند ناقصه
// الحقل، وفي حسابات قديمة بلا createdAt. بنرتّب هون (الجديد أول، اللي بلا تاريخ آخر).
// ===================================================================

class AdminUserRow {
  const AdminUserRow({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
    this.disabled = false,
    this.createdAt,
    this.adminRole = 'support',
  });

  final String uid, name, email, role, phone;
  final bool disabled;

  /// دور عضو الإدارة (owner / supervisor / support). بلا adminRole = support (أقل صلاحية، زي القواعد)
  final String adminRole;

  /// null = حساب قديم بلا تاريخ تسجيل (بيبيّن عادي، بس "—" مكان التاريخ)
  final DateTime? createdAt;

  factory AdminUserRow.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return AdminUserRow(
      uid: doc.id,
      name: d['name'] as String? ?? '',
      email: d['email'] as String? ?? '',
      role: d['role'] as String? ?? 'guardian',
      phone: d['phone'] as String? ?? '',
      disabled: d['disabled'] == true,
      createdAt: _date(d['createdAt']),
      adminRole: switch (d['adminRole']) { 'owner' => 'owner', 'supervisor' => 'supervisor', _ => 'support' },
    );
  }
}

/// الجديد أول، واللي بلا createdAt بالآخر (مش مخفي)
int compareUsersNewestFirst(AdminUserRow a, AdminUserRow b) {
  final x = a.createdAt, y = b.createdAt;
  if (x == null && y == null) return a.name.compareTo(b.name);
  if (x == null) return 1;
  if (y == null) return -1;
  return y.compareTo(x);
}

class UsersData {
  static CollectionReference<Map<String, dynamic>> get users => _db.collection('users');

  /// كل الحسابات بهالدور ('guardian' / 'therapist' / 'admin')، مرتّبة بالجهاز
  static Stream<List<AdminUserRow>> watchByRole(String role) =>
      users.where('role', isEqualTo: role).snapshots().map(
          (s) => s.docs.map(AdminUserRow.fromDoc).toList()..sort(compareUsersNewestFirst));

  /// إيقاف / تفعيل حساب (الأدمن بس: المستخدم ما بيقدر يغيّر disabled بالقواعد)
  static Future<void> setDisabled(String uid, bool disabled) =>
      users.doc(uid).update({'disabled': disabled});
}
