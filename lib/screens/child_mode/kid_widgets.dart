import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import '../../models/therapist.dart';
import '../../theme/app_colors.dart';
import '../../widgets/mascot_view.dart';
import '../../widgets/photo.dart';
import '../child_mode_setup_screens.dart';
import '../child_switcher_sheet.dart';
import '../link_therapist_screens.dart';
import '../main_shell.dart';

// ===================================================================
// أجزاء مشتركة لـ Child Mode: أزرار كبيرة (64 على الأقل)، ألوان هادية
// ===================================================================

const kidTeal = AppColors.primary;
const kidTealDark = AppColors.primaryDark;
const kidPurple = AppColors.secondary;
const kidInk = AppColors.textDark;
const kidGrey = AppColors.neutralDark;

/// العناوين بـ Child Mode (تيل غامق)
const kidTitle = AppColors.primaryDarker;

/// أقل مساحة كبس بـ Child Mode
const kidMinTap = 64.0;

/// أزرق ناعم لكرت Sad (مش من الديزاين سيستم، ما في أزرق فيه)
const kidSoftBlue = ThemedColor(0xFFE7F0FD, 0xFF18233A);
const kidBlue = ThemedColor(0xFF4A7FD4, 0xFF82A9E6);

/// إطار كرت Sad
const kidBlueBorder = ThemedColor(0xFFC9DCF7, 0xFF2A3D5E);

/// الحركة شغّالة؟ (مطفية إذا الجهاز طالب "تقليل الحركة"، أو بالاختبارات)
bool kidMotionOn(BuildContext context) =>
    MascotView.animationsEnabled &&
    MediaQuery.maybeDisableAnimationsOf(context) != true;

/// الطلعة من Child Mode دايماً بالـ Guardian PIN، وبعدها الـ Home مع نفس الطفل
Future<void> exitChildMode(BuildContext context, ChildProfile child) async {
  final ok = await askGuardianPin(context);
  if (ok && context.mounted) {
    selectChild(child);
    goToHomeTab(context);
  }
}

/// اسم الأخصائي الأول إذا الطفل مربوط بأخصائي (null = ما في)
String? therapistFirstNameOf(ChildProfile child) {
  final req = linkRequests.value[child.name];
  if (req != null &&
      (req.status == LinkStatus.accepted || req.status == LinkStatus.linked)) {
    return req.therapist.firstName;
  }
  final name = child.therapist;
  if (name == null || name.isEmpty) return null;
  return therapistByName(name)?.firstName ??
      name.replaceAll('د. ', '').split(' ').first;
}

/// زر كبير مدوّر للأطفال
class KidButton extends StatelessWidget {
  const KidButton({
    super.key,
    required this.text,
    required this.onTap,
    this.color = kidTeal,
    this.icon,
    this.leadingIcon,
    this.outlined = false,
    this.background,
  });

  final String text;
  final VoidCallback? onTap;
  final Color color;
  final IconData? icon, leadingIcon;
  final bool outlined;

  /// خلفية الزر المحدّد (outlined)، الافتراضي أبيض
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    // زي الديزاين سيستم: الزر التيل نصه تيل غامق، والألوان التانية أبيض
    final fg = outlined ? color : (color == kidTeal ? AppColors.onPrimary : Colors.white);
    return Semantics(
      button: true,
      enabled: enabled,
      label: text,
      excludeSemantics: true,
      child: SizedBox(
        width: double.infinity,
        height: kidMinTap,
        child: Material(
          color: outlined
              ? background ?? AppColors.surface
              : enabled
                  ? color
                  : AppColors.neutralLightActive,
          elevation: outlined || !enabled ? 0 : 3,
          shadowColor: color.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
            side: outlined
                ? BorderSide(color: color, width: 2)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(32)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(leadingIcon,
                        size: AppSpacing.icon, color: enabled ? fg : kidGrey),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: enabled ? fg : kidGrey)),
                  ),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Icon(icon,
                        size: AppSpacing.icon, color: enabled ? fg : kidGrey),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// فقاعة كلام بيضا (المسكوت بيحكي)
/// طلعة ولي الأمر من وضع الطفل: قفل صغير بلا كتابة، بيشتغل بالضغط المطوّل
/// (دائرة بتتعبّى حواليه)، وبعدها [onUnlock] (اللي بيطلب الـ PIN).
/// الكبسة العادية ما بتعمل شي غير تلميح صغير، فالطفل ما بيلاقي فيه إشي يلعب فيه.
class GuardianLock extends StatefulWidget {
  const GuardianLock({super.key, required this.onUnlock, this.color = kidTealDark});
  final VoidCallback onUnlock;
  final Color color;

  static const hold = Duration(milliseconds: 1500);

  @override
  State<GuardianLock> createState() => _GuardianLockState();
}

class _GuardianLockState extends State<GuardianLock> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: GuardianLock.hold)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _c.value = 0;
        widget.onUnlock();
      }
    });

  void _short() {
    if (_c.value > 0.3) return; // كان عم يضغط مطوّل وترك
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(
          content: Text('للكبار: اضغطوا مطوّلاً على القفل 🔒'),
          duration: Duration(seconds: 2)));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'خروج ولي الأمر. اضغط مطوّلاً (يحتاج الرمز السري)',
        excludeSemantics: true,
        onLongPress: widget.onUnlock,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _c.forward(),
          onTapUp: (_) {
            _short();
            _c.reverse();
          },
          onTapCancel: () => _c.reverse(),
          child: SizedBox.square(
            dimension: 48, // أقل حجم لمس
            child: Center(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) => Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.square(
                      dimension: 34,
                      child: CircularProgressIndicator(
                        value: _c.value,
                        strokeWidth: 3,
                        color: widget.color,
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                    Icon(Icons.lock_outline_rounded,
                        size: 18, color: widget.color.withValues(alpha: 0.55)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

/// فقاعة كلام بتنكتب حرف حرف (عبر عم يحكي). [onTyping] true أول ما يبلّش
/// و false لما يخلص (لحركة التمّ). بلا حركة (إعدادات الوصول/الاختبارات) ← النص كامل فوراً.
class TypingSpeechBubble extends StatefulWidget {
  const TypingSpeechBubble(this.text,
      {super.key, this.maxWidth = 220, this.onTyping, this.charMs = 45});
  final String text;
  final double maxWidth;
  final ValueChanged<bool>? onTyping;
  final int charMs;

  @override
  State<TypingSpeechBubble> createState() => _TypingSpeechBubbleState();
}

class _TypingSpeechBubbleState extends State<TypingSpeechBubble>
    with SingleTickerProviderStateMixin {
  late final int _len = widget.text.runes.length;
  late final _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: widget.charMs * _len));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!kidMotionOn(context)) {
      _c.value = 1;
      return;
    }
    widget.onTyping?.call(true);
    _c.forward().whenComplete(() {
      if (mounted) widget.onTyping?.call(false);
    });
  }

  @override
  void dispose() {
    if (_c.isAnimating) widget.onTyping?.call(false);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, _) => SpeechBubble(widget.text,
            maxWidth: widget.maxWidth, typed: (_c.value * _len).round()),
      );
}

class SpeechBubble extends StatelessWidget {
  const SpeechBubble(this.text,
      {super.key,
      this.maxWidth = 220,
      this.sub,
      this.tinted = false,
      this.subColor = kidGrey,
      this.typed});
  final String text;
  final String? sub;
  final double maxWidth;

  /// كم حرف ظاهر (عبر عم يكتب). null = الكل. الفقاعة بتاخد حجم النص كامل من الأول.
  final int? typed;

  /// فقاعة تفكير نعناعية (بدل الأبيض)
  final bool tinted;
  final Color subColor;

  static const _textStyle =
      TextStyle(fontSize: 14, height: 1.3, fontWeight: FontWeight.w700, color: kidInk);

  @override
  Widget build(BuildContext context) => Semantics(
        label: sub == null ? text : '$text $sub',
        excludeSemantics: true,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: tinted
                ? AppColors.primaryLightActive.withValues(alpha: 0.7)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: tinted
                ? null
                : Border.all(color: AppColors.primaryLightActive, width: 1.5),
            boxShadow: tinted ? null : const [
              BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 3)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (typed case final n? when n < text.runes.length)
                Stack(
                  children: [
                    // النص كامل مخفي: بيثبّت حجم الفقاعة وهي عم تنكتب
                    Text(text, style: _textStyle.copyWith(color: Colors.transparent)),
                    Text(String.fromCharCodes(text.runes.take(n)), style: _textStyle),
                  ],
                )
              else
                Text(text, style: _textStyle),
              if (sub != null) ...[
                const SizedBox(height: 2),
                Text(sub!,
                    style: TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        fontWeight: subColor == kidGrey
                            ? FontWeight.w400
                            : FontWeight.w700,
                        color: subColor)),
              ],
            ],
          ),
        ),
      );
}

/// شريط تقدّم متدرّج (تيل ← بنفسجي)
class GradientBar extends StatelessWidget {
  const GradientBar(this.value, {super.key, this.height = 10});
  final double value;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        value: '${(value * 100).round()}%',
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: AppColors.neutralLightActive,
            borderRadius: BorderRadius.circular(height),
          ),
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height),
                gradient: const LinearGradient(colors: [kidTeal, kidPurple]),
              ),
            ),
          ),
        ),
      );
}

/// كونفيتي ثابت (نقاط ونجوم ملوّنة)
class KidConfetti extends StatelessWidget {
  const KidConfetti({super.key, this.count = 18, this.seed = 4});
  final int count, seed;

  static const _colors = [
    AppColors.primary,
    AppColors.secondary,
    AppColors.warning,
    AppColors.error,
    AppColors.success,
    AppColors.secondaryLightActive,
  ];

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: LayoutBuilder(builder: (context, c) {
          final r = Random(seed);
          return Stack(
            children: [
              for (var i = 0; i < count; i++)
                Positioned(
                  left: r.nextDouble() * (c.maxWidth - 12),
                  top: r.nextDouble() * min(c.maxHeight - 12, 260),
                  child: Transform.rotate(
                    angle: r.nextDouble() * pi,
                    child: i % 3 == 0
                        ? Icon(Icons.star_rounded,
                            size: 14, color: _colors[i % _colors.length])
                        : Container(
                            width: 8,
                            height: i.isEven ? 8 : 14,
                            decoration: BoxDecoration(
                              color: _colors[i % _colors.length],
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                  ),
                ),
            ],
          );
        }),
      );
}

/// خلفية Child Mode: تدرّج نعناعي + توهّج تيل ضبابي + لمعات صغيرة
class KidBackground extends StatelessWidget {
  const KidBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primaryLight, AppColors.surface, AppColors.primaryLight],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 80,
              left: -60,
              right: -60,
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
                  child: Container(
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: kidTeal.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ),
            ),
            // النجوم زينة خفيفة على الأطراف (ما تركب على النصوص)
            const Positioned(
                top: 110,
                left: 6,
                child: Opacity(opacity: 0.45, child: Icon(Icons.auto_awesome, size: 14, color: kidPurple))),
            const Positioned(
                top: 170,
                right: 6,
                child: Opacity(opacity: 0.45, child: Icon(Icons.auto_awesome, size: 16, color: kidTeal))),
            const Positioned(
                top: 330,
                left: 6,
                child: Opacity(opacity: 0.45, child: Icon(Icons.auto_awesome, size: 12, color: kidTeal))),
            const Positioned(
                top: 300,
                right: 6,
                child: Opacity(opacity: 0.45, child: Icon(Icons.auto_awesome, size: 12, color: kidPurple))),
            Positioned.fill(child: child),
          ],
        ),
      );
}

/// حبّة صغيرة (نقاط، streak، …)
class KidPill extends StatelessWidget {
  const KidPill(this.text,
      {super.key, this.bg = AppColors.surface, this.fg = kidInk, this.semantic});
  final String text;
  final Color bg, fg;
  final String? semantic;

  @override
  Widget build(BuildContext context) => Semantics(
        label: semantic ?? text,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primaryLightActive),
          ),
          child: Text(text,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w800, color: fg)),
        ),
      );
}

/// إطار مقطّع (للكابشن تحت الحرف)
class DashedBox extends StatelessWidget {
  const DashedBox({super.key, required this.child, this.color = kidTeal});
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DashedPainter(color),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: child,
        ),
      );
}

class _DashedPainter extends CustomPainter {
  const _DashedPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(14)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, min(d + 5, m.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPainter old) => old.color != color;
}

// ===================================================================
// "صديقي المساعد": الأخصائي بيظهر للطفل كشخصية كرتونية لطيفة، مش "Dr."
// ===================================================================

/// شخصية الأخصائي عند الطفل
// TODO: الأخصائي بيختار شخصيته (بومة، دب، نجمة…) والرسومات الحقيقية بدل الإيموجي
class HelperFriend {
  const HelperFriend({required this.name, this.emoji = '🦉', this.photo});

  /// الاسم الأول بس، بدون "Dr." (الطفل بيحكي معه كصديق)
  final String name;
  final String emoji;

  /// صورة الأخصائي (null ← الإيموجي)
  final String? photo;
}

/// صديق الطفل المساعد (null = لسا ما في أخصائي مربوط)
HelperFriend? helperOf(ChildProfile child) {
  final name = therapistFirstNameOf(child);
  if (name == null) return null;
  final req = linkRequests.value[child.name];
  final t = req?.therapist ?? therapistByName(child.therapist);
  return HelperFriend(name: name, photo: t?.photo);
}

/// صورة الصديق الكرتونية: دائرة بنفسجية ناعمة فيها الشخصية + قلب صغير
class HelperAvatar extends StatelessWidget {
  const HelperAvatar({super.key, required this.helper, this.size = 48, this.online = false});
  final HelperFriend helper;
  final double size;
  final bool online;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${helper.name}، صديقك المساعد',
        image: true,
        excludeSemantics: true,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.secondaryLight, AppColors.secondaryLightActive],
                  ),
                  border: Border.all(color: AppColors.surface, width: size > 40 ? 3 : 2),
                ),
                alignment: Alignment.center,
                child: helper.photo == null
                    ? Text(helper.emoji, style: TextStyle(fontSize: size * 0.5))
                    // صورة الأخصائي جوّا حلقة بنفسجية (زي التصميم)
                    : Padding(
                        padding: EdgeInsets.all(size > 40 ? 2 : 1),
                        child: CircleAvatar(
                          radius: size / 2,
                          backgroundColor: AppColors.surface,
                          backgroundImage: photoProvider(helper.photo!),
                        ),
                      ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: online
                    ? Container(
                        width: size * 0.28,
                        height: size * 0.28,
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.surface, width: 2),
                        ),
                      )
                    : Icon(Icons.favorite, size: size * 0.3, color: AppColors.error),
              ),
            ],
          ),
        ),
      );
}

/// زر دائري أبيض صغير (رجوع/إغلاق) بوضع الطفل
class KidRoundButton extends StatelessWidget {
  const KidRoundButton({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: AppColors.surface,
          shape: const CircleBorder(side: BorderSide(color: AppColors.primaryLight)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(dimension: 44, child: Icon(icon, color: kidInk)),
          ),
        ),
      );
}