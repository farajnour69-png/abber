import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';

// ===================================================================
// الإشعارات على خطة Spark (بلا Cloud Functions ولا أي مفتاح سيرفر بالتطبيق):
//
// 1) صندوق إشعارات بـ Firestore: users/{uid}/inbox/{id}
//    جوال المرسل بيكتب إشعار بصندوق المستقبل (القواعد: بس إذا في حجز بينهم،
//    أنواع وحقول محددة، نص محدود، والمرسل ما بيعدّل ولا بيحذف).
//    جوال المستقبل بيسمع على صندوقه ← إشعار محلي على الشاشة ← بيعلّمه مقروء.
// 2) فحص دوري على الأندرويد (WorkManager كل ~15 دقيقة): نفس الفحص والتطبيق مسكّر.
// 3) تذكيرات محلية مجدولة (قبل الجلسة بنص ساعة) على الجوال نفسه.
// ===================================================================

/// أنواع الإشعارات (نفس القائمة بقواعد Firestore)
abstract final class NoticeType {
  // من ولي الأمر للأخصائي
  static const bookingRequest = 'booking_request';
  static const paymentSent = 'payment_sent';
  // من الأخصائي لولي الأمر
  static const bookingApproved = 'booking_approved';
  static const bookingDeclined = 'booking_declined';
  static const paymentConfirmed = 'payment_confirmed';
  static const paymentMissing = 'payment_missing';
  static const report = 'report';
  static const session = 'session';
  // الطرفين
  static const message = 'message';
}

const maxNoticeTitle = 80;
const maxNoticeBody = 300;

final _local = FlutterLocalNotificationsPlugin();
bool _localReady = false;

const _channel = AndroidNotificationDetails(
  'abber_main',
  'إشعارات عبّر',
  channelDescription: 'الحجوزات والدفعات والرسائل وتذكيرات الجلسات',
  importance: Importance.high,
  priority: Priority.high,
);
const _details = NotificationDetails(android: _channel, iOS: DarwinNotificationDetails());

bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS) && !Platform.environment.containsKey('FLUTTER_TEST');

/// تجهيز الإشعارات المحلية (مرة وحدة)
Future<void> initLocalNotifications({bool askPermission = false}) async {
  if (!_supported) return;
  if (!_localReady) {
    tzdata.initializeTimeZones();
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
            requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ),
    );
    _localReady = true;
  }
  if (askPermission) {
    await _local
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _local
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }
}

Future<void> _showLocal(int id, String title, String body) async {
  if (!_supported) return;
  await initLocalNotifications();
  await _local.show(id: id, title: title, body: body, notificationDetails: _details);
}

int _idFor(String key) => key.hashCode & 0x7fffffff;

/// 3) تذكير محلي قبل الجلسة بنص ساعة (بيشتغل والتطبيق مسكّر وبدون إنترنت)
Future<void> scheduleSessionReminder({required DateTime start, required String child, required String therapist}) async {
  if (!_supported) return;
  final at = start.subtract(const Duration(minutes: 30));
  if (!at.isAfter(DateTime.now())) return;
  await initLocalNotifications();
  await _local.zonedSchedule(
    id: _idFor('session|$child|${start.toIso8601String()}'),
    scheduledDate: tz.TZDateTime.from(at, tz.UTC),
    notificationDetails: _details,
    // مش لازم دقة بالثانية، وهيك ما بنحتاج إذن "منبّهات دقيقة"
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    title: 'جلسة ${child.split(' ').first} بعد 30 دقيقة',
    body: 'مع $therapist. جهّز مكانًا هادئًا والكاميرا.',
  );
}

Future<void> cancelSessionReminder({required DateTime start, required String child}) async {
  if (!_supported) return;
  await _local.cancel(id: _idFor('session|$child|${start.toIso8601String()}'));
}

// ===== 1) صندوق الإشعارات =====

/// إشعار جديد وصل (الشاشات بتضيفه لقائمة الإشعارات)
void Function(String type, String title, String body)? onInboxNotice;

class Inbox {
  Inbox._(this.uid);
  final String uid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  static Inbox? _current;

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> _box(String uid) =>
      _db.collection('users').doc(uid).collection('inbox');

  /// بيبلّش يسمع على صندوق هالحساب (ولي أمر أو أخصائي)
  static Future<void> start(String uid) async {
    stop();
    final s = Inbox._(uid);
    _current = s;
    await initLocalNotifications(askPermission: true);
    await registerInboxWorker();
    s._sub = _box(uid).where('read', isEqualTo: false).snapshots().listen((snap) {
      for (final ch in snap.docChanges) {
        if (ch.type != DocumentChangeType.added) continue;
        _deliver(ch.doc);
      }
    }, onError: (_) {});
  }

  static void stop() {
    _current?._sub?.cancel();
    _current = null;
  }

  /// بيعرض الإشعار وبيعلّمه مقروء (عشان الفحص الدوري ما يعرضه مرة تانية)
  static Future<void> _deliver(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final d = doc.data();
    if (d == null) return;
    final title = d['title'] as String? ?? '';
    final body = d['body'] as String? ?? '';
    await _showLocal(_idFor(doc.id), title, body);
    onInboxNotice?.call(d['type'] as String? ?? '', title, body);
    try {
      await doc.reference.update({'read': true});
    } on FirebaseException {
      // بيضل غير مقروء ← بيرجع يوصل بالمرة الجاية
    }
  }

  /// بيبعت إشعار لصندوق الطرف التاني بالحجز. أي خطأ ما بيوقف العملية الأصلية.
  static Future<void> send({
    required String toUid,
    required String bookingId,
    required String type,
    required String title,
    required String body,
  }) async {
    final from = FirebaseAuth.instance.currentUser?.uid;
    if (from == null || toUid.isEmpty || toUid == from) return;
    try {
      await _box(toUid).add({
        'type': type,
        'from': from,
        'bookingId': bookingId,
        'title': title.length > maxNoticeTitle ? title.substring(0, maxNoticeTitle) : title,
        'body': body.length > maxNoticeBody ? body.substring(0, maxNoticeBody) : body,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });
    } on FirebaseException {
      // ما في إنترنت / القواعد رفضت: الحجز نفسه انحفظ، والإشعار بس اللي ما وصل
    }
  }
}

// ===== 2) الفحص الدوري (Android WorkManager) =====

const _workerName = 'abber-inbox-check';

Future<void> registerInboxWorker() async {
  if (!_supported || !Platform.isAndroid) return;
  await Workmanager().initialize(inboxWorkerDispatcher);
  await Workmanager().registerPeriodicTask(
    _workerName,
    _workerName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

Future<void> cancelInboxWorker() async {
  if (!_supported || !Platform.isAndroid) return;
  await Workmanager().cancelByUniqueName(_workerName);
}

/// بيشتغل بالخلفية والتطبيق مسكّر: بيقرأ الإشعارات غير المقروءة وبيعرضها
@pragma('vm:entry-point')
void inboxWorkerDispatcher() {
  Workmanager().executeTask((task, _) async {
    try {
      await Firebase.initializeApp();
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return true;
      final snap = await Inbox._box(user.uid).where('read', isEqualTo: false).limit(20).get();
      for (final doc in snap.docs) {
        await Inbox._deliver(doc);
      }
    } catch (_) {
      // المرة الجاية
    }
    return true;
  });
}
