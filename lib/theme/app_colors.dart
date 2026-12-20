import 'package:flutter/material.dart';

/// الوضع الليلي شغّال؟ (بيتغيّر من Settings، والتطبيق بيعيد بناء الواجهة)
bool appDarkMode = false;

/// لون من الديزاين سيستم إله قيمتين: نهاري وليلي.
///
/// بيضل `const` (فكل الشاشات بتستعمله زي ما هو)، بس قيمته الفعلية بتنقرا
/// وقت الرسم حسب [appDarkMode].
class ThemedColor extends Color {
  const ThemedColor(super.light, this.dark);

  /// قيمة الوضع الليلي (ARGB)
  final int dark;

  @override
  double get a => appDarkMode ? Color(dark).a : super.a;
  @override
  double get r => appDarkMode ? Color(dark).r : super.r;
  @override
  double get g => appDarkMode ? Color(dark).g : super.g;
  @override
  double get b => appDarkMode ? Color(dark).b : super.b;

  /// اللون الحالي كلون عادي (مفيد للمقارنة والتخزين)
  Color get resolved => Color.from(alpha: a, red: r, green: g, blue: b);
}

/// ألوان تطبيق عبّر حسب الديزاين سيستم المعتمد.
///
/// كل لون إله 10 درجات: light / lightHover / lightActive / (normal) /
/// hover / active / dark / darkHover / darkActive / darker.
///
/// الوضع الليلي (حسب إرشادات Material للوضع الليلي):
/// - الخلفية رمادي غامق (#121212) مش أسود صافي، والأسطح بتفتح كل ما ترتفع
///   (surface #1E1E1E للكروت، surfaceHigh #262626 للشيتات والنوافذ).
/// - النصوص رمادي فاتح مش أبيض صافي (#E0E0E0 أساسي، #B0B0B0 ثانوي).
/// - ألوان البراند والحالات أقل تشبّع وأفتح شوي عشان ما "تهتز" عالغامق.
/// - درجات light* (خلفيات ناعمة) بتصير درجات غامقة مائلة للون، و dark*
///   (نصوص ملوّنة) بتصير فاتحة عشان تنقرا.
class AppColors {
  AppColors._();

  // ===== Primary (الفيروزي) =====
  static const Color primaryLight = ThemedColor(0xFFE8F8F7, 0xFF13302F);
  static const Color primaryLightHover = ThemedColor(0xFFDCF4F3, 0xFF163735);
  static const Color primaryLightActive = ThemedColor(0xFFB7E9E7, 0xFF20504D);
  static const Color primary = ThemedColor(0xFF16B8B2, 0xFF1A9690);
  static const Color primaryHover = ThemedColor(0xFF14A6A0, 0xFF178A84);
  static const Color primaryActive = ThemedColor(0xFF12938E, 0xFF157E79);
  static const Color primaryDark = ThemedColor(0xFF118A86, 0xFF5CCFCA);
  static const Color primaryDarkHover = ThemedColor(0xFF0D6E6B, 0xFF76D8D3);
  static const Color primaryDarkActive = ThemedColor(0xFF0A5350, 0xFF93E1DD);
  static const Color primaryDarker = ThemedColor(0xFF08403E, 0xFFB3EAE7);

  // ===== Secondary (البنفسجي) =====
  static const Color secondaryLight = ThemedColor(0xFFF2EDFB, 0xFF231D33);
  static const Color secondaryLightHover = ThemedColor(0xFFEBE4FA, 0xFF29213C);
  static const Color secondaryLightActive = ThemedColor(0xFFD6C8F4, 0xFF3B3157);
  static const Color secondary = ThemedColor(0xFF7A4DDB, 0xFF9479E0);
  static const Color secondaryHover = ThemedColor(0xFF6E45C5, 0xFF8A6DDB);
  static const Color secondaryActive = ThemedColor(0xFF623EAF, 0xFF8063D6);
  static const Color secondaryDark = ThemedColor(0xFF5C3AA4, 0xFFB7A3EC);
  static const Color secondaryDarkHover = ThemedColor(0xFF492E83, 0xFFC5B5F0);
  static const Color secondaryDarkActive = ThemedColor(0xFF372363, 0xFFD3C7F4);
  static const Color secondaryDarker = ThemedColor(0xFF2B1B4D, 0xFFE1D9F8);

  // ===== Success =====
  static const Color successLight = ThemedColor(0xFFECF8F0, 0xFF14271B);
  static const Color successLightHover = ThemedColor(0xFFE3F5E9, 0xFF182E20);
  static const Color successLightActive = ThemedColor(0xFFC5E9D1, 0xFF22432E);
  static const Color success = ThemedColor(0xFF45B96B, 0xFF5BBF7C);
  static const Color successHover = ThemedColor(0xFF3EA760, 0xFF55B374);
  static const Color successActive = ThemedColor(0xFF379456, 0xFF4EA66B);
  static const Color successDark = ThemedColor(0xFF348B50, 0xFF7FD19A);
  static const Color successDarkHover = ThemedColor(0xFF296F40, 0xFF96DAAD);
  static const Color successDarkActive = ThemedColor(0xFF1F5330, 0xFFADE3BF);
  static const Color successDarker = ThemedColor(0xFF184125, 0xFFC4EBD1);

  // ===== Warning =====
  static const Color warningLight = ThemedColor(0xFFFFFAED, 0xFF29231A);
  static const Color warningLightHover = ThemedColor(0xFFFFF7E4, 0xFF30291C);
  static const Color warningLightActive = ThemedColor(0xFFFFEEC8, 0xFF4A3D20);
  static const Color warning = ThemedColor(0xFFFFC94D, 0xFFF0C760);
  static const Color warningHover = ThemedColor(0xFFE6B545, 0xFFE3BB58);
  static const Color warningActive = ThemedColor(0xFFCCA13E, 0xFFD6B052);
  static const Color warningDark = ThemedColor(0xFFBF973A, 0xFFE8C46E);
  static const Color warningDarkHover = ThemedColor(0xFF99792E, 0xFFEDCF88);
  static const Color warningDarkActive = ThemedColor(0xFF735A23, 0xFFF2DAA3);
  static const Color warningDarker = ThemedColor(0xFF59461B, 0xFFF6E4BD);

  // ===== Error =====
  static const Color errorLight = ThemedColor(0xFFFCEEEE, 0xFF2D1A1A);
  static const Color errorLightHover = ThemedColor(0xFFFBE6E6, 0xFF341E1E);
  static const Color errorLightActive = ThemedColor(0xFFF7CBCB, 0xFF4D2828);
  static const Color error = ThemedColor(0xFFE55757, 0xFFE57373);
  static const Color errorHover = ThemedColor(0xFFCE4E4E, 0xFFDB6B6B);
  static const Color errorActive = ThemedColor(0xFFB74646, 0xFFD06262);
  static const Color errorDark = ThemedColor(0xFFAC4141, 0xFFEF9A9A);
  static const Color errorDarkHover = ThemedColor(0xFF893434, 0xFFF2AEAE);
  static const Color errorDarkActive = ThemedColor(0xFF672727, 0xFFF5C2C2);
  static const Color errorDarker = ThemedColor(0xFF501E1E, 0xFFF8D5D5);

  // ===== Neutral =====
  static const Color neutralLight = ThemedColor(0xFFF5F5F5, 0xFF262626);
  static const Color neutralLightHover = ThemedColor(0xFFF0F0F0, 0xFF2B2B2B);
  static const Color neutralLightActive = ThemedColor(0xFFE1E1E1, 0xFF3A3A3A);
  static const Color neutral = ThemedColor(0xFF9E9E9E, 0xFF7C7C7C);
  static const Color neutralHover = ThemedColor(0xFF8E8E8E, 0xFF8C8C8C);
  static const Color neutralActive = ThemedColor(0xFF7E7E7E, 0xFF9C9C9C);
  static const Color neutralDark = ThemedColor(0xFF777777, 0xFFB0B0B0);
  static const Color neutralDarkHover = ThemedColor(0xFF5F5F5F, 0xFFC0C0C0);
  static const Color neutralDarkActive = ThemedColor(0xFF474747, 0xFFD0D0D0);
  static const Color neutralDarker = ThemedColor(0xFF373737, 0xFFDDDDDD);

  // ===== Shades =====
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // ===== الأسطح (Surfaces) =====

  /// خلفية الشاشات (أبيض مائل للفيروزي / رمادي غامق #121212 مش أسود صافي)
  static const Color background = ThemedColor(0xFFF8FCFC, 0xFF121212);

  /// الكروت والبطاقات (أعلى من الخلفية ← أفتح بالليل)
  static const Color surface = ThemedColor(0xFFFFFFFF, 0xFF1E1E1E);

  /// الشيتات والنوافذ (أعلى من الكروت ← أفتح كمان)
  static const Color surfaceHigh = ThemedColor(0xFFFFFFFF, 0xFF262626);

  /// لون النصوص الأساسي (بالليل رمادي فاتح #E0E0E0 مش أبيض صافي)
  static const Color textDark = ThemedColor(0xFF1A1C1C, 0xFFE0E0E0);

  static const Color purple = secondary; // البنفسجي في اللوجو
  static const Color sheetBg = primaryLight; // خلفية البوتوم شيت
  static const Color outline = primaryDark; // إطار زر SignIn
  static const Color textBody = neutralDarker; // النص الفرعي
  static const Color buttonText = onPrimary; // نص الأزرار

  /// نص وأيقونات الأزرار الفيروزية: غامق بالوضعين عشان ينقرا على الفيروزي
  /// (primaryDarker بيصير فاتح بالليل، فما بنفع للأزرار)
  static const Color onPrimary = ThemedColor(0xFF08403E, 0xFF04211F);

  /// خلفية زر فيروزي غامق عليه نص أبيض (غامق بالوضعين)
  static const Color primaryDeep = ThemedColor(0xFF0D6E6B, 0xFF146E6A);

  /// خلفية شاشات المكالمة (غامقة بالوضعين، والنص عليها أبيض)
  static const Color callBackground = Color(0xFF08403E);
  static const Color logoText = neutralDarkActive; // كلمة Abber تحت اللوجو
}

/// مقاسات ثابتة من الديزاين سيستم
class AppSpacing {
  AppSpacing._();

  /// المسافة بين العناصر وحافة الشاشة
  static const double screen = 24;

  /// مقاس الأيقونات (24×24)
  static const double icon = 24;
}

/// حدود خانات الإدخال حسب الحالة (من صفحة Inputs بالديزاين سيستم):
/// Default بدون لون، ولما المستخدم يكبس على الخانة (focus) بتصير Primary Normal.
class AppInputBorders {
  AppInputBorders._();

  /// الحالة العادية. [color] شفاف افتراضياً (الخانات البيضا اللي إلها ظل).
  static OutlineInputBorder idle({
    double radius = 12,
    Color color = Colors.transparent,
  }) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: color),
      );

  /// لما الخانة مكبوس عليها
  static OutlineInputBorder focused({double radius = 12}) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      );
}
