import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

// ===================================================================
// إنشاء حسابات من شاشات الأدمن (أخصائي انقبل طلبه، أو عضو بفريق الإدارة)
// بلا Cloud Functions ولا مفتاح سيرفر: بنفتح نسخة تانية من Firebase بنفس
// إعدادات التطبيق العامة، بننشئ الحساب فيها (فالأدمن ما بيطلع من حسابه)،
// وبعدين الأدمن بيكتب ملفه users/{uid} (القواعد بتسمح للأدمن بس).
// كلمة السر مؤقتة: صاحب الحساب بيغيّرها بأول دخول (mustChangePassword).
// ===================================================================

/// أدوار فريق الإدارة (users/{uid}.adminRole) — كلهم role: 'admin' بالقواعد،
/// والقواعد بتفحص adminRole للكتابة. بلا adminRole = support (أقل صلاحية).
const adminRoles = {
  'owner': 'مدير النظام',
  'supervisor': 'مشرف',
  'support': 'دعم فني',
};

String adminRoleLabel(String? key) => adminRoles[key] ?? 'دعم فني';

/// مدير النظام: الأسعار، الفريق، إيصالات الاشتراك، التعطيل والحذف لحسابات الإدارة
bool adminIsOwner(String role) => role == 'owner';

/// مشرف أو أعلى: طلبات الانضمام، حماية الطفل، تعطيل ولي أمر/أخصائي
bool adminIsSupervisor(String role) => role == 'owner' || role == 'supervisor';

/// كلمة سر مؤقتة (10 خانات، أحرف وأرقام بدون المتشابهة)
String tempPassword() {
  const chars = 'ABCDEFGHJKMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789';
  final r = Random.secure();
  final p = List.generate(8, (_) => chars[r.nextInt(chars.length)]).join();
  return '${p}9a'; // حرف صغير ورقم أكيد
}

class AccountExists implements Exception {
  const AccountExists();
}

/// بينشئ الحساب (Firebase Auth) وملفه. بيرجّع uid.
/// [extra] حقول إضافية لملفه (adminRole ...).
Future<String> createAccount({
  required String email,
  required String name,
  required String role,
  required String password,
  Map<String, Object?> extra = const {},
}) async {
  // عضو إدارة جديد: adminRole لازم يكون مكتوب دايمًا (والقواعد بترفض بدونه)
  if (role == 'admin' && !adminRoles.containsKey(extra['adminRole'])) {
    throw ArgumentError('adminRole is required for admin accounts');
  }
  final app = await Firebase.initializeApp(
    name: 'admin-create-${DateTime.now().microsecondsSinceEpoch}',
    options: Firebase.app().options,
  );
  try {
    final auth = FirebaseAuth.instanceFor(app: app);
    final User created;
    try {
      final cred = await auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      created = cred.user!;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') throw const AccountExists();
      rethrow;
    }
    final uid = created.uid;
    // الملف بيكتبه الأدمن (النسخة الأساسية، هو لسا داخل فيها)
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'uid': uid,
        'email': email.trim().toLowerCase(),
        'name': name.trim(),
        'role': role,
        'mustChangePassword': true,
        'createdAt': FieldValue.serverTimestamp(),
        ...extra,
      });
    } catch (_) {
      // الملف ما انكتب ← بنحذف الحساب اللي انعمل، وإلا بيدخل بلا ملف
      // ويتسجّل كولي أمر، والمحاولة الجاية بتفشل بـ «الإيميل مستعمل»
      await created.delete().catchError((_) {});
      rethrow;
    }
    await auth.signOut();
    return uid;
  } finally {
    await app.delete();
  }
}
