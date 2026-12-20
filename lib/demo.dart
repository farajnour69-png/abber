/// وضع العرض (Demo): بيانات تجريبية جاهزة (Adam و Maya، مواعيد، تقارير، رسائل…)
/// عشان التصميم يبيّن كامل.
///
/// - حسابات أولياء الأمور كلها حقيقية (ما في حساب ولي أمر تجريبي).
/// - للعرض بكل الحسابات: `flutter run --dart-define=DEMO=true`
library;

/// البيانات التجريبية شغّالة هلق (بتتحدد لما يدخل الحساب)
bool demoMode = demoEverywhere;

/// Demo لكل الحسابات (من --dart-define=DEMO=true). الاختبارات بتغيّره.
bool demoEverywhere = const bool.fromEnvironment('DEMO');

/// اسم ولية الأمر بالبيانات التجريبية (بشاشات الأخصائي التجريبي)
const demoGuardianName = 'سارة حسن';
