import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../theme/app_colors.dart';

// ===================================================================
// الزر الموحّد حسب الديزاين سيستم (07 · Buttons):
// - الأحجام: Small 40 (r12) للكروت، Medium 48 (r14) جوّا المحتوى،
//   Large 56 (r16) للزر الرئيسي تحت الشاشة.
// - النص 16 SemiBold، الحالات: Default / Hover / Pressed / Disabled / Loading.
// - Primary: خلفية #12938E ونص أبيض. Secondary: إطار فيروزي 1.5 ونص #16B8B2.
// - أزرار النص (TextButton): فيروزي فاتح #16B8B2 من الثيم (app_theme).
// ===================================================================

enum AbberButtonSize {
  small(40, 12),
  medium(48, 14),
  large(56, 16);

  const AbberButtonSize(this.height, this.radius);
  final double height, radius;
}

enum AbberButtonKind { primary, secondary }

/// ألوان الأزرار من الديزاين سيستم (نهاري / ليلي)
class AbberButtonColors {
  AbberButtonColors._();

  // Primary
  static const pBg = ThemedColor(0xFF12938E, 0xFF139C96);
  static const pHover = ThemedColor(0xFF118A86, 0xFF16ADA7);
  static const pPressed = ThemedColor(0xFF0D6E6B, 0xFF0F807B);
  static const pDisabledBg = ThemedColor(0xFFE3ECEB, 0xFF212A2B);
  static const pDisabledFg = ThemedColor(0xFF9AA9A8, 0xFF5D6969);

  // Secondary
  static const sBg = ThemedColor(0xFFFFFFFF, 0x0016B8B2);
  static const sHoverBg = ThemedColor(0xFFE8F8F7, 0x1A16B8B2);
  static const sPressedBg = ThemedColor(0xFFDCF4F3, 0x2E16B8B2);
  static const sBorder = ThemedColor(0xFF16B8B2, 0xFF2FC4BE);
  static const sHoverBorder = ThemedColor(0xFF14A6A0, 0xFF5FD6D1);
  static const sPressedBorder = ThemedColor(0xFF118A86, 0xFF8BE3DF);
  // النص بنفس لون الإطار الفاتح (طلب صاحب المشروع)
  static const sFg = ThemedColor(0xFF16B8B2, 0xFF5FD6D1);
  static const sHoverFg = ThemedColor(0xFF14A6A0, 0xFF8BE3DF);
  static const sPressedFg = ThemedColor(0xFF118A86, 0xFFA7ECE8);
  static const sDisabledBorder = ThemedColor(0xFFE1E8E7, 0xFF2C3738);
  static const sDisabledFg = ThemedColor(0xFFA9B4B3, 0xFF4F5B5C);
}

class AbberButton extends StatefulWidget {
  const AbberButton(
    this.text, {
    super.key,
    required this.onTap,
    this.kind = AbberButtonKind.primary,
    this.size = AbberButtonSize.large,
    this.icon,
    this.iconAfter = false,
    this.busy = false,
    this.expand = true,
    this.color,
    this.buttonKey,
  });

  const AbberButton.secondary(
    this.text, {
    super.key,
    required this.onTap,
    this.size = AbberButtonSize.large,
    this.icon,
    this.iconAfter = false,
    this.busy = false,
    this.expand = true,
    this.color,
    this.buttonKey,
  }) : kind = AbberButtonKind.secondary;

  final String text;
  final VoidCallback? onTap;
  final AbberButtonKind kind;
  final AbberButtonSize size;
  final IconData? icon;

  /// الأيقونة بعد النص بدل قبله
  final bool iconAfter;

  /// حالة Loading: سبينر 20 مع النص، والكبس ما بيعمل إشي
  final bool busy;

  /// بعرض المساحة كاملة (افتراضي). false = بعرض المحتوى.
  final bool expand;

  /// لون بديل (Primary: الخلفية، Secondary: الإطار والنص) — مثلاً أحمر للحذف
  final Color? color;

  /// مفتاح الـ ElevatedButton/OutlinedButton الداخلي (للاختبارات)
  final Key? buttonKey;

  @override
  State<AbberButton> createState() => _AbberButtonState();
}

class _AbberButtonState extends State<AbberButton> {
  final _states = WidgetStatesController();

  @override
  void initState() {
    super.initState();
    // الظل بيتغيّر مع الكبس، فبنعيد الرسم لما تتغيّر الحالة
    _states.addListener(_onStates);
  }

  bool _pressed = false;

  /// الظل بيعتمد على الكبس بس، فما منعيد الرسم إلا لما يتغيّر هو
  /// (الـ disabled بيتغيّر وقت البناء، وsetState وقتها ممنوع)
  void _onStates() {
    final p = _states.value.contains(WidgetState.pressed);
    if (p == _pressed || !mounted) return;
    _pressed = p;
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _states.removeListener(_onStates);
    _states.dispose();
    super.dispose();
  }

  bool get _primary => widget.kind == AbberButtonKind.primary;

  List<BoxShadow> _shadow(bool enabled) {
    if (!enabled) return const [];
    if (_primary && widget.color != null) return const []; // الأحمر بدون ظل فيروزي
    final pressed = _pressed;
    final dark = appDarkMode;
    if (_primary) {
      if (pressed) {
        return dark
            ? const []
            : const [BoxShadow(color: Color(0x330E7C77), blurRadius: 2, offset: Offset(0, 1))];
      }
      return dark
          ? const [BoxShadow(color: Color(0x3816B8B2), blurRadius: 18, offset: Offset(0, 6))]
          : const [
              BoxShadow(color: Color(0x470E7C77), blurRadius: 14, offset: Offset(0, 6)),
              BoxShadow(color: Color(0x240E7C77), blurRadius: 4, offset: Offset(0, 2)),
            ];
    }
    if (pressed || dark) return const [];
    return const [
      BoxShadow(color: Color(0x0F0F3B39), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x0D0F3B39), blurRadius: 10, offset: Offset(0, 4)),
    ];
  }

  Color _fg(Set<WidgetState> s) {
    final custom = widget.color;
    if (_primary) {
      return s.contains(WidgetState.disabled) ? AbberButtonColors.pDisabledFg : Colors.white;
    }
    if (s.contains(WidgetState.disabled)) return AbberButtonColors.sDisabledFg;
    if (custom != null) return custom;
    if (s.contains(WidgetState.pressed)) return AbberButtonColors.sPressedFg;
    if (s.contains(WidgetState.hovered)) return AbberButtonColors.sHoverFg;
    return AbberButtonColors.sFg;
  }

  Color _bg(Set<WidgetState> s) {
    final custom = widget.color;
    if (_primary) {
      if (s.contains(WidgetState.disabled)) return AbberButtonColors.pDisabledBg;
      if (custom != null) {
        // زر أحمر (تأكيد الخروج/الرفض): نفس الحالات بس أغمق شوي
        if (s.contains(WidgetState.pressed)) return Color.lerp(custom, Colors.black, .18)!;
        if (s.contains(WidgetState.hovered)) return Color.lerp(custom, Colors.black, .08)!;
        return custom;
      }
      if (s.contains(WidgetState.pressed)) return AbberButtonColors.pPressed;
      if (s.contains(WidgetState.hovered)) return AbberButtonColors.pHover;
      return AbberButtonColors.pBg;
    }
    if (s.contains(WidgetState.disabled)) return AbberButtonColors.sBg;
    if (custom != null) {
      if (s.contains(WidgetState.pressed)) return custom.withValues(alpha: .14);
      if (s.contains(WidgetState.hovered)) return custom.withValues(alpha: .08);
      return AbberButtonColors.sBg;
    }
    if (s.contains(WidgetState.pressed)) return AbberButtonColors.sPressedBg;
    if (s.contains(WidgetState.hovered)) return AbberButtonColors.sHoverBg;
    return AbberButtonColors.sBg;
  }

  BorderSide _side(Set<WidgetState> s) {
    Color c;
    if (s.contains(WidgetState.disabled)) {
      c = AbberButtonColors.sDisabledBorder;
    } else if (widget.color != null) {
      c = widget.color!;
    } else if (s.contains(WidgetState.pressed)) {
      c = AbberButtonColors.sPressedBorder;
    } else if (s.contains(WidgetState.hovered)) {
      c = AbberButtonColors.sHoverBorder;
    } else {
      c = AbberButtonColors.sBorder;
    }
    return BorderSide(color: c, width: 1.5);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final enabled = w.onTap != null;
    final radius = BorderRadius.circular(w.size.radius);

    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(_bg),
      foregroundColor: WidgetStateProperty.resolveWith(_fg),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      // Small (جنب نص أو بالهيدر) حشوته أصغر عشان ما ياخد مكان الاسم
      padding: WidgetStatePropertyAll(w.size != AbberButtonSize.small
          ? const EdgeInsets.symmetric(horizontal: 20)
          : w.icon != null && w.iconAfter
              ? const EdgeInsetsDirectional.only(start: 12, end: 6)
              : const EdgeInsets.symmetric(horizontal: 12)),
      minimumSize: WidgetStatePropertyAll(Size(w.size.height, w.size.height)),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: radius)),
      side: _primary ? null : WidgetStateProperty.resolveWith(_side),
      textStyle: WidgetStatePropertyAll(TextStyle(
          fontSize: w.size == AbberButtonSize.small ? 14 : 16, fontWeight: FontWeight.w600)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    final fg = _fg({if (!enabled) WidgetState.disabled, ..._states.value});
    final small = w.size == AbberButtonSize.small;
    final iconW = w.icon == null ? null : Icon(w.icon, size: small ? 18 : 20);
    // min: الزر نفسه بيتمدّد ويوسّط المحتوى، وهيك ما بيوقع جوّا Row بلا حدود
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (w.busy) ...[
          SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: fg)),
          const SizedBox(width: 8),
        ] else if (iconW != null && !w.iconAfter) ...[
          iconW,
          const SizedBox(width: 8),
        ],
        Flexible(
            child: Text(w.text, maxLines: 1, overflow: TextOverflow.ellipsis)),
        if (!w.busy && iconW != null && w.iconAfter) ...[
          SizedBox(width: small ? 4 : 8),
          iconW,
        ],
      ],
    );

    final onPressed = !enabled ? null : (w.busy ? () {} : w.onTap);
    final button = _primary
        ? ElevatedButton(
            key: w.buttonKey,
            onPressed: onPressed, statesController: _states, style: style, child: child)
        : OutlinedButton(
            key: w.buttonKey,
            onPressed: onPressed, statesController: _states, style: style, child: child);

    // expand: false ← العرض من الأب (Column stretch = كامل، Row = عرض المحتوى)
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: w.expand ? double.infinity : null,
      height: w.size.height,
      decoration: BoxDecoration(borderRadius: radius, boxShadow: _shadow(enabled)),
      child: button,
    );
  }
}
