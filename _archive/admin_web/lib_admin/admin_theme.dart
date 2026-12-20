import 'package:flutter/material.dart';

// ===================================================================
// ألوان وخطوط لوحة الإدارة — من متغيّرات الفيجما (--abber-*) بصفحة Admin
// ===================================================================

abstract final class AdminColors {
  static const page = Color(0xFF0F1415); // bg-page
  static const surface = Color(0xFF182021); // bg-surface
  static const subtle = Color(0xFF212A2B); // bg-subtle
  static const border = Color(0xFF273031); // border-subtle
  static const borderDefault = Color(0xFF364142); // border-default
  static const muted = Color(0xFF2A3435); // bg-muted

  static const text = Color(0xFFF2F5F5); // text-primary
  static const textSecondary = Color(0xFFB4BEBE);
  static const textMuted = Color(0xFF7D8A8A);
  static const onBrand = Colors.white;

  static const primary = Color(0xFF16B8B2); // brand-primary
  static const primarySoft = Color(0xFF123433);
  static const primaryStrong = Color(0xFF5FD6D1);
  static const secondary = Color(0xFF9B76E8); // brand-secondary
  static const secondarySoft = Color(0xFF2A2142);

  static const successSoft = Color(0xFF16301F);
  static const successStrong = Color(0xFF7FD69A);
  static const warningSoft = Color(0xFF382E14);
  static const warningStrong = Color(0xFFFFD978);
  static const warning = Color(0xFFBF973A);
  static const statusWarning = Color(0xFFFFC94D); // status-warning
  static const success = Color(0xFF45B96B); // status-success
  static const primaryDark = Color(0xFF118A86); // Foundation/Primary/Dark
  static const primaryDarker = Color(0xFF08403E); // Foundation/Primary/Darker
  static const error = Color(0xFFE55757);
  static const errorSoft = Color(0xFF3D1C1C);
  static const errorStrong = Color(0xFFF28B8B);

  /// لون أيقونات القائمة الجانبية (غير المختارة)
  static const navIcon = Color(0xFF8A9696);
}

abstract final class AdminRadius {
  static const md = 12.0;
  static const lg = 14.0;
  static const xl = 16.0;
  static const xxxl = 24.0; // النوافذ (Modal)
}

const adminFont = 'IBM Plex Sans Arabic';

/// الأنماط بأسمائها بالفيجما (Abber/…)
abstract final class AdminText {
  static TextStyle _s(double size, FontWeight w, double lh, [Color c = AdminColors.text]) =>
      TextStyle(fontFamily: adminFont, fontSize: size, fontWeight: w, height: lh / size, color: c);

  static final title22 = _s(22, FontWeight.w700, 34);
  static final title20 = _s(20, FontWeight.w700, 28);
  static final title18 = _s(18, FontWeight.w700, 26);
  static final kpi30 = _s(30, FontWeight.w700, 34);
  static final label16 = _s(16, FontWeight.w600, 24);
  static final label14Bold = _s(14, FontWeight.w700, 22);
  static final label14 = _s(14, FontWeight.w600, 20);
  static final label13 = _s(13, FontWeight.w600, 22);
  static final label12 = _s(12, FontWeight.w600, 16);
  static final body14 = _s(14, FontWeight.w400, 20, AdminColors.textSecondary);
  static final body13 = _s(13, FontWeight.w400, 18, AdminColors.textSecondary);
  static final body12 = _s(12, FontWeight.w400, 18, AdminColors.textSecondary);
  static final caption11 = _s(11, FontWeight.w400, 17, AdminColors.textMuted);
  static final caption11Bold = _s(11, FontWeight.w700, 18);
}

/// Shadow/100 بالفيجما
const adminShadow = [
  BoxShadow(color: Color(0x1F18274B), offset: Offset(0, 2), blurRadius: 4, spreadRadius: -2),
  BoxShadow(color: Color(0x1418274B), offset: Offset(0, 4), blurRadius: 4, spreadRadius: -2),
];

ThemeData adminTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: adminFont,
      scaffoldBackgroundColor: AdminColors.page,
      colorScheme: const ColorScheme.dark(
        primary: AdminColors.primary,
        secondary: AdminColors.secondary,
        surface: AdminColors.surface,
        error: AdminColors.error,
      ),
    );
