import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_colors.dart';

// ===================================================================
// الوضع الليلي: الإعداد + حفظه على الجهاز + الثيم
// ===================================================================

/// إعداد الوضع الليلي (من Settings). التطبيق بيسمعه وبيعيد بناء الواجهة.
final darkModeSetting = ValueNotifier<bool>(false);

/// بعد تبديل الوضع الواجهة بتنبني من جديد، فبنرجع المستخدم على Settings
bool reopenSettingsAfterThemeChange = false;

const _key = 'dark_mode';

/// بيقرأ الإعداد المحفوظ (أول ما يفتح التطبيق)
Future<void> loadDarkMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getBool(_key) ?? false;
    appDarkMode = v;
    darkModeSetting.value = v;
  } catch (_) {
    // ما قدرنا نقرأ: بنضل على النهاري
  }
}

Future<void> setDarkMode(bool on) async {
  if (on == darkModeSetting.value) return;
  reopenSettingsAfterThemeChange = true;
  appDarkMode = on;
  darkModeSetting.value = on;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, on);
  } catch (_) {}
}

/// ثيم Material حسب الوضع الحالي (الألوان من الديزاين سيستم)
/// الخط العربي للتطبيق كله
const appFontFamily = 'IBM Plex Sans Arabic';

/// كل أزرار Material (اللي مش AbberButton) بنفس شكل الديزاين سيستم:
/// Medium 48، r14، نص 16 SemiBold، حشوة 20. الأساسي فيروزي ونصه أبيض،
/// والإطار ونص الثانوي وأزرار النص فيروزي فاتح.
ThemeData _withButtons(ThemeData t) {
  final dark = appDarkMode;
  final light = dark ? const Color(0xFF5FD6D1) : const Color(0xFF16B8B2);
  final primaryBg = dark ? const Color(0xFF139C96) : const Color(0xFF12938E);
  final disabledBg = dark ? const Color(0xFF212A2B) : const Color(0xFFE3ECEB);
  final disabledFg = dark ? const Color(0xFF5D6969) : const Color(0xFF9AA9A8);
  const text = TextStyle(fontFamily: appFontFamily, fontSize: 16, fontWeight: FontWeight.w600);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  const pad = EdgeInsets.symmetric(horizontal: 20);
  const min = Size(48, 48);

  final filled = ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? disabledBg : primaryBg),
    foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? disabledFg : Colors.white),
    elevation: const WidgetStatePropertyAll(0),
    textStyle: const WidgetStatePropertyAll(text),
    padding: const WidgetStatePropertyAll(pad),
    minimumSize: const WidgetStatePropertyAll(min),
    shape: WidgetStatePropertyAll(shape),
  );
  return t.copyWith(
    elevatedButtonTheme: ElevatedButtonThemeData(style: filled),
    filledButtonTheme: FilledButtonThemeData(style: filled),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? disabledFg : light),
        side: WidgetStateProperty.resolveWith((s) => BorderSide(
            color: s.contains(WidgetState.disabled) ? disabledBg : light, width: 1.5)),
        textStyle: const WidgetStatePropertyAll(text),
        padding: const WidgetStatePropertyAll(pad),
        minimumSize: const WidgetStatePropertyAll(min),
        shape: WidgetStatePropertyAll(shape),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? disabledFg : light),
        textStyle: const WidgetStatePropertyAll(
            TextStyle(fontFamily: appFontFamily, fontSize: 14, fontWeight: FontWeight.w600)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
        minimumSize: const WidgetStatePropertyAll(Size(48, 40)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      ),
    ),
  );
}

ThemeData buildAppTheme() {
  if (!appDarkMode) {
    return _withButtons(ThemeData(
      useMaterial3: true,
      fontFamily: appFontFamily,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF16B8B2)),
      scaffoldBackgroundColor: Colors.white,
    ));
  }
  // الوضع الليلي: أسطح رمادية غامقة بتفتح كل ما ترتفع، ونصوص رمادي فاتح
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF16B8B2),
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.primary.resolvedColor,
    onPrimary: Colors.white,
    secondary: AppColors.secondary.resolvedColor,
    error: AppColors.error.resolvedColor,
    surface: AppColors.surface.resolvedColor,
    onSurface: AppColors.textDark.resolvedColor,
    onSurfaceVariant: AppColors.neutralDark.resolvedColor,
    surfaceContainerLowest: AppColors.background.resolvedColor,
    surfaceContainerLow: AppColors.surface.resolvedColor,
    surfaceContainer: AppColors.surface.resolvedColor,
    surfaceContainerHigh: AppColors.surfaceHigh.resolvedColor,
    surfaceContainerHighest: AppColors.surfaceHigh.resolvedColor,
    outline: AppColors.neutralLightActive.resolvedColor,
    outlineVariant: AppColors.neutralLightActive.resolvedColor,
  );
  final base = ThemeData(
      useMaterial3: true, fontFamily: appFontFamily, colorScheme: scheme, brightness: Brightness.dark);
  return _withButtons(base).copyWith(
    scaffoldBackgroundColor: AppColors.background.resolvedColor,
    canvasColor: AppColors.surfaceHigh.resolvedColor,
    dividerColor: AppColors.neutralLightActive.resolvedColor,
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.textDark.resolvedColor,
      displayColor: AppColors.textDark.resolvedColor,
    ),
    iconTheme: IconThemeData(color: AppColors.textDark.resolvedColor),
    dialogTheme: DialogThemeData(backgroundColor: AppColors.surfaceHigh.resolvedColor),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: AppColors.surfaceHigh.resolvedColor),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.neutralDarker.resolvedColor,
      contentTextStyle: const TextStyle(color: Color(0xFF121212)),
    ),
  );
}

/// لون شريط الحالة (الساعة والبطارية) حسب الوضع
SystemUiOverlayStyle get appOverlayStyle =>
    appDarkMode ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

extension on Color {
  /// قيمة اللون الحالية كلون عادي (للثيم)
  Color get resolvedColor => Color.from(alpha: a, red: r, green: g, blue: b);
}
