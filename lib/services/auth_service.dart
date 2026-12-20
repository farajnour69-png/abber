import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_sign_in/google_sign_in.dart';

import '../demo.dart' show demoEverywhere;
import '../models/app_user.dart';
import 'photo_storage.dart' show deleteUserPhotos;

/// خطأ تسجيل برسالة جاهزة للعرض للمستخدم
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// المستخدم الحالي (اللي بتحتاجه الشاشات بس)
class AuthUser {
  const AuthUser({
    this.uid = '',
    required this.email,
    required this.emailVerified,
    this.name,
    this.hasPassword = true,
  });
  /// معرّف الحساب (users/{uid})
  final String uid;
  final String email;
  final bool emailVerified;
  final String? name;

  /// دخل بإيميل وكلمة سر (false = دخل بجوجل)
  final bool hasPassword;
}

/// واجهة التسجيل. الشاشات بتتعامل معها بس، عشان الاختبارات تقدر تبدّلها
/// بنسخة وهمية بدون Firebase.
abstract class AuthService {
  /// الخدمة المستعملة بالتطبيق (للشاشات العميقة، مثل Forgot PIN وحذف الحساب)
  static late AuthService current;

  /// قبل الخروج: بنوقف كل الاستماع على Firestore وهو لسا معه توكن
  /// (وإلا بيطلع permission-denied بالـ log بعد الخروج). بيعيّنه main.dart.
  static Future<void> Function()? beforeSignOut;

  /// الحساب الحالي إله كلمة سر؟ (حسابات جوجل لأ)
  static bool get currentHasPassword {
    try {
      return current.currentUser?.hasPassword ?? true;
    } catch (_) {
      return true; // لسا ما في خدمة (مثلاً شاشة لحالها بالاختبارات)
    }
  }

  AuthUser? get currentUser;

  /// ملف المستخدم من Firestore (users/{uid}): الدور والاسم. بيتعبّى بعد
  /// الدخول، أو بـ [loadProfile]. null = مش داخل أو لسا ما انقرا.
  AppUser? get profile;

  /// بيقرأ users/{uid}، وإذا مش موجود بينشئه بدور 'guardian'.
  /// null = ما في حدا داخل.
  Future<AppUser?> loadProfile();

  /// تأكيد الهوية: بكلمة السر، أو بجوجل إذا [password] = null
  Future<void> reauthenticate({String? password});

  /// حذف الحساب نهائياً (لازم تأكيد هوية قبلها)
  Future<void> deleteAccount();

  /// تغيير اسم ولي الأمر بالحساب
  Future<void> updateName(String name);

  /// كلمة سر جديدة للحساب اللي داخل (مثلاً الأخصائي بأول دخول)
  Future<void> updatePassword(String password);

  Future<void> signIn({required String email, required String password});

  /// بينشئ الحساب وبيحفظ الاسم. رابط التأكيد بتبعته شاشة VerifyEmailScreen لما تفتح
  /// (عشان لو فشل الإرسال ما يفشل إنشاء الحساب، والمستخدم يقدر يعيد)
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });

  /// بيرجّع false إذا المستخدم سكّر نافذة جوجل بدون ما يختار حساب
  Future<bool> signInWithGoogle();

  Future<void> sendPasswordReset(String email);

  Future<void> sendEmailVerification();

  /// بيحدّث بيانات المستخدم من السيرفر وبيرجّع إذا الإيميل صار مؤكَّد
  Future<bool> reloadEmailVerified();

  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService([FirebaseAuth? auth, FirebaseFirestore? db])
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');

  AppUser? _profile;

  @override
  AppUser? get profile => _profile;


  @override
  Future<AppUser?> loadProfile() async {
    final user = _auth.currentUser;
    // الدخول المجهول (طلب انضمام أخصائي) مش حساب بالتطبيق
    if (user == null || user.isAnonymous) return _profile = null;
    return _profile = await _ensureProfile(user);
  }

  /// بيقرأ users/{uid}، وإذا مش موجود بينشئه بدور ولي أمر بالحقول اللي
  /// بتطلبها القواعد بالزبط. (حسابات الأخصائيين بيعملها الأدمن، فملفهم موجود)
  Future<AppUser> _ensureProfile(User user, {String? name}) async {
    try {
      final ref = _users.doc(user.uid);
      final doc = await ref.get();
      if (doc.exists) {
        final p = AppUser.fromMap(doc.id, doc.data());
        if (p.disabled) {
          await _auth.signOut();
          throw const AuthFailure('تم إيقاف هذا الحساب. تواصل مع دعم عبّر لمعرفة السبب.');
        }
        return p;
      }
      final created = AppUser(
        uid: user.uid,
        email: user.email ?? '',
        name: (name ?? user.displayName ?? '').trim(),
        role: UserRole.guardian,
      );
      // وضع العرض (DEMO=true) ما بيكتب على Firestore أبداً
      if (demoEverywhere) return created;
      await ref.set({...created.toMap(), 'createdAt': FieldValue.serverTimestamp()});
      return created;
    } on FirebaseException catch (e) {
      throw AuthFailure(_firestoreMessage(e));
    }
  }

  // initialize لازم تنادى مرة وحدة بس قبل أي استعمال لـ GoogleSignIn
  Future<void>? _googleReady;

  @override
  AuthUser? get currentUser {
    final user = _auth.currentUser;
    // الدخول المجهول (طلب انضمام أخصائي) مش حساب بالتطبيق
    if (user == null || user.isAnonymous) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      emailVerified: user.emailVerified,
      name: user.displayName,
      hasPassword: user.providerData.any((p) => p.providerId == 'password'),
    );
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() async {
        await _auth.signInWithEmailAndPassword(email: email, password: password);
        await loadProfile();
      });

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      _guard(() async {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        final user = credential.user;
        if (user == null) return;
        await user.updateDisplayName(name);
        // ملف ولي الأمر بـ Firestore
        _profile = await _ensureProfile(user, name: name);
      });

  @override
  Future<bool> signInWithGoogle() => _guard(() async {
        final google = GoogleSignIn.instance;
        try {
          // الـ web client ID بيجي لحاله من google-services.json
          await (_googleReady ??= google.initialize());
          final account = await google.authenticate();
          final idToken = account.authentication.idToken;
          if (idToken == null) {
            throw const AuthFailure('فشل تسجيل الدخول باستخدام Google. حاول مرة أخرى.');
          }
          await _auth.signInWithCredential(
            GoogleAuthProvider.credential(idToken: idToken),
          );
          // أول دخول بجوجل ← بينعمل ملف ولي الأمر
          await loadProfile();
          return true;
        } on GoogleSignInException catch (e) {
          // تشخيص: سبب الرفض الحقيقي (جوجل أحياناً بيرجّع canceled لخطأ إعداد)
          debugPrint('ABBER_GOOGLE_SIGNIN ${e.code.name}: ${e.description}');
          switch (e.code) {
            case GoogleSignInExceptionCode.canceled:
            case GoogleSignInExceptionCode.interrupted:
              return false;
            case GoogleSignInExceptionCode.clientConfigurationError:
            case GoogleSignInExceptionCode.providerConfigurationError:
              // غالباً SHA-1 مش مضاف بـ Firebase أو google-services.json قديم
              throw const AuthFailure(
                'تسجيل الدخول باستخدام Google غير مُعدّ بشكل صحيح لهذا التطبيق.',
              );
            default:
              throw const AuthFailure(
                'فشل تسجيل الدخول باستخدام Google. حاول مرة أخرى.',
              );
          }
        }
      });

  @override
  Future<void> reauthenticate({String? password}) => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) throw const AuthFailure('يرجى تسجيل الدخول مرة أخرى.');
        if (password != null) {
          await user.reauthenticateWithCredential(
            EmailAuthProvider.credential(email: user.email ?? '', password: password),
          );
          return;
        }
        final google = GoogleSignIn.instance;
        try {
          await (_googleReady ??= google.initialize());
          final account = await google.authenticate();
          final idToken = account.authentication.idToken;
          if (idToken == null) throw const AuthFailure('فشل تسجيل الدخول باستخدام Google. حاول مرة أخرى.');
          await user.reauthenticateWithCredential(GoogleAuthProvider.credential(idToken: idToken));
        } on GoogleSignInException {
          throw const AuthFailure('فشل تسجيل الدخول باستخدام Google. حاول مرة أخرى.');
        }
      });

  @override
  Future<void> updateName(String name) => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) return;
        await user.updateDisplayName(name);
        try {
          await _users.doc(user.uid).update({'name': name});
          _profile = _profile?.copyWith(name: name);
        } on FirebaseException catch (e) {
          throw AuthFailure(_firestoreMessage(e));
        }
      });

  @override
  Future<void> updatePassword(String password) => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) throw const AuthFailure('يرجى تسجيل الدخول مرة أخرى.');
        await user.updatePassword(password);
        // أخصائي بكلمة سر مؤقتة غيّرها ← القواعد بتسمح تتحول لـ false بس
        if (_profile?.mustChangePassword ?? false) {
          try {
            await _users.doc(user.uid).update({'mustChangePassword': false});
            _profile = _profile?.copyWith(mustChangePassword: false);
          } on FirebaseException catch (e) {
            throw AuthFailure(_firestoreMessage(e));
          }
        }
      });

  @override
  Future<void> deleteAccount() => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) return;
        // ملف المستخدم بـ Firestore أول (بعد حذف الحساب ما بنقدر نكتب، القواعد بتطلب دخول).
        // الشاشة بتأكد الهوية قبل (reauthenticate)، فحذف الحساب بعدها ما بيفشل.
        // Firestore ما بيحذف المجموعات الفرعية لحاله (وما في Cloud Functions على
        // خطة Spark)، فبنحذف الأطفال (users/{uid}/children) واحد واحد قبل الملف
        // الصور على Supabase ({uid}/...) أول، والتوكن لسا صالح
        await deleteUserPhotos(user.uid);
        final me = _users.doc(user.uid);
        final children = await me.collection('children').get();
        final batch = _db.batch();
        for (final c in children.docs) {
          batch.delete(c.reference.collection('data').doc('progress')); // التقدّم والمشاعر
          batch.delete(c.reference);
        }
        // صندوق الإشعارات
        final inbox = await me.collection('inbox').limit(400).get();
        for (final n in inbox.docs) {
          batch.delete(n.reference);
        }
        batch.delete(me);
        await batch.commit();
        await user.delete();
        _profile = null;
        await signOut();
      });

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> sendEmailVerification() => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) {
          throw const AuthFailure('يرجى تسجيل الدخول مرة أخرى.');
        }
        await user.sendEmailVerification();
      });

  @override
  Future<bool> reloadEmailVerified() => _guard(() async {
        await _auth.currentUser?.reload();
        return _auth.currentUser?.emailVerified ?? false;
      });

  @override
  Future<void> signOut() => _guard(() async {
        try {
          await AuthService.beforeSignOut?.call();
        } catch (_) {
          // ما بيمنع الخروج
        }
        await _auth.signOut();
        _profile = null;
        // عشان جوجل يرجع يسأل أي حساب المرة الجاية
        if (_googleReady != null) {
          try {
            await GoogleSignIn.instance.signOut();
          } on GoogleSignInException {
            // الخروج من Firebase تم، وهذا المهم
          }
        }
      });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e));
    } on FirebaseException catch (e) {
      throw AuthFailure(_firestoreMessage(e));
    }
  }

  /// أخطاء Firestore (قراءة/كتابة ملف المستخدم)
  String _firestoreMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'ما في صلاحية للوصول لبيانات الحساب. تواصل مع الدعم.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'لا يوجد اتصال بالإنترنت. حاول مرة أخرى.';
      default:
        return 'تعذّر تحميل بيانات الحساب. حاول مرة أخرى.';
    }
  }

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'requires-recent-login':
        return 'يرجى تأكيد كلمة المرور والمحاولة مرة أخرى.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
      case 'invalid-email':
        return 'يرجى إدخال بريد إلكتروني صحيح';
      case 'email-already-in-use':
        return 'يوجد حساب مسجّل بهذا البريد الإلكتروني.';
      case 'weak-password':
        return 'كلمة المرور ضعيفة. استخدم 6 أحرف على الأقل.';
      case 'user-disabled':
        return 'تم تعطيل هذا الحساب.';
      case 'too-many-requests':
        return 'محاولات كثيرة. حاول لاحقاً.';
      case 'account-exists-with-different-credential':
        return 'هذا البريد مسجّل بطريقة دخول مختلفة.';
      case 'network-request-failed':
        return 'لا يوجد اتصال بالإنترنت. حاول مرة أخرى.';
      default:
        return 'حدث خطأ ما. حاول مرة أخرى.';
    }
  }
}
