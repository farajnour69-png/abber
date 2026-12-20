import 'package:cloud_firestore/cloud_firestore.dart';

import '../screens/link_therapist_screens.dart';
import 'firestore_sync.dart' show bookingSync;
import 'inbox.dart';

// ===================================================================
// محادثة ولي الأمر مع الأخصائي (غير محادثة الطفل):
//   bookings/{id}/familyChat/{mid}  {from: guardian|therapist, text, time}
// بعد تأكيد الدفع بس (القواعد). ما في تعديل ولا حذف. كل رسالة بتوصل كإشعار.
// الديمو والاختبارات: المحادثة بتضل بالذاكرة (ما بتمر من هون).
// ===================================================================

class FamilyMsg {
  const FamilyMsg({required this.fromTherapist, required this.text, required this.time});
  final bool fromTherapist;
  final String text;
  final DateTime time;
}

const familyChatMax = 1000;

CollectionReference<Map<String, dynamic>> _col(String bookingId) =>
    FirebaseFirestore.instance.collection('bookings').doc(bookingId).collection('familyChat');

/// معرّف الحجز المدفوع لمحادثة حقيقية (null = ديمو / ما في حجز مدفوع)
String? familyBookingWith({String? therapistName, String? childName}) {
  if (bookingSync == null) return null;
  for (final r in linkRequests.value.values) {
    if (r.status != LinkStatus.linked || r.id.isEmpty) continue;
    if (childName != null && r.child.name == childName) return r.id;
    if (therapistName != null && r.therapist.name == therapistName) return r.id;
  }
  return null;
}

Stream<List<FamilyMsg>> watchFamilyChat(String bookingId) =>
    _col(bookingId).orderBy('time').limitToLast(300).snapshots().map((q) => [
          for (final d in q.docs)
            FamilyMsg(
              fromTherapist: d.data()['from'] == 'therapist',
              text: d.data()['text'] as String? ?? '',
              time: (d.data()['time'] as Timestamp?)?.toDate() ?? DateTime.now(),
            ),
        ]);

/// بيبعت رسالة + إشعار للطرف التاني
Future<void> sendFamilyMessage(String bookingId, String text, {required bool fromTherapist}) async {
  final t = text.length > familyChatMax ? text.substring(0, familyChatMax) : text;
  try {
    await _col(bookingId).add({
      'from': fromTherapist ? 'therapist' : 'guardian',
      'text': t,
      'time': FieldValue.serverTimestamp(),
    });
    final r = linkRequests.value.values.where((x) => x.id == bookingId).firstOrNull;
    if (r == null) return;
    await Inbox.send(
      toUid: fromTherapist ? bookingId.split('_').first : r.therapist.uid,
      bookingId: bookingId,
      type: NoticeType.message,
      title: fromTherapist ? 'رسالة من ${r.therapist.name}' : 'رسالة من وليّ أمر ${r.child.firstName}',
      body: t.length > 300 ? t.substring(0, 300) : t,
    );
  } on FirebaseException {
    // بدون إنترنت: Firestore بيبعتها لما يرجع الاتصال
  }
}
