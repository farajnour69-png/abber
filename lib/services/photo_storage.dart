import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ===================================================================
// الصور (ولي الأمر، الأطفال، الأخصائي) على Supabase Storage
//
// - الدخول من Firebase بس: Supabase بيقبل توكن Firebase (accessToken)،
//   بلا Supabase Auth. الحساب المجهول ما بيرفع ولا بيشوف (قواعد Supabase).
// - bucket "avatars" خاص. المسار بيبلّش بـ uid تبع Firebase:
//     {uid}/profile.jpg               ولي الأمر أو الأخصائي
//     {uid}/children/{childId}.jpg    الطفل (uid تبع ولي الأمر)
// - Firestore بيخزّن المسار بس (photoPath). للعرض: رابط موقّع لساعة،
//   محفوظ بالذاكرة. ما في روابط عامة.
// - بالتطبيق الصورة بتنكتب "sb:{المسار}". الصور القديمة (data:) بتضل تنعرض.
//
// المفتاح هون "publishable" (عام وآمن بالتطبيق). ما في أي secret / service_role.
// ===================================================================

const _supabaseUrl = 'https://qwxkjmhoticuliicvoja.supabase.co';
const _publishableKey = 'sb_publishable_MqOamRLFlGTEMOXukVj1tQ_qJvjOOD9';
const _bucket = 'avatars';

/// بادئة الصورة المخزّنة على Supabase بالتطبيق
const storagePrefix = 'sb:';

bool _ready = false;

/// مرة وحدة بعد Firebase (بالاختبارات ما في Supabase)
Future<void> initPhotoStorage() async {
  if (_ready || Platform.environment.containsKey('FLUTTER_TEST')) return;
  try {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _publishableKey,
      accessToken: () async => await FirebaseAuth.instance.currentUser?.getIdToken(),
    );
    _ready = true;
  } catch (_) {
    // بدون Supabase: الصور الجديدة بتضل على الجهاز لحد المرة الجاية
  }
}

bool get photoStorageReady => _ready;

String profilePhotoPath(String uid) => '$uid/profile.jpg';
String childPhotoPath(String uid, String childId) => '$uid/children/$childId.jpg';

/// صورة على Supabase؟ ("sb:...")
bool isStoragePhoto(String? photo) => photo != null && photo.startsWith(storagePrefix);

/// مسار الصورة على Supabase (بدون البادئة)، أو null
String? storagePathOf(String? photo) => isStoragePhoto(photo) ? photo!.substring(storagePrefix.length) : null;

/// صورة اختارها المستخدم ولسا ما انرفعت (ملف على هالجوال)
bool isLocalPhoto(String? photo) =>
    photo != null && !photo.startsWith('assets/') && !photo.startsWith('data:') && !isStoragePhoto(photo);

String _contentType(String path) {
  final p = path.toLowerCase();
  if (p.endsWith('.png')) return 'image/png';
  if (p.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}

/// بيرفع صورة (مصغّرة) من الجهاز للمسار (upsert) ← "sb:{المسار}".
/// null = ما انرفعت (بدون إنترنت / Supabase مش جاهز / الحساب مجهول).
Future<String?> uploadPhoto(String localPath, String storagePath) async {
  if (!_ready) {
    debugPrint('[photo] skipped $storagePath: Supabase not initialized');
    return null;
  }
  final user = FirebaseAuth.instance.currentUser;
  if (user == null || user.isAnonymous) {
    debugPrint('[photo] skipped $storagePath: no signed-in Firebase user');
    return null;
  }
  try {
    final bytes = await File(localPath).readAsBytes();
    await Supabase.instance.client.storage.from(_bucket).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: _contentType(localPath)),
        );
    // نفس المسار بصورة جديدة: الرابط والصورة القديمة بالذاكرة ما عادوا صالحين
    _signed.remove(storagePath);
    PaintingBinding.instance.imageCache.evict(StoragePhotoImage(storagePath));
    debugPrint('[photo] uploaded $_bucket/$storagePath (${bytes.length} bytes)');
    return '$storagePrefix$storagePath';
  } catch (e) {
    // بالـ log عشان نعرف السبب (توكن، 403 من القواعد، حجم، إنترنت)
    debugPrint('[photo] upload FAILED $_bucket/$storagePath: $e');
    return null;
  }
}

// ===== مرفقات طلبات الدعم: bucket "support" (خاص) =====
// صاحب الطلب بيرفع ويقرأ ملفاته بس، والأدمن بيقرأ الكل (قواعد Supabase).
// المسار: {uid}/{requestId}.jpg — صورة وحدة بالطلب، لحد 2 ميغا.

const supportBucket = 'support';

/// الزر شغّال (الـ bucket جاهز بـ Supabase: خاص، 2 ميغا، jpeg/png/webp)
const supportAttachmentsEnabled = true;

const supportMaxBytes = 2 * 1024 * 1024;
const supportMaxSize = 1280.0;
const supportQuality = 80;

String supportAttachmentPath(String uid, String requestId) => '$uid/$requestId.jpg';

/// بيرفع لقطة الشاشة (مصغّرة) لطلب الدعم ← المسار، أو null إذا ما انرفعت
Future<String?> uploadSupportAttachment(String localPath, String uid, String requestId) async {
  if (!_ready || !supportAttachmentsEnabled) return null;
  final user = FirebaseAuth.instance.currentUser;
  if (user == null || user.isAnonymous || user.uid != uid) return null;
  try {
    final bytes = await File(localPath).readAsBytes();
    if (bytes.length > supportMaxBytes) return null;
    final path = supportAttachmentPath(uid, requestId);
    await Supabase.instance.client.storage.from(supportBucket).uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
        );
    debugPrint('[photo] uploaded $supportBucket/$path (${bytes.length} bytes)');
    return path;
  } catch (e) {
    debugPrint('[photo] upload FAILED $supportBucket/$requestId: $e');
    return null;
  }
}

/// رابط موقّع لمرفق طلب دعم (لوحة الإدارة أو صاحب الطلب)
Future<String?> supportAttachmentUrl(String path) async {
  if (!_ready) return null;
  try {
    return await Supabase.instance.client.storage.from(supportBucket).createSignedUrl(path, 3600);
  } catch (_) {
    return null;
  }
}

/// روابط موقّعة بالذاكرة (المسار ← الرابط وانتهاؤه)
final _signed = <String, (String, DateTime)>{};

Future<String?> signedPhotoUrl(String storagePath) async {
  if (!_ready) return null;
  final cached = _signed[storagePath];
  if (cached != null && DateTime.now().isBefore(cached.$2)) return cached.$1;
  try {
    final url = await Supabase.instance.client.storage.from(_bucket).createSignedUrl(storagePath, 3600);
    // قبل ما يخلص الرابط بخمس دقايق بنطلب واحد جديد
    _signed[storagePath] = (url, DateTime.now().add(const Duration(minutes: 55)));
    return url;
  } catch (_) {
    return null; // ما في صلاحية أو ما في صورة ← الحرف الأول
  }
}

/// حذف صورة وحدة (مثلاً لما ينحذف الطفل)
Future<void> deletePhoto(String storagePath) async {
  if (!_ready) return;
  try {
    await Supabase.instance.client.storage.from(_bucket).remove([storagePath]);
  } catch (_) {
    // ما في صورة أو بدون إنترنت
  }
  _signed.remove(storagePath);
}

/// حذف الحساب: كل ملفات {uid}/ (صورته وصور أطفاله) قبل ما ينحذف الحساب
Future<void> deleteUserPhotos(String uid) async {
  if (!_ready) return;
  final storage = Supabase.instance.client.storage.from(_bucket);
  try {
    final children = await storage.list(path: '$uid/children');
    final paths = [
      for (final f in children)
        if (f.id != null) '$uid/children/${f.name}',
      profilePhotoPath(uid),
    ];
    await storage.remove(paths);
  } catch (_) {
    // ما في ملفات أو بدون إنترنت
  }
  // مرفقات طلبات الدعم كمان (لو الـ bucket مفعّل)
  if (supportAttachmentsEnabled) {
    try {
      final support = Supabase.instance.client.storage.from(supportBucket);
      final files = await support.list(path: uid);
      final paths = [for (final f in files) if (f.id != null) '$uid/${f.name}'];
      if (paths.isNotEmpty) await support.remove(paths);
    } catch (_) {
      // ما في ملفات
    }
  }
  _signed.removeWhere((k, _) => k.startsWith('$uid/'));
}

/// صورة من Supabase (رابط موقّع). إذا ما في صلاحية أو فشل التحميل بترجع صورة
/// فاضية بدل خطأ، فبيبيّن لون الخلفية / الحرف الأول.
@immutable
class StoragePhotoImage extends ImageProvider<StoragePhotoImage> {
  const StoragePhotoImage(this.path);

  final String path;

  @override
  Future<StoragePhotoImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(StoragePhotoImage key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(_load(decode));

  Future<ImageInfo> _load(ImageDecoderCallback decode) async {
    try {
      final url = await signedPhotoUrl(path);
      if (url != null) {
        final client = HttpClient();
        try {
          final res = await (await client.getUrl(Uri.parse(url))).close();
          if (res.statusCode == 200) {
            final bytes = await consolidateHttpClientResponseBytes(res);
            final codec = await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
            return ImageInfo(image: (await codec.getNextFrame()).image);
          }
        } finally {
          client.close();
        }
      }
    } catch (_) {
      // بنرجّع صورة فاضية تحت
    }
    return ImageInfo(image: await _empty());
  }

  static Future<ui.Image> _empty() {
    final r = ui.PictureRecorder();
    ui.Canvas(r);
    return r.endRecording().toImage(1, 1);
  }

  @override
  bool operator ==(Object other) => other is StoragePhotoImage && other.path == path;

  @override
  int get hashCode => path.hashCode;
}
