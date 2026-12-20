import 'package:flutter/foundation.dart';

/// طلب حماية الطفل: الأخصائي بيطلب من إدارة عبّر جلسة خاصة مع الطفل
/// (بدون ولي الأمر) لما يلاحظ إشي مقلق. الطلب بيوصل للإدارة بس، وما بيوصل
/// أي إشعار لولي الأمر.
// Firestore: protection_requests (services/admin_data.dart)، والإدارة بتقرر من لوحة الويب.

enum ProtectionStatus { review, approved, cancelled }

/// أسباب الطلب (بنقدر نختار أكتر من سبب)
const protectionReasons = [
  'توتر داخل الأسرة',
  'حزن متكرر',
  'طلب الطفل الحديث بخصوصية',
  'سبب آخر',
];

/// شو الأخصائي بيطلب من الإدارة: (العنوان، الشرح، الاسم المختصر بالملخّص)
const protectionAsks = [
  ('جلسة فيديو خاصة دون حضور ولي الأمر', 'يحضرها الطفل وحده عبر عبّر', 'جلسة فيديو خاصة'),
  ('الاطلاع على سجل مشاعر الطفل', 'تسجيلات المشاعر خلال آخر 14 يومًا', 'سجل المشاعر'),
  ('مراسلة الطفل مباشرة', 'رسائل خاصة حتى موعد الجلسة', 'مراسلة مباشرة'),
];

/// أقصى طول لتفاصيل الطلب
const protectionDetailsMax = 300;

class ProtectionRequest {
  const ProtectionRequest({
    required this.id,
    required this.child,
    required this.reasons,
    required this.details,
    required this.asks,
    required this.urgent,
    required this.sentAt,
    this.slot,
    this.status = ProtectionStatus.review,
  });

  final int id;
  final String child, details;
  final List<String> reasons;

  /// فهارس من [protectionAsks]
  final List<int> asks;
  final bool urgent;
  final DateTime sentAt;

  /// الموعد المقترح للجلسة الخاصة (إذا طلب جلسة)
  final DateTime? slot;
  final ProtectionStatus status;

  bool get wantsSession => asks.contains(0);

  /// "عادةً خلال ساعتين" للعاجل
  String get reviewWindow => urgent ? 'عادةً خلال ساعتين' : 'عادةً خلال 24 ساعة';

  ProtectionRequest withStatus(ProtectionStatus s) => ProtectionRequest(
        id: id,
        child: child,
        reasons: reasons,
        details: details,
        asks: asks,
        urgent: urgent,
        sentAt: sentAt,
        slot: slot,
        status: s,
      );
}

final protectionRequests = ValueNotifier<List<ProtectionRequest>>(const []);

int _nextId = 1042;

ProtectionRequest sendProtectionRequest({
  required String child,
  required List<String> reasons,
  required String details,
  required List<int> asks,
  required bool urgent,
  DateTime? slot,
}) {
  final r = ProtectionRequest(
    id: _nextId++,
    child: child,
    reasons: reasons,
    details: details.trim(),
    asks: [...asks]..sort(),
    urgent: urgent,
    sentAt: DateTime.now(),
    slot: asks.contains(0) ? slot : null,
  );
  protectionRequests.value = [...protectionRequests.value, r];
  onProtectionSent?.call(r);
  return r;
}

void _set(int id, ProtectionStatus s) => protectionRequests.value = [
      for (final r in protectionRequests.value) r.id == id ? r.withStatus(s) : r,
    ];

void cancelProtectionRequest(int id) {
  _set(id, ProtectionStatus.cancelled);
  final r = protectionRequestById(id);
  if (r != null) onProtectionCancelled?.call(r);
}

/// بيوصل الطلب / الإلغاء لـ Firestore (protection_requests) — بيعيّنهم firestore_sync
void Function(ProtectionRequest r)? onProtectionSent;
void Function(ProtectionRequest r)? onProtectionCancelled;

/// معرّف الطلب بـ Firestore لكل طلب محلي
final protectionRemoteIds = <int, String>{};

/// طلبات الأخصائي جاية من Firestore (قرار الإدارة) ← بتحل محل اللي بالذاكرة.
/// [remote]: (معرّف Firestore، الطلب بمعرّف محلي أي رقم)
void applyRemoteProtection(List<(String, ProtectionRequest)> remote) {
  final byRemote = {for (final e in protectionRemoteIds.entries) e.value: e.key};
  final list = <ProtectionRequest>[];
  for (final (rid, r) in remote) {
    final id = byRemote[rid] ?? _nextId++;
    protectionRemoteIds[id] = rid;
    list.add(ProtectionRequest(
      id: id,
      child: r.child,
      reasons: r.reasons,
      details: r.details,
      asks: r.asks,
      urgent: r.urgent,
      sentAt: r.sentAt,
      slot: r.slot,
      status: r.status,
    ));
  }
  // طلبات لسا ما وصلت للسيرفر بتضل
  final pending = [
    for (final r in protectionRequests.value)
      if (!protectionRemoteIds.containsKey(r.id)) r,
  ];
  protectionRequests.value = [...list, ...pending]..sort((a, b) => a.sentAt.compareTo(b.sentAt));
}

/// قرار الإدارة بالموافقة. TODO: بيجي من لوحة الإدارة (Cloud Function)
void approveProtectionRequest(int id) => _set(id, ProtectionStatus.approved);

/// آخر طلب مفتوح لطفل (قيد المراجعة أو موافَق عليه)
ProtectionRequest? openProtectionRequest(String child) {
  for (final r in protectionRequests.value.reversed) {
    if (r.child == child && r.status != ProtectionStatus.cancelled) return r;
  }
  return null;
}

ProtectionRequest? protectionRequestById(int id) {
  for (final r in protectionRequests.value) {
    if (r.id == id) return r;
  }
  return null;
}

void resetProtectionRequests() {
  protectionRequests.value = const [];
  protectionRemoteIds.clear();
  _nextId = 1042;
}
