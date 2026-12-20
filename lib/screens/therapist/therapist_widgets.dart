import 'package:flutter/material.dart';

import '../../models/child_progress.dart';
import '../../models/therapist_workspace.dart';
import '../../theme/app_colors.dart';
import '../../widgets/abber_button.dart';
import '../../widgets/photo.dart' show photoProvider;

export '../../widgets/abber_button.dart';
export '../../widgets/abber_chip.dart';

// قطع مشتركة لتطبيق الأخصائي

const tTeal = AppColors.primary;
const tTealDark = AppColors.primaryDark;
const tPurple = AppColors.secondary;
const tInk = AppColors.textDark;
const tMuted = AppColors.neutralDark;
const tBg = AppColors.background;

void tSnack(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..clearSnackBars()
  ..showSnackBar(SnackBar(content: Text(text)));

String initialsOf(String name) => name
    .replaceAll('د. ', '')
    .split(' ')
    .where((w) => w.isNotEmpty)
    .take(2)
    .map((w) => w[0])
    .join();

/// صورة الطفل (أو أول حرفين) مع نقطة الحالة
class TAvatar extends StatelessWidget {
  const TAvatar(this.name, {super.key, this.photo, this.radius = 24, this.dot});
  final String name;
  final String? photo;
  final double radius;
  final Color? dot;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: AppColors.primaryLightActive,
            backgroundImage: photo == null ? null : photoProvider(photo!),
            child: photo == null
                ? Text(initialsOf(name),
                    style: TextStyle(color: tTealDark, fontWeight: FontWeight.w800, fontSize: radius * 0.6))
                : null,
          ),
          if (dot != null)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: radius * 0.5,
                height: radius * 0.5,
                decoration: BoxDecoration(
                  color: dot,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2),
                ),
              ),
            ),
        ],
      );
}

/// كرت أبيض (مع خط ملوّن عاليسار اختياري)
class TCard extends StatelessWidget {
  const TCard({super.key, required this.child, this.bar, this.padding = const EdgeInsets.all(16), this.onTap});
  final Widget child;
  final Color? bar;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          elevation: 0,
          child: InkWell(
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                border: bar == null ? null : Border(left: BorderSide(color: bar!, width: 5)),
              ),
              padding: padding,
              child: child,
            ),
          ),
        ),
      );
}

/// شارة صغيرة (مزاج، تنبيه، جديد…)
class TChip extends StatelessWidget {
  const TChip(this.text, {super.key, required this.fg, required this.bg, this.icon});
  final String text;
  final Color fg, bg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
            Flexible(
              child: Text(text,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
            ),
          ],
        ),
      );
}

/// عنوان قسم صغير بالكابيتال
Widget tSection(String text, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(text.toUpperCase(),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: tMuted)),
          ),
          ?trailing,
        ],
      ),
    );

TChip moodChip(Feeling f) => switch (f) {
      Feeling.happy || Feeling.calm => TChip('${feelingEmoji(f)} ${feelingLabel(f)}',
          fg: AppColors.secondaryDark, bg: AppColors.secondaryLight),
      _ => TChip('${feelingEmoji(f)} ${feelingLabel(f)}', fg: AppColors.secondaryDark, bg: AppColors.secondaryLightActive),
    };

/// لون نقطة الطفل: أحمر يحتاج انتباه، بنفسجي عادي، تيل جديد
Color childDot(TherapistChild c) => c.needsAttention
    ? AppColors.error
    : c.inactiveDays > 0
        ? AppColors.neutral
        : tPurple;

/// زر عريض (Primary من الديزاين سيستم).
/// [height] بيختار الحجم: ≤46 Small 40 (جوّا الكروت)، 47–49 Medium 48، وغير هيك Large 56.
/// [fg] ما عاد إله تأثير: نص الزر الرئيسي أبيض دايمًا حسب الديزاين سيستم.
Widget tButton(String text, VoidCallback? onTap,
        {IconData? icon, Color color = tTeal, Color fg = Colors.white, double height = 56}) =>
    AbberButton(text,
        onTap: onTap,
        icon: icon,
        expand: false, // زي قبل: العرض من الأب

        color: color == tTeal ? null : color,
        size: height <= 46
            ? AbberButtonSize.small
            : height < 50
                ? AbberButtonSize.medium
                : AbberButtonSize.large);

/// شاشة فرعية بعنوان بالنص وسهم رجوع
class TPage extends StatelessWidget {
  const TPage({super.key, required this.title, required this.body, this.bottom});
  final String title;
  final Widget body;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: tBg,
        appBar: AppBar(
          backgroundColor: tBg,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            tooltip: 'رجوع',
            icon: const Icon(Icons.arrow_back_ios_new, size: AppSpacing.icon),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tInk)),
        ),
        body: body,
        bottomNavigationBar: bottom,
      );
}
