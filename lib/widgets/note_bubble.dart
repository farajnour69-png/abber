import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ===================================================================
// فقاعة ملاحظة (زي ملاحظات واتساب): سطر قصير أو ملصق، بذيل دوائر صغيرة
// تحت، ووقتها ("منذ ساعتين"). بتختفي بعد 24 ساعة (شوف notesOf).
// ===================================================================

/// "الآن" / "منذ 5 دقائق" / "منذ ساعتين" / "منذ 7 ساعات"
String noteAge(DateTime t, DateTime now) {
  final d = now.difference(t);
  if (d.inMinutes < 1) return 'الآن';
  if (d.inMinutes < 60) {
    final m = d.inMinutes;
    return switch (m) { 1 => 'منذ دقيقة', 2 => 'منذ دقيقتين', <= 10 => 'منذ $m دقائق', _ => 'منذ $m دقيقة' };
  }
  final h = d.inHours;
  return switch (h) { 1 => 'منذ ساعة', 2 => 'منذ ساعتين', <= 10 => 'منذ $h ساعات', _ => 'منذ $h ساعة' };
}

class NoteBubble extends StatelessWidget {
  const NoteBubble({
    super.key,
    required this.text,
    required this.age,
    this.image,
    this.mine = false,
    this.footer,
    this.semanticsFrom,
  });

  final String text;

  /// ملصق (صورة) بدل النص؛ [text] وصفه لقارئ الشاشة
  final String? image;

  /// "منذ ساعتين"
  final String age;

  /// ملاحظتي (بنفسجي) ولا من الطرف التاني (أبيض)
  final bool mine;

  /// تحت النص (مثلاً بطاقة نشاط)
  final Widget? footer;

  /// "من آدم" لقارئ الشاشة (بينضاف لوصف الملصق)
  final String? semanticsFrom;

  static const _mineBg = ThemedColor(0xFFF1EAFE, 0xFF2A2140);
  static const _mineBorder = ThemedColor(0xFFC9B4F6, 0xFF5B4A86);
  static const _ink = ThemedColor(0xFF1A1C1C, 0xFFF2F2F2);
  static const _muted = ThemedColor(0xFF6B7280, 0xFFA0A0A0);

  @override
  Widget build(BuildContext context) {
    final bg = mine ? _mineBg : AppColors.surface;
    final border = mine ? _mineBorder : AppColors.neutralLightActive;
    final body = image != null
        ? Semantics(container: true, image: true, label: semanticsFrom == null ? text : '$text $semanticsFrom', child: Image.asset(image!, width: 72, height: 72, fit: BoxFit.contain))
        : Text(text, style: const TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w600, color: _ink));
    Widget dot(double s) => Container(
          width: s,
          height: s,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: border)),
        );
    return Semantics(
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: image != null ? 8 : 12),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
                boxShadow: const [BoxShadow(color: Color(0x140F6661), blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  body,
                  if (footer != null) ...[const SizedBox(height: 10), footer!],
                ],
              ),
            ),
          ),
          // ذيل الملاحظة: دائرتين صغار (زي واتساب)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 18, top: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(children: [dot(10), const SizedBox(height: 2), Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: dot(6),
                )]),
                const SizedBox(width: 8),
                Text(age, style: const TextStyle(fontSize: 11, color: _muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
