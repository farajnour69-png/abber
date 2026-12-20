import 'package:firebase_core/firebase_core.dart';

// ===================================================================
// إعدادات Firebase للويب (لوحة الإدارة). هاي القيم عامة ومش سرّية
// (نفس اللي بيطلع بمتصفح أي حدا بيفتح اللوحة)، والحماية من firestore.rules.
//
// تطبيق الويب المسجّل: "Abber Admin Web" (Firebase Console ← Project settings ← Your apps)
// ===================================================================

const adminFirebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyDZNkazY_jH9vEQU24dAUQhOsuiNSZjxME',
  appId: '1:861297171912:web:329fc7c2b0a943fb9d34fd',
  messagingSenderId: '861297171912',
  projectId: 'abber-245dd',
  authDomain: 'abber-245dd.firebaseapp.com',
  storageBucket: 'abber-245dd.firebasestorage.app',
  measurementId: 'G-JF8R9BEFWZ',
);

bool get adminFirebaseConfigured => !adminFirebaseOptions.apiKey.startsWith('REPLACE');
