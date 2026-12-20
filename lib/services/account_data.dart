import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'children_store.dart';
import 'firestore_sync.dart';
import 'child_mode_store.dart';
import 'photo_storage.dart';
import 'progress_sync.dart';
import 'face_id.dart';
import '../demo.dart';
import '../models/care_plan_data.dart';
import '../models/child_progress.dart';
import '../models/guardian_course.dart';
import '../models/guardian_profile.dart';
import '../models/helper_chat.dart';
import '../models/notifications.dart';
import '../screens/child_mode_setup_screens.dart';
import '../screens/child_mode/kid_tips.dart';
import '../screens/child_switcher_sheet.dart';
import '../screens/link_therapist_screens.dart';
import '../screens/main_shell.dart';
import '../screens/messages_screen.dart';
import '../widgets/photo.dart';

/// بيمسح بيانات الحساب اللي بالذاكرة (لما يطلع ولي الأمر، عشان الحساب الجاي
/// يبلّش من جديد). بوضع الـ Demo بيرجّع البيانات التجريبية.
// TODO: Firestore — بدل هيك بنحمّل بيانات الحساب اللي دخل
void resetAccountData() {
  demoChildren
    ..clear()
    ..addAll(demoMode ? sampleChildren : const []);
  currentChildIndex.value = 0;
  childrenChanged.value++;
  // الرمز السري: بالذاكرة بس (المحفوظ على الجهاز بيرجع للحساب الحقيقي بـ applyAccountMode،
  // وبينمسح من الجهاز بس لما ينحذف الحساب)
  forgetGuardianPinInMemory();
  childModeSetup.clear();
  resetChildProgress();
  resetHelperData();
  resetCarePlanData();
  linkRequests.value = const {};
  mainShellTab.value = 0;
  guardianPhoto.value = null;
  resetNotifications();
  resetGuardianCourse();
  resetGuardianProfile();
  resetGuardianChats();
  resetKidTips();
}

/// حفظ تعديلات الطفل. مستند Firestore بالمعرّف الثابت (ما بيتغيّر مع الاسم).
/// إذا تغيّر الاسم، بياناته اللي لسا بالذاكرة (مربوطة بالاسم) بتنتقل معه.
// TODO: المرحلة 3 ← التقدّم والشات والخطط كمان بالمعرّف بدل الاسم
ChildProfile saveChildEdits(ChildProfile old, ChildProfile updated) {
  final i = indexOfChild(old);
  if (i < 0) return updated;
  if (updated.id.isEmpty) updated = updated.copyWith(id: demoChildren[i].id);
  if (old.name != updated.name) {
    // نتأكد إن بياناته محمّلة قبل ما ننقلها (حتى لو ما انفتحت لسا)
    progressOf(old);
    chatOf(old);
    // بصمة الوجه محفوظة باسم الطفل ← بعد تغيير الاسم بنعيد تسجيل الوجه
    final face = childModeSetup.remove(old.name);
    if (face != null) childModeSetup[updated.name] = false;
    if (face == true) faceId.forget(old.name).ignore();
    moveChildProgress(old.name, updated.name);
    moveChildChat(old.name, updated.name);
    moveChildPlans(old.name, updated.name);
    moveChildLink(old.name, updated);
  }
  demoChildren[i] = updated;
  childrenChanged.value++;
  syncChild(updated);
  return updated;
}

/// حذف الطفل وكل بياناته (التقدّم، المشاعر، الشات، الخطة، الحجوزات، الربط)
// TODO: إلغاء الاشتراك عند بوابة الدفع
void deleteChild(ChildProfile child) {
  final i = indexOfChild(child);
  final id = i >= 0 ? demoChildren[i].id : child.id;
  if (i >= 0) demoChildren.removeAt(i);
  syncChildDeleted(id); // users/{uid}/children/{id}
  childModeSetup.remove(child.name);
  faceId.forget(child.name).ignore(); // بصمة الوجه على الجهاز
  forgetChildProgress(child.name);
  forgetChildChat(child.name);
  forgetChildPlans(child.name);
  forgetChildLink(child.name);
  currentChildIndex.value =
      demoChildren.isEmpty ? 0 : currentChildIndex.value.clamp(0, demoChildren.length - 1);
  childrenChanged.value++;
}

// ===== الحساب الحالي =====

String? _appliedAccount;

/// بيجهّز بيانات الحساب اللي دخل: حساب الديمو ← كل البيانات التجريبية،
/// وأي حساب تاني ← فاضي. ما بيعمل شي إذا نفس الحساب (مثلاً بعد تبديل الوضع الليلي).
///
/// [uid] = حساب حقيقي ← أطفاله من Firestore (users/{uid}/children).
/// الديمو ما بيقرأ ولا بيكتب على Firestore.
void applyAccountMode(String? email, {String? uid}) {
  if (email == _appliedAccount) return;
  _appliedAccount = email;
  demoMode = demoEverywhere;
  journeyOpenAll = false;
  _stopGuardianContact();
  stopChildModeStore();
  resetAccountData();
  childrenStore = (demoMode || uid == null) ? null : FirestoreChildrenStore(uid);
  if (demoMode) {
    setUpDemoChildMode();
  } else {
    // الرمز السري المحفوظ على الجهاز (hash) لهالحساب
    if (uid != null) loadGuardianPin(uid).ignore();
    loadAccountChildren().then((_) {
      // الحجوزات بعد الأطفال (عشان نطابقها بمعرّف الطفل)
      if (uid != null && childrenStore != null) {
        // الأطفال اللي جهّزنالهم وضع الطفل على هالجهاز (بمعرّف الطفل)
        startChildModeStore(uid).ignore();
        BookingSync.startGuardian(uid).ignore();
        ProgressSync.start(uid).ignore(); // المرحلة 1: التقدّم والمشاعر
      }
    }).ignore();
    if (uid != null && childrenStore != null) _startGuardianContact(uid).ignore();
  }
}

// ===== ملف ولي الأمر: الهاتف والصلة بالطفل (users/{uid}.phone / .relationship) =====

String? _contactUid;
bool _loadingContact = false;

Future<void> _startGuardianContact(String uid) async {
  _contactUid = uid;
  guardianPhone.addListener(_saveGuardianContact);
  guardianRelationship.addListener(_saveGuardianContact);
  guardianPhoto.addListener(_saveGuardianContact);
  _loadingContact = true;
  try {
    final d = (await FirebaseFirestore.instance.collection('users').doc(uid).get()).data();
    if (_contactUid != uid) return;
    guardianPhone.value = d?['phone'] as String? ?? guardianPhone.value;
    guardianRelationship.value =
        normalizeRelationship(d?['relationship'] as String?) ?? guardianRelationship.value;
    // Supabase أول (photoPath)، وإذا ما في: الصورة القديمة (data:)
    guardianPhoto.value = d?['photoPath'] is String
        ? '$storagePrefix${d!['photoPath']}'
        : d?['photo'] as String? ?? guardianPhoto.value;
  } on FirebaseException {
    // بدون إنترنت: بنضل على اللي بالذاكرة
  } finally {
    _loadingContact = false;
  }
}

void _saveGuardianContact() {
  final uid = _contactUid;
  if (uid == null || _loadingContact) return;
  final photo = guardianPhoto.value;
  // صورة جديدة من الجهاز ← بترفع لـ Supabase ({uid}/profile.jpg)، وبعدها
  // guardianPhoto بيصير "sb:..." فبترجع هالدالة تحفظ المسار بس
  if (isLocalPhoto(photo)) {
    uploadPhoto(photo!, profilePhotoPath(uid)).then((stored) {
      if (stored != null && _contactUid == uid && guardianPhoto.value == photo) guardianPhoto.value = stored;
    });
  }
  final phone = guardianPhone.value.trim();
  FirebaseFirestore.instance.collection('users').doc(uid).update({
    'phone': phone.length > 30 ? phone.substring(0, 30) : phone,
    'relationship': guardianRelationship.value,
    // ملف لسا عم ينرفع ← ما بنلمس المسار القديم لحد ما يخلص
    if (!isLocalPhoto(photo)) 'photoPath': storagePathOf(photo),
    // الصورة القديمة (data:) بتضل لحد ما يرفع صورة جديدة
    if (isStoragePhoto(photo)) 'photo': null,
  }).catchError((_) {});
}

/// صورة ولي أمر جديدة من الجهاز: بترفع هلأ، وما بتنحط إلا إذا انرفعت.
/// false = الرفع فشل (الشاشة بتبيّن رسالة). الديمو / بدون حساب: بتنحط عالجهاز بس.
Future<bool> setGuardianPhotoFromDevice(String localPath) async {
  final uid = _contactUid;
  if (uid == null) {
    guardianPhoto.value = localPath;
    return true;
  }
  final stored = await uploadPhoto(localPath, profilePhotoPath(uid));
  if (stored == null || _contactUid != uid) return false;
  guardianPhoto.value = stored; // _saveGuardianContact بيحفظ photoPath
  return true;
}

void _stopGuardianContact() {
  _contactUid = null;
  guardianPhone.removeListener(_saveGuardianContact);
  guardianRelationship.removeListener(_saveGuardianContact);
  guardianPhoto.removeListener(_saveGuardianContact);
}

/// عم نحمّل أطفال الحساب؟ (الشاشات بتقدر تعرض تحميل بدل "ما في أطفال")
final childrenLoading = ValueNotifier<bool>(false);

/// بيحمّل أطفال الحساب من Firestore (أو من النسخة اللي على الجهاز بدون إنترنت)
Future<void> loadAccountChildren() async {
  final store = childrenStore;
  if (store == null) return;
  childrenLoading.value = true;
  try {
    final list = await store.load();
    if (!identical(store, childrenStore)) return; // الحساب تغيّر بالنص
    demoChildren
      ..clear()
      ..addAll(list);
    currentChildIndex.value = 0;
    childrenChanged.value++;
    childrenSyncError.value = null;
  } catch (_) {
    childrenSyncError.value = 'تعذّر تحميل ملفات الأطفال. تأكد من الاتصال وحاول مرة أخرى.';
  } finally {
    if (identical(store, childrenStore)) childrenLoading.value = false;
  }
}

/// PIN حساب الديمو (للخروج من Child Mode)
const demoGuardianPin = '1234';

/// الديمو: Child Mode مجهّز لكل الأطفال، فـ "Enter Child Mode" بيفتح مسح الوجه مباشرة
/// طفل الديمو اللي بيدخل وضع الطفل بلا مسح وجه
const demoQuickChild = 'مايا حسن';

void setUpDemoChildMode() {
  // الديمو: بالذاكرة بس (ما بينحفظ على الجهاز)
  setGuardianPin(demoGuardianPin, persist: false);
  for (final c in demoChildren) {
    childModeSetup[c.name] = true;
  }
}

/// تسجيل الخروج: الحساب الجاي بيبلّش من جديد
void clearAccount() {
  _appliedAccount = null;
  demoMode = demoEverywhere;
  _stopGuardianContact();
  childrenStore = null;
  childrenLoading.value = false;
  BookingSync.stopSync().ignore();
  ProgressSync.stop();
  // الرمز السري وبصمات وجوه الأطفال بيضلوا على الجهاز للحساب (بينعملوا مرة وحدة،
  // وبيرجعوا لما يدخل نفس الحساب)، بس بينشالوا من الذاكرة. بينمسحوا بس مع حذف الحساب.
  forgetGuardianPinInMemory();
  stopChildModeStore();
  resetAccountData();
}

/// للاختبارات: اعتبر هالحساب مجهّز (ما تمسح البيانات اللي حضّرها الاختبار)
void markAccountApplied(String? email) => _appliedAccount = email;
