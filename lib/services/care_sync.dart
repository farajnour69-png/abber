import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/care_plan_data.dart';
import '../models/helper_chat.dart';
import '../models/therapist.dart';
import '../models/therapist_reports.dart';
import '../models/weekly_reports.dart';
import '../screens/child_switcher_sheet.dart';
import '../screens/link_therapist_screens.dart';
import 'inbox.dart';
import 'video_notes.dart' show deleteExpiredVideoNotes, isLocalVideo;

// ===================================================================
// المرحلة 2: اللي بيتشارك بين ولي الأمر والأخصائي بعد تأكيد الدفعة (PAID)
//   bookings/{id}/messages/{mid}  شات الطفل مع الأخصائي (ما بينعدّل ولا بينحذف)
//   bookings/{id}/sessions/{sid}  مواعيد الجلسات + ملخّص الأخصائي
//   bookings/{id}/reports/{rid}   التقارير الأسبوعية (الأخصائي بيكتبها)
// كل حجز مدفوع ← بنسمع على مجموعاته الثلاث. التغييرات المحلية بتنبعت عبر الـ hooks.
// ===================================================================

class CareSync {
  CareSync._({required this.isTherapist});

  final bool isTherapist;

  /// المستمعين لكل حجز
  final _subs = <String, List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>>{};

  /// الحجز لكل طفل (بالاسم)
  final _bookingOf = <String, String>{};
  final _therapistOf = <String, Therapist>{};

  bool _applying = false;

  static CareSync? current;

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static DocumentReference<Map<String, dynamic>> _b(String id) => _db.collection('bookings').doc(id);

  static void start({required bool isTherapist}) {
    stop();
    final s = CareSync._(isTherapist: isTherapist);
    current = s;
    // الحساب الحقيقي ما بيعرض تقارير تجريبية
    weeklyReports.value = const [];
    onChatSent = (child, msg) => s._applying ? null : s._sendMessage(child, msg).ignore();
    videoNoteBookingOf = s._idFor;
    onSessionChanged = (before, after) => s._applying ? null : s._pushSession(before, after).ignore();
    onSummarySaved = (b, summary) => s._applying ? null : s._pushSummary(b, summary).ignore();
    onWeeklyReportSent = (r) => s._applying ? null : s._pushReport(r).ignore();
  }

  static void stop() {
    final s = current;
    if (s != null) {
      for (final list in s._subs.values) {
        for (final sub in list) {
          sub.cancel();
        }
      }
    }
    current = null;
    onChatSent = null;
    videoNoteBookingOf = null;
    onSessionChanged = null;
    onSummarySaved = null;
    onWeeklyReportSent = null;
    remoteChildren.clear();
  }

  /// حجز صار مدفوع: بنسمع على الشات والجلسات والتقارير تبعه
  void watch(String bookingId, ChildProfile child, Therapist therapist, {required bool shareReports}) {
    _bookingOf[child.name] = bookingId;
    _therapistOf[child.name] = therapist;
    if (isTherapist) remoteChildren[child.name] = child;
    if (_subs.containsKey(bookingId)) return;
    final ref = _b(bookingId);
    _subs[bookingId] = [
      ref.collection('messages').orderBy('time').limitToLast(300).snapshots().listen(
            (q) {
              final msgs = [for (final d in q.docs) _msgFrom(d.data())];
              _apply(() => applyRemoteChat(child.name, msgs));
              // فيديوهات الملاحظات اللي خلص عمرها (24 ساعة) بتنحذف من Supabase
              deleteExpiredVideoNotes(bookingId, msgs, isGuardian: !isTherapist).ignore();
            },
            onError: (_) {},
          ),
      ref.collection('sessions').snapshots().listen((q) {
        _apply(() {
          final list = <SessionBooking>[];
          for (final d in q.docs) {
            final b = _sessionFrom(child.name, therapist, d.data());
            if (b == null) continue;
            list.add(b);
            final sum = d.data()['summary'];
            if (sum is Map) applyRemoteSummary(child.name, b.start, _summaryFrom(sum.cast<String, dynamic>()));
          }
          applyRemoteSessions(child.name, list);
        });
      }, onError: (_) {}),
      if (isTherapist || shareReports)
        ref.collection('reports').orderBy('sentAt', descending: true).limit(60).snapshots().listen(
              (q) => _apply(() => applyRemoteReports(child.name, [for (final d in q.docs) _reportFrom(d.data())])),
              onError: (_) {},
            ),
    ];
  }

  void _apply(void Function() f) {
    _applying = true;
    try {
      f();
    } finally {
      _applying = false;
    }
  }

  String? _idFor(String childName) => _bookingOf[childName] ?? linkRequests.value[childName]?.id;

  // ===== الشات =====

  Future<void> _sendMessage(ChildProfile child, ChatMsg m) async {
    final id = _idFor(child.name);
    if (id == null) return;
    // فيديو ما انرفع (على الجهاز بس) ما بينبعت
    if (m.video case final v? when isLocalVideo(v)) return;
    try {
      await _b(id).collection('messages').add({
        'from': m.fromChild ? 'child' : 'therapist',
        'text': m.text.length > 500 ? m.text.substring(0, 500) : m.text,
        if (m.sticker) 'sticker': true,
        'image': ?m.image,
        'activity': ?m.activity,
        'video': ?m.video,
        'secs': ?m.secs,
        'time': FieldValue.serverTimestamp(),
      });
      final t = _therapistOf[child.name];
      final other = isTherapist ? id.split('_').first : t?.uid;
      if (other != null) {
        await Inbox.send(
          toUid: other,
          bookingId: id,
          type: NoticeType.message,
          title: isTherapist ? 'رسالة جديدة من ${t?.name ?? 'الأخصائي'}' : 'رسالة جديدة من ${child.firstName}',
          body: m.video != null ? 'أرسل ملاحظة فيديو 🎥' : m.image != null ? 'أرسل ملصقًا' : m.text,
        );
      }
    } on FirebaseException {
      // بدون إنترنت: Firestore بيبعتها لما يرجع
    }
  }

  static ChatMsg _msgFrom(Map<String, dynamic> d) => ChatMsg(
        fromChild: d['from'] == 'child',
        text: d['text'] as String? ?? '',
        time: (d['time'] as Timestamp?)?.toDate() ?? DateTime.now(),
        sticker: d['sticker'] == true,
        image: d['image'] as String?,
        activity: d['activity'] as String?,
        video: d['video'] as String?,
        secs: (d['secs'] as num?)?.toInt(),
      );

  // ===== الجلسات =====

  static String _sid(DateTime start) => 's${start.millisecondsSinceEpoch}';

  Future<void> _pushSession(SessionBooking? before, SessionBooking? after) async {
    if (isTherapist) return; // ولي الأمر هو اللي بيحجز ويلغي ويأكد الجلسة
    final name = (after ?? before)!.childName;
    final id = _idFor(name);
    if (id == null) return;
    final col = _b(id).collection('sessions');
    try {
      if (after == null) {
        await col.doc(_sid(before!.start)).delete();
        return;
      }
      if (before == null) {
        await col.doc(_sid(after.start)).set({
          'start': Timestamp.fromDate(after.start),
          'minutes': after.minutes,
          'note': after.note.length > 300 ? after.note.substring(0, 300) : after.note,
          'remind': after.remind,
          'singlePaidUsd': ?after.singlePaidUsd,
          // جلسة حضورية (الفيديو = بلا الحقل، زي الجلسات القديمة)
          if (after.inPerson) 'mode': 'inPerson',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return;
      }
      await col.doc(_sid(after.start)).update({
        'completedAt': after.completedAt == null ? null : Timestamp.fromDate(after.completedAt!),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      // بيتزامن لما يرجع الاتصال
    }
  }

  Future<void> _pushSummary(SessionBooking b, SessionSummary s) async {
    if (!isTherapist) return; // الملخّص بيكتبه الأخصائي
    final id = _idFor(b.childName);
    if (id == null) return;
    try {
      await _b(id).collection('sessions').doc(_sid(b.start)).update({
        'summary': {
          'moods': s.moods,
          'summary': s.summary,
          'goals': [for (final g in s.goals) {'t': g.$1, 'v': g.$2}],
          'homework': s.homework,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await Inbox.send(
        toUid: id.split('_').first,
        bookingId: id,
        type: NoticeType.session,
        title: 'ملخّص الجلسة جاهز',
        body: 'كتبت ${_therapistOf[b.childName]?.name ?? 'الأخصائية'} ملخّص جلسة ${b.childName.split(' ').first}.',
      );
    } on FirebaseException {
      // بيتزامن لما يرجع الاتصال
    }
  }

  static SessionBooking? _sessionFrom(String child, Therapist t, Map<String, dynamic> d) {
    final start = (d['start'] as Timestamp?)?.toDate();
    if (start == null) return null;
    return SessionBooking(
      childName: child,
      therapist: t,
      start: start,
      minutes: (d['minutes'] as num?)?.toInt() ?? t.carePlan.sessionMinutes,
      note: d['note'] as String? ?? '',
      remind: d['remind'] as bool? ?? true,
      completedAt: (d['completedAt'] as Timestamp?)?.toDate(),
      singlePaidUsd: (d['singlePaidUsd'] as num?)?.toInt(),
      inPerson: d['mode'] == 'inPerson',
    );
  }

  static SessionSummary _summaryFrom(Map<String, dynamic> d) => SessionSummary(
        moods: [for (final m in (d['moods'] as List? ?? const [])) '$m'],
        summary: d['summary'] as String? ?? '',
        goals: [
          for (final g in (d['goals'] as List? ?? const []))
            if (g is Map) ('${g['t']}', (g['v'] as num?)?.toDouble() ?? 0),
        ],
        homework: [for (final h in (d['homework'] as List? ?? const [])) '$h'],
      );

  // ===== التقارير الأسبوعية =====

  Future<void> _pushReport(WeeklyReport r) async {
    if (!isTherapist) return;
    final id = _idFor(r.child);
    if (id == null) return;
    List<Map<String, Object>> pairs(List<(String, Object)> l) => [for (final p in l) {'k': p.$1, 'v': p.$2}];
    try {
      await _b(id).collection('reports').add({
        'child': r.child,
        'period': r.period,
        'status': r.status,
        'summary': r.summary,
        'therapist': r.therapist,
        'highlights': r.highlights,
        'atHome': r.atHome,
        'metrics': pairs(r.metrics),
        'lessonsDone': r.lessonsDone,
        'activeDays': r.activeDays,
        'moodLogs': r.moodLogs,
        'therapistView': r.therapistView,
        'goals': pairs(r.goals),
        'moods': pairs(r.moods),
        'sentAt': FieldValue.serverTimestamp(),
      });
      await Inbox.send(
        toUid: id.split('_').first,
        bookingId: id,
        type: NoticeType.report,
        title: 'تقرير أسبوعي جديد',
        body: 'شارك${r.therapist.isEmpty ? '' : 'ت ${r.therapist}'} تقرير ${r.period}.',
      );
    } on FirebaseException {
      // بيتزامن لما يرجع الاتصال
    }
  }

  static WeeklyReport _reportFrom(Map<String, dynamic> d) {
    List<String> strs(Object? v) => [for (final x in (v as List? ?? const [])) '$x'];
    List<(String, T)> pairs<T>(Object? v, T Function(Object?) conv) => [
          for (final x in (v as List? ?? const []))
            if (x is Map) ('${x['k']}', conv(x['v'])),
        ];
    int n(Object? v) => (v as num?)?.toInt() ?? 0;
    return WeeklyReport(
      child: d['child'] as String? ?? '',
      period: d['period'] as String? ?? '',
      status: d['status'] as String? ?? '',
      summary: d['summary'] as String? ?? '',
      therapist: d['therapist'] as String? ?? '',
      highlights: strs(d['highlights']),
      atHome: strs(d['atHome']),
      metrics: pairs<String>(d['metrics'], (v) => '$v'),
      lessonsDone: n(d['lessonsDone']),
      activeDays: n(d['activeDays']),
      moodLogs: n(d['moodLogs']),
      therapistView: d['therapistView'] as String? ?? '',
      goals: pairs<double>(d['goals'], (v) => (v as num?)?.toDouble() ?? 0),
      moods: pairs<int>(d['moods'], (v) => (v as num?)?.toInt() ?? 0),
    );
  }
}
