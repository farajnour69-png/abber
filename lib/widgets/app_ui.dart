import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'screen_header.dart';
import 'abber_button.dart';

export 'abber_button.dart';
export 'abber_chip.dart';

// ===================================================================
// أجزاء التصميم المشتركة لشاشات ولي الأمر (عشان كل الشاشات تكون متناسقة):
// الصفحة، الكرت، الحبّة، الأزرار، سطر قيمة، عنوان قسم، حالة فاضية.
// ===================================================================

const uiTeal = AppColors.primary;
const uiTealDark = AppColors.primaryDarkHover;
const uiPurple = AppColors.secondary;
const uiInk = AppColors.textDark;
const uiGrey = AppColors.neutralDark;
const uiLine = AppColors.neutralLightActive;

/// نص رابط مع سهم الكروت (لليسار بالعربي): "عرض الكل <"
class ArrowLink extends StatelessWidget {
  const ArrowLink(this.text, {super.key, this.style = const TextStyle(color: uiTeal, fontWeight: FontWeight.w600)});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(text, style: style)),
          const SizedBox(width: 2),
          // chevron_right بينعكس بالعربي ← بيأشّر لليسار
          Icon(Icons.chevron_right_rounded, size: (style.fontSize ?? 14) + 5, color: style.color),
        ],
      );
}

/// صفحة: عنوان بالنص على بعد 66 (ScreenHeader) + محتوى بيتسكرول + زر تحت اختياري
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
    this.action,
    this.showBack = true,
    this.onBack,
    this.gap = 14,
  });

  final String title;
  final List<Widget> children;
  final Widget? bottom, action;
  final bool showBack;
  final VoidCallback? onBack;
  final double gap;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        bottomNavigationBar: bottom == null
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen, 8, AppSpacing.screen, 10),
                  child: bottom,
                ),
              ),
        body: Column(
          children: [
            ScreenHeader(
                title: title, action: action, showBack: showBack, onBack: onBack),
            Expanded(
              child: ListView(
                // بدون زر تحت: الصفحة ممكن تكون تاب والمحتوى بيمتد ورا البوتم ناف
                padding: EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen,
                    24 + (bottom == null ? MediaQuery.paddingOf(context).bottom : 0)),
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) SizedBox(height: gap),
                    children[i],
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}

/// كرت أبيض بحواف 16
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
    this.border,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color? border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border ?? AppColors.neutralLightHover),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
          borderRadius: BorderRadius.circular(16), onTap: onTap, child: box),
    );
  }
}

/// حبّة صغيرة (حالة / تصنيف)
class AppPill extends StatelessWidget {
  const AppPill(this.text,
      {super.key, this.bg = AppColors.secondaryLight, this.fg = uiPurple, this.icon});
  final String text;
  final Color bg, fg;
  final IconData? icon;

  static const success = (AppColors.successLightHover, AppColors.successDark);
  static const teal = (AppColors.primaryLight, uiTealDark);
  static const warning = (AppColors.warningLightHover, AppColors.warningDark);
  static const neutral = (AppColors.neutralLight, uiGrey);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(text,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 0.3,
                      fontWeight: FontWeight.w700,
                      color: fg)),
            ),
          ],
        ),
      );
}

/// الزر الأساسي (Primary من الديزاين سيستم). الافتراضي Large 56 للزر تحت الشاشة.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.text,
      {super.key,
      required this.onTap,
      this.icon,
      this.busy = false,
      this.size = AbberButtonSize.large});
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool busy;
  final AbberButtonSize size;

  @override
  Widget build(BuildContext context) =>
      AbberButton(text, onTap: onTap, icon: icon, busy: busy, size: size);
}

/// الزر الثانوي (Secondary: إطار فيروزي). [color] للأزرار الحمرا (حذف).
class SecondaryButton extends StatelessWidget {
  const SecondaryButton(this.text,
      {super.key,
      required this.onTap,
      this.icon,
      this.color,
      this.size = AbberButtonSize.large});
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color;
  final AbberButtonSize size;

  @override
  Widget build(BuildContext context) => AbberButton.secondary(text,
      onTap: onTap, icon: icon, color: color, size: size);
}

/// سطر "عنوان ..... قيمة"
class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value,
      {super.key, this.bold = false, this.color});
  final String label, value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 14, color: uiGrey)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                      color: color ?? uiInk)),
            ),
          ],
        ),
      );
}

/// عنوان قسم صغير بحروف كبيرة
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(),
      style: const TextStyle(
          fontSize: 11,
          letterSpacing: 1,
          fontWeight: FontWeight.w600,
          color: uiGrey));
}

/// أيقونة بمربع ملوّن ناعم
class IconTile extends StatelessWidget {
  const IconTile(this.icon,
      {super.key, this.bg = AppColors.primaryLight, this.fg = uiTealDark, this.size = 44});
  final IconData icon;
  final Color bg, fg;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(size * 0.28)),
        child: Icon(icon, size: AppSpacing.icon, color: fg),
      );
}

/// حالة فاضية: أيقونة + عنوان + شرح + زر اختياري
class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title, message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          children: [
            Icon(icon, size: 40, color: uiTeal),
            const SizedBox(height: 10),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 13, height: 1.45, color: uiGrey)),
            if (action != null) ...[
              const SizedBox(height: 16),
              SecondaryButton(action!, onTap: onAction),
            ],
          ],
        ),
      );
}

/// صندوق معلومة (بنفسجي ناعم)
class InfoNote extends StatelessWidget {
  const InfoNote(this.text,
      {super.key, this.icon = Icons.info_outline, this.purple = true});
  final String text;
  final IconData icon;
  final bool purple;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: purple ? AppColors.secondaryLight : AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: purple ? uiPurple : uiTealDark),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text,
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: purple ? AppColors.secondaryDark : uiTealDark)),
            ),
          ],
        ),
      );
}

void showAppSnack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));

/// تأكيد (رجّع true إذا وافق)
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  String cancel = 'إلغاء',
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(cancel)),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(confirm,
                style: TextStyle(
                    color: destructive ? AppColors.errorDark : uiTealDark,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    ) ??
    false;
