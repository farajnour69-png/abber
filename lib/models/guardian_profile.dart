import 'package:flutter/foundation.dart';

// ===================================================================
// بيانات ولي الأمر (من Edit Profile). الاسم كمان بيتحفظ بحساب Firebase.
// الهاتف والصلة بالطفل بينحفظوا بـ users/{uid} (services/account_data.dart)
// ===================================================================

final guardianName = ValueNotifier<String>('');
final guardianPhone = ValueNotifier<String>('');
final guardianRelationship = ValueNotifier<String?>(null);

/// صلة القرابة بكلمات التصميم (إضافة طفل). قيم قديمة ('أم'، 'أب') ← الجديدة
String? normalizeRelationship(String? v) => switch (v?.trim()) {
      'أم' => 'الأم',
      'أب' => 'الأب',
      null || '' => null,
      final x => x,
    };

/// الاسم المعروض (بيرجع [fallback] إذا لسا ما في اسم)
String displayGuardianName(String fallback) =>
    guardianName.value.trim().isEmpty ? fallback : guardianName.value.trim();

void resetGuardianProfile() {
  guardianName.value = '';
  guardianPhone.value = '';
  guardianRelationship.value = null;
}
