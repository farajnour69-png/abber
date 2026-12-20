import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../screens/child_switcher_sheet.dart';
import 'photo_storage.dart';

// ===================================================================
// أطفال الحساب بـ Firestore: users/{uid}/children/{childId}
// childId ثابت (مش الاسم)، فتغيير الاسم ما بيغيّر المستند.
// Firestore بيحفظ نسخة على الجهاز: الإضافة والتعديل بيشتغلوا بدون إنترنت
// وبيتزامنوا لحالهم لما يرجع.
// ===================================================================

abstract class ChildrenStore {
  Future<List<ChildProfile>> load();
  /// [isNew] = طفل جديد (بينكتب createdAt مرة وحدة)
  Future<void> save(ChildProfile child, {bool isNew = false});
  Future<void> delete(String childId);
}

/// مخزن الحساب الحالي. null = بالذاكرة بس (حساب الديمو، الاختبارات، أو ما في حساب)
ChildrenStore? childrenStore;

/// آخر خطأ بالحفظ (للعرض لو بدنا). null = تمام
final childrenSyncError = ValueNotifier<String?>(null);

final _rand = Random.secure();

/// معرّف جديد للطفل (20 حرف زي معرّفات Firestore)
String newChildId() {
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  return List.generate(20, (_) => chars[_rand.nextInt(chars.length)]).join();
}

class FirestoreChildrenStore implements ChildrenStore {
  FirestoreChildrenStore(this.uid, [FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('users').doc(uid).collection('children');

  @override
  Future<List<ChildProfile>> load() async {
    // بنرتّب هون مش بالاستعلام (orderBy بيخبّي أي مستند ناقصه createdAt)
    final snap = await _col.get();
    final docs = [...snap.docs]..sort((a, b) {
        final x = a.data()['createdAt'], y = b.data()['createdAt'];
        if (x is Timestamp && y is Timestamp) return x.compareTo(y);
        return x is Timestamp ? -1 : (y is Timestamp ? 1 : 0);
      });
    return [for (final d in docs) ChildProfile.fromMap(d.id, d.data())];
  }

  @override
  Future<void> save(ChildProfile child, {bool isNew = false}) async {
    // صورة جديدة من الجهاز ← بترفع لـ Supabase أول ({uid}/children/{childId}.jpg)،
    // وبالمستند بس المسار. إذا ما انرفعت (بدون إنترنت) بتضل عالجهاز لحد الحفظ الجاي.
    var photoFailed = false;
    if (isLocalPhoto(child.photo)) {
      final stored = await uploadPhoto(child.photo!, childPhotoPath(uid, child.id));
      if (stored != null) {
        child = child.copyWith(photo: stored);
        _replaceInMemory(child);
      } else {
        photoFailed = true;
      }
    }
    final map = child.toMap();
    // لسا ما انرفعت: ما بنمسح الصورة اللي قبلها
    if (isLocalPhoto(child.photo)) {
      map
        ..remove('photo')
        ..remove('photoPath');
    }
    await _col.doc(child.id).set({
      ...map,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    // باقي البيانات انحفظت، بس الصورة لأ ← رسالة واضحة (مش كأنه نجح)
    if (photoFailed) throw const PhotoUploadFailed();
  }

  /// الطفل بالذاكرة صار صورته على Supabase (بدل مسار الملف)
  void _replaceInMemory(ChildProfile child) {
    final i = demoChildren.indexWhere((c) => c.id == child.id);
    if (i < 0) return;
    demoChildren[i] = demoChildren[i].copyWith(photo: child.photo);
    childrenChanged.value++;
  }

  @override
  Future<void> delete(String childId) async {
    // تقدّمه ومشاعره (Firestore ما بيحذف المجموعات الفرعية لحاله)
    await _col.doc(childId).collection('data').doc('progress').delete();
    await _col.doc(childId).delete();
    await deletePhoto(childPhotoPath(uid, childId));
  }
}

/// الصورة ما انرفعت على Supabase (باقي البيانات انحفظت)
class PhotoUploadFailed implements Exception {
  const PhotoUploadFailed();
}

/// بيبيّن رسالة الخطأ (حتى لو نفس الرسالة مرتين ورا بعض)
void reportSyncError(String message) {
  childrenSyncError.value = null;
  childrenSyncError.value = message;
}

/// حفظ بالخلفية (ما بنستنى السيرفر عشان الواجهة ما توقف بدون إنترنت)
void syncChild(ChildProfile child, {bool isNew = false}) {
  final store = childrenStore;
  if (store == null || child.id.isEmpty) return;
  store.save(child, isNew: isNew).then((_) => childrenSyncError.value = null).catchError((Object e) {
    reportSyncError(e is PhotoUploadFailed
        ? 'تعذّر رفع صورة ${child.firstName}، وحُفظ ملفه بدونها. تأكد من الاتصال، ثم عدّل الملف واختر الصورة من جديد.'
        : 'تعذّر حفظ بيانات ${child.firstName}. سنحاول مرة أخرى عند عودة الاتصال.');
  });
}

void syncChildDeleted(String childId) {
  final store = childrenStore;
  if (store == null || childId.isEmpty) return;
  store.delete(childId).catchError((Object e) {
    reportSyncError('تعذّر حذف الطفل من الحساب. حاول مرة أخرى.');
  });
}
