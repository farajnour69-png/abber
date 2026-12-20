// ===================================================================
// ملف المستخدم بـ Firestore: users/{uid}
// الحقول لازم تطابق قواعد الأمان (firestore.rules) بالزبط:
// uid, email, name, role, mustChangePassword (+ disabled: الأدمن بس)
// ===================================================================

enum UserRole { guardian, therapist, admin }

UserRole roleFrom(String? value) => UserRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => UserRole.guardian,
    );

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.mustChangePassword = false,
    this.disabled = false,
  });

  /// الأدمن عطّل الحساب (من لوحة الإدارة) ← ما بيقدر يدخل. ما بينكتب من التطبيق.
  final bool disabled;

  final String uid;
  final String email;
  final String name;
  final UserRole role;

  /// أخصائي عمله الأدمن بكلمة سر مؤقتة ← لازم يغيّرها بأول دخول
  final bool mustChangePassword;

  bool get isTherapist => role == UserRole.therapist;
  bool get isAdmin => role == UserRole.admin;

  factory AppUser.fromMap(String uid, Map<String, dynamic>? d) => AppUser(
        uid: uid,
        email: d?['email'] as String? ?? '',
        name: d?['name'] as String? ?? '',
        role: roleFrom(d?['role'] as String?),
        mustChangePassword: d?['mustChangePassword'] as bool? ?? false,
        disabled: d?['disabled'] == true,
      );

  /// الحقول اللي بتنكتب بالمستند (بدون createdAt)
  Map<String, dynamic> toMap() => {
        'uid': uid,
        'email': email,
        'name': name,
        'role': role.name,
        'mustChangePassword': mustChangePassword,
      };

  AppUser copyWith({String? name, bool? mustChangePassword}) => AppUser(
        uid: uid,
        email: email,
        name: name ?? this.name,
        role: role,
        mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      );
}
