import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// ===================================================================
// Chip وSegment من الديزاين سيستم (Figma: Chip 3018:13364 · Segment 3018:13369)
// - Chip: ارتفاع 40 حبّة، بادينغ 16، نص 14 SemiBold، ومساحة اللمس 48.
// - Segment: ارتفاع 48، زوايا 14، نص 15 SemiBold.
// - المختار: خلفية #DCF4F3 + إطار #16B8B2 ‏1.5 + نص #118A86.
// - العادي: أبيض + إطار #E1E1E1 ‏1 + نص #474747 (text/secondary).
// ===================================================================

class _ChoiceColors {
  static const onBg = ThemedColor(0xFFDCF4F3, 0xFF163735);
  static const onBorder = ThemedColor(0xFF16B8B2, 0xFF2FC4BE);
  static const onFg = ThemedColor(0xFF118A86, 0xFF5FD6D1);
  static const offBg = AppColors.surface;
  static const offBorder = ThemedColor(0xFFE1E1E1, 0xFF3A3A3A);
  static const offFg = ThemedColor(0xFF474747, 0xFFD0D0D0);
}

class _ChoiceBox extends StatelessWidget {
  const _ChoiceBox({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.height,
    required this.radius,
    required this.fontSize,
    required this.touchHeight,
    this.icon,
    this.dot,
    this.expand = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double height, radius, fontSize, touchHeight;
  final IconData? icon;
  final Color? dot;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? _ChoiceColors.onFg : _ChoiceColors.offFg;
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: height,
      // الـ Segment بيتقسّم على عرض الشاشة، فبادينغه أقل عشان النص ما ينقص عالشاشات الضيقة
      padding: EdgeInsets.symmetric(horizontal: expand ? 8 : 16),
      decoration: BoxDecoration(
        color: selected ? _ChoiceColors.onBg : _ChoiceColors.offBg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: selected ? _ChoiceColors.onBorder : _ChoiceColors.offBorder,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (dot != null) ...[
            CircleAvatar(radius: 4, backgroundColor: dot),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: expand
                // سطر واحد بيصغر لحاله بدل ما ينقص
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        maxLines: 1,
                        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: fg)))
                : Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: fg)),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // مساحة لمس أكبر من الشكل (48) بدون ما يكبر الشكل نفسه
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: touchHeight),
          child: Align(widthFactor: 1, heightFactor: 1, child: box),
        ),
      ),
    );
  }
}

/// Chip: حبّة 40 للفلاتر والاختيارات القصيرة (مساحة اللمس 48)
class AbberChip extends StatelessWidget {
  const AbberChip(this.label,
      {super.key, required this.selected, required this.onTap, this.icon, this.dot});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  /// نقطة ملوّنة قبل النص (مثلاً حالة الطفل)
  final Color? dot;

  @override
  Widget build(BuildContext context) => _ChoiceBox(
        label: label,
        selected: selected,
        onTap: onTap,
        icon: icon,
        dot: dot,
        height: 40,
        radius: 999,
        fontSize: 14,
        touchHeight: 48,
      );
}

/// Option (Figma 1604:373): صف اختيار واحد براديو، ارتفاعه 56 وزواياه 12
class AbberOption extends StatelessWidget {
  const AbberOption(this.label, {super.key, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  static const _ink = ThemedColor(0xFF1A1C1C, 0xFFF2F2F2);
  static const _radioOff = ThemedColor(0xFF9E9E9E, 0xFF8A8A8A);

  @override
  Widget build(BuildContext context) => Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: selected ? _ChoiceColors.onBg : _ChoiceColors.offBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? _ChoiceColors.onBorder : _ChoiceColors.offBorder,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: selected ? _ChoiceColors.onBorder : _radioOff, width: selected ? 2 : 1.5),
                  ),
                  child: selected
                      ? const CircleAvatar(radius: 5, backgroundColor: _ChoiceColors.onBorder)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          color: _ink)),
                ),
              ],
            ),
          ),
        ),
      );
}

/// Segment: اختيار 48 بزوايا 14 (عادةً جوّا Row مع Expanded)
class AbberSegment extends StatelessWidget {
  const AbberSegment(this.label,
      {super.key, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => _ChoiceBox(
        label: label,
        selected: selected,
        onTap: onTap,
        icon: icon,
        height: 48,
        radius: 14,
        fontSize: 15,
        touchHeight: 48,
        expand: true,
      );
}
