import 'package:flutter/foundation.dart';

import '../demo.dart';
import 'child_progress.dart';

// ===================================================================
// إشعارات ولي الأمر (تجريبي بالذاكرة)
// TODO: Firestore + FCM (إشعارات حقيقية على الجهاز)
// ===================================================================

enum NoticeKind { welcome, link, plan, session, camera, feelings, report }

class AppNotice {
  AppNotice({
    required this.kind,
    required this.title,
    required this.body,
    required this.time,
    this.childName,
    this.read = false,
  });

  final NoticeKind kind;
  final String title, body;
  final DateTime time;
  final String? childName;
  bool read;
}

/// تفعيل الإشعارات (من Settings). TODO: إشعارات الجهاز (FCM)
final notificationsEnabled = ValueNotifier<bool>(true);

final notices = ValueNotifier<List<AppNotice>>(_initial());

int get unreadNotices => notices.value.where((n) => !n.read).length;

/// إشعار جديد (الأحدث فوق)
void notify(NoticeKind kind, String title, String body, {String? childName}) {
  notices.value = [
    AppNotice(
        kind: kind,
        title: title,
        body: body,
        time: childModeClock(),
        childName: childName),
    ...notices.value,
  ];
}

void markRead(AppNotice n) {
  n.read = true;
  notices.value = [...notices.value];
}

void markAllRead() {
  for (final n in notices.value) {
    n.read = true;
  }
  notices.value = [...notices.value];
}

void resetNotifications() {
  notices.value = _initial();
  notificationsEnabled.value = true;
}

List<AppNotice> _initial() {
  final now = childModeClock();
  final welcome = AppNotice(
    kind: NoticeKind.welcome,
    title: 'أهلاً بك في عَبِّر 👋',
    body: 'ابدأ بإضافة طفلك، ثم جهّز وضع الطفل وتواصل مع أخصائي.',
    time: now,
  );
  if (!demoMode) return [welcome];
  return [
    AppNotice(
      kind: NoticeKind.camera,
      title: 'طلب جلسة فيديو',
      body: 'تودّ د. ملك المسلاتي إجراء جلسة فيديو قصيرة مع آدم غداً الساعة 4:00 مساءً.',
      time: now.subtract(const Duration(hours: 1)),
      childName: 'آدم حسن',
    ),
    AppNotice(
      kind: NoticeKind.report,
      title: 'تقرير أسبوعي جديد',
      body: 'تقرير التقدّم الأسبوعي لآدم من د. ملك جاهز.',
      time: now.subtract(const Duration(days: 1)),
      childName: 'آدم حسن',
    ),
    welcome..read = true,
  ];
}
