import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/helper_chat.dart';
import '../screens/child_switcher_sheet.dart' show ChildProfile;
import 'photo_storage.dart' show photoStorageReady;

// ===================================================================
// ملاحظات الفيديو (زي فيديو نوت الواتس) على Supabase Storage
//
// - bucket "notes" خاص. المسار: {bookingId}/{senderUid}-{ms}.mp4
// - مين بيشوف: ولي الأمر والأخصائي تبع الحجز بس. الصلاحية بجدول
//   video_note_access (booking_id, guardian_uid, therapist_uid) — ولي الأمر
//   بيضيف الصف لما يوافق، وبيمسحه لما يطفّي (شوف supabase/storage_policies.sql).
// - Firestore بيخزّن المسار بس بالرسالة (video, secs). القواعد بتمنع رسالة
//   فيديو إذا الحجز ما فيه allowVideoNotes.
// - بعد 24 ساعة الملاحظة بتختفي، والفيديو بينحذف من التطبيق (المرسل أو ولي
//   الأمر) أول ما حدا يفتح المحادثة. ما في Cloud Functions على الخطة المجانية.
// - الدخول من Firebase بس، بلا أي مفتاح سيرفر بالتطبيق.
// ===================================================================

const notesBucket = 'notes';

/// أقصى طول لملاحظة الفيديو
const videoNoteMaxSecs = 30;

/// فيديو على هالجوال لسا ما انرفع (الديمو، أو بدون حجز مدفوع)
const localVideoPrefix = 'file:';

bool isLocalVideo(String video) => video.startsWith(localVideoPrefix);

SupabaseClient? get _client => photoStorageReady ? Supabase.instance.client : null;

String? get _uid {
  final u = FirebaseAuth.instance.currentUser;
  return u == null || u.isAnonymous ? null : u.uid;
}

/// بيرفع الفيديو ← المسار على Supabase، أو null (بدون إنترنت / ما في صلاحية)
Future<String?> uploadVideoNote(String localPath, String bookingId) async {
  final client = _client;
  final uid = _uid;
  if (client == null || uid == null) return null;
  final ext = localPath.toLowerCase().endsWith('.mov') ? 'mov' : 'mp4';
  final path = '$bookingId/$uid-${DateTime.now().millisecondsSinceEpoch}.$ext';
  try {
    final bytes = await File(localPath).readAsBytes();
    await client.storage.from(notesBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: ext == 'mov' ? 'video/quicktime' : 'video/mp4'),
        );
    debugPrint('[video-note] uploaded $path (${bytes.length} bytes)');
    return path;
  } catch (e) {
    debugPrint('[video-note] upload FAILED $path: $e');
    return null;
  }
}

final _signed = <String, (String, DateTime)>{};

/// رابط تشغيل: ملف محلي أو رابط موقّع لساعة
Future<Uri?> videoNoteUri(String video) async {
  if (isLocalVideo(video)) return Uri.file(video.substring(localVideoPrefix.length));
  final client = _client;
  if (client == null) return null;
  final cached = _signed[video];
  if (cached != null && DateTime.now().isBefore(cached.$2)) return Uri.parse(cached.$1);
  try {
    final url = await client.storage.from(notesBucket).createSignedUrl(video, 3600);
    _signed[video] = (url, DateTime.now().add(const Duration(minutes: 55)));
    return Uri.parse(url);
  } catch (_) {
    return null; // انحذف (خلص عمره) أو ولي الأمر شال الصلاحية
  }
}

/// ولي الأمر شغّل/طفّى ملاحظات الفيديو لحجز.
/// الإطفاء: بيمسح كل فيديوهات الحجز وبعدين بيشيل صلاحية الأخصائي.
Future<void> setVideoNoteAccess({
  required String bookingId,
  required String guardianUid,
  required String therapistUid,
  required bool on,
}) async {
  final client = _client;
  if (client == null || _uid != guardianUid) return;
  final table = client.from('video_note_access');
  try {
    if (on) {
      await table.upsert({'booking_id': bookingId, 'guardian_uid': guardianUid, 'therapist_uid': therapistUid});
    } else {
      final files = await client.storage.from(notesBucket).list(path: bookingId);
      final paths = [for (final f in files) if (f.id != null) '$bookingId/${f.name}'];
      if (paths.isNotEmpty) await client.storage.from(notesBucket).remove(paths);
      await table.delete().eq('booking_id', bookingId);
    }
  } catch (e) {
    debugPrint('[video-note] access ${on ? 'grant' : 'revoke'} FAILED $bookingId: $e');
  }
}

/// فيديوهات خلص عمرها (24 ساعة) بنحذفها مرة وحدة. ولي الأمر بيقدر يحذف أي
/// فيديو بالحجز، والأخصائي فيديوهاته بس (قواعد Supabase).
final _cleaned = <String>{};

Future<void> deleteExpiredVideoNotes(String bookingId, List<ChatMsg> msgs, {required bool isGuardian}) async {
  final client = _client;
  final uid = _uid;
  if (client == null || uid == null) return;
  final cutoff = DateTime.now().subtract(noteLifetime);
  final paths = [
    for (final m in msgs)
      if (m.video case final v?)
        if (!isLocalVideo(v) && m.time.isBefore(cutoff) && !_cleaned.contains(v) &&
            v.startsWith('$bookingId/') && (isGuardian || v.startsWith('$bookingId/$uid-')))
          v,
  ];
  if (paths.isEmpty) return;
  _cleaned.addAll(paths);
  try {
    await client.storage.from(notesBucket).remove(paths);
  } catch (_) {
    // بنعيد المحاولة المرة الجاية
    _cleaned.removeAll(paths);
  }
}

/// الطفل بيبعت ملاحظة فيديو (من حصّة الـ 3 كل 24 ساعة).
/// false = خلصت الملاحظات، أو ما انرفع الفيديو (ما بتنحسب).
Future<bool> sendChildVideoNote(ChildProfile child, String localPath, int secs) async {
  if (childNotesLeft(child) == 0) return false;
  final video = await _store(child, localPath);
  if (video == null) return false;
  return sendChildMessage(child, 'ملاحظة فيديو', video: video, secs: secs);
}

/// الأخصائي بيبعت ملاحظة فيديو (بلا حد)
Future<bool> sendTherapistVideoNote(ChildProfile child, String localPath, int secs) async {
  final video = await _store(child, localPath);
  if (video == null) return false;
  sendTherapistMessage(child, 'ملاحظة فيديو', video: video, secs: secs);
  return true;
}

/// حجز مدفوع ← بيرفع لـ Supabase. بلا حجز (الديمو) ← بيضل على الجهاز.
Future<String?> _store(ChildProfile child, String localPath) async {
  final booking = videoNoteBookingOf?.call(child.name);
  if (booking == null) return '$localVideoPrefix$localPath';
  return uploadVideoNote(localPath, booking);
}
