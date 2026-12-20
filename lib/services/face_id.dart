import 'dart:io';

import 'package:face_verification/face_verification.dart';

// ===================================================================
// التعرّف على وجه الطفل (دخول وضع الطفل)
// كله على الجهاز: كشف الوجه (Google ML Kit) + بصمة الوجه (نموذج FaceNet
// TFLite) + قاعدة بيانات محلية. ولا صورة ولا بصمة بتطلع من الجهاز.
// الصور اللي بنلقطها للفحص بتنمسح فورًا.
// ===================================================================

abstract class FaceIdEngine {
  /// بيسجّل وجه الطفل من كم صورة (بيمسح أي تسجيل قديم إله).
  /// بيرجّع عدد الصور اللي انلقط فيها وجه (0 = ما انسجّل).
  Future<int> register(String child, List<String> imagePaths);

  /// الوجه بالصورة هو وجه هالطفل؟
  Future<bool> matches(String child, String imagePath);

  /// مين من [children] (أطفال هالحساب) صاحب الوجه؟ null = ولا واحد.
  /// [preferred] = الطفل المتوقّع (بالـ Demo هو اللي بيرجع)
  Future<String?> identify(String imagePath, List<String> children, {String? preferred});

  /// بيمسح وجه الطفل (حذف الطفل، إعادة التسجيل، حذف الحساب)
  Future<void> forget(String child);

  Future<void> forgetAll();
}

/// المحرّك الحالي (بالاختبارات بنحط DemoFaceIdEngine)
FaceIdEngine faceId = MlFaceIdEngine();

/// نسبة التشابه المطلوبة (0..1). أعلى = أدق بس بيرفض أكتر.
const faceMatchThreshold = 0.70;

class MlFaceIdEngine implements FaceIdEngine {
  bool _ready = false;

  Future<FaceVerification> _engine() async {
    final f = FaceVerification.instance;
    if (!_ready) {
      await f.init();
      _ready = true;
    }
    return f;
  }

  @override
  Future<int> register(String child, List<String> imagePaths) async {
    final f = await _engine();
    await forget(child);
    var ok = 0;
    for (var i = 0; i < imagePaths.length; i++) {
      try {
        await f.registerFromImagePath(id: child, imageId: '$child#$i', imagePath: imagePaths[i]);
        ok++;
      } catch (_) {
        // ما في وجه واضح بهالصورة
      } finally {
        _delete(imagePaths[i]);
      }
    }
    return ok;
  }

  @override
  Future<bool> matches(String child, String imagePath) async {
    try {
      final f = await _engine();
      final id = await f.verifyFromImagePath(imagePath: imagePath, threshold: faceMatchThreshold);
      return id == child;
    } catch (_) {
      return false;
    } finally {
      _delete(imagePath);
    }
  }

  @override
  Future<String?> identify(String imagePath, List<String> children, {String? preferred}) async {
    try {
      final f = await _engine();
      final id = await f.verifyFromImagePath(imagePath: imagePath, threshold: faceMatchThreshold);
      // بس أطفال هالحساب (لو في بصمات قديمة لحساب تاني على نفس الجهاز)
      return children.contains(id) ? id : null;
    } catch (_) {
      return null;
    } finally {
      _delete(imagePath);
    }
  }

  @override
  Future<void> forget(String child) async {
    final f = await _engine();
    for (final u in await f.listRegisteredAsync()) {
      if (u.id == child) await f.deleteFaceRecord(u.id, u.imageId);
    }
  }

  @override
  Future<void> forgetAll() async {
    final f = await _engine();
    for (final u in await f.listRegisteredAsync()) {
      await f.deleteFaceRecord(u.id, u.imageId);
    }
  }

  void _delete(String path) {
    try {
      File(path).deleteSync();
    } catch (_) {}
  }
}

/// للاختبارات: بيقبل أي وجه لطفل متسجّل
class DemoFaceIdEngine implements FaceIdEngine {
  final registered = <String>{};

  @override
  Future<int> register(String child, List<String> imagePaths) async {
    registered.add(child);
    return imagePaths.length;
  }

  @override
  Future<bool> matches(String child, String imagePath) async => true;

  @override
  Future<String?> identify(String imagePath, List<String> children, {String? preferred}) async =>
      preferred != null && children.contains(preferred) ? preferred : (children.isEmpty ? null : children.first);

  @override
  Future<void> forget(String child) async => registered.remove(child);

  @override
  Future<void> forgetAll() async => registered.clear();
}
