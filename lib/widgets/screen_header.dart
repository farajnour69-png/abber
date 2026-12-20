import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// عنوان الشاشة الموحّد: العنوان بالنص، وأعلاه على بعد 66 من أعلى الشاشة
/// (من ضمنها شريط الساعة). سهم الرجوع (لو في شاشة وراها) ببداية السطر
/// (يمين بالعربي)، وزر اختياري بآخره.
///
/// بينحط أول عنصر بالـ body (بدل AppBar)، لأن الـ AppBar بيحط العنوان
/// بنص ارتفاعه ومش على مسافة ثابتة من أعلى الشاشة.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.showBack,
    this.onBack,
    this.titleStyle = const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: AppColors.textDark,
    ),
  });

  /// المسافة من أعلى الشاشة لأعلى العنوان
  static const double titleTop = 66;

  final String title;
  final String? subtitle;
  final Widget? action;

  /// null = بيبيّن السهم بس لو في شاشة وراها
  final bool? showBack;

  /// شو يصير لما ينكبس السهم (افتراضياً رجوع)
  final VoidCallback? onBack;

  final TextStyle titleStyle;

  static const double _rowHeight = 48;

  @override
  Widget build(BuildContext context) {
    final statusBar = MediaQuery.paddingOf(context).top;
    // نفس الستايل اللي رح ينرسم فيه العنوان (مع ستايل التطبيق الافتراضي)
    final style = DefaultTextStyle.of(context).style.merge(titleStyle);

    // ارتفاع سطر العنوان الفعلي، عشان نحط أعلاه على 66 بالضبط
    final painter = TextPainter(
      text: TextSpan(text: title, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final lineHeight = painter.height;
    painter.dispose();

    // السطر (48) بيحط العنوان بنصه، فبنطرح الفراغ اللي فوقه
    final rowTop = math.max(titleTop, statusBar + 8) -
        (_rowHeight - lineHeight) / 2;

    final canPop = Navigator.canPop(context);
    final back = showBack ?? canPop;

    return Padding(
      padding: EdgeInsets.only(top: math.max(statusBar, rowTop), bottom: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: _rowHeight,
            child: Stack(
              children: [
                Center(
                  child: Padding(
                    // مساحة للسهم والزر على الجنبين
                    padding: const EdgeInsets.symmetric(horizontal: 56),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: style,
                    ),
                  ),
                ),
                if (back)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new,
                          size: AppSpacing.icon),
                      color: AppColors.textDark,
                      onPressed: onBack ??
                          () {
                            // كبستين سريعات ما بيرجعوا شاشتين
                            if (ModalRoute.of(context)?.isCurrent ?? true) {
                              Navigator.maybePop(context);
                            }
                          },
                    ),
                  ),
                if (action != null)
                  Align(alignment: AlignmentDirectional.centerEnd, child: action),
              ],
            ),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.neutralDark),
              ),
            ),
        ],
      ),
    );
  }
}
