import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_colors.dart';
import '../../widgets/abber_mascot.dart';
import '../../widgets/mascot_view.dart';
import 'kid_widgets.dart';

// ===================================================================
// تلميحات الطفل (نص بس، بدون صوت): الشاشة بتغمق إلا الزر المقصود،
// عبر بيأشّر عليه، وفقاعة نص قصيرة. كل تلميح مرة وحدة لكل طفل.
// ===================================================================

/// الاختبارات بتطفيها (إلا اختبارات التلميحات)
bool kidTipsEnabled = true;

/// التلميحات اللي انشافت: اسم الطفل ← ids
// TODO: Firestore / shared_preferences (هلق بالذاكرة، بترجع مع كل دخول للحساب)
final kidTipsSeen = <String, Set<String>>{};

void resetKidTips() => kidTipsSeen.clear();

bool kidTipSeen(String childName, String id) =>
    kidTipsSeen[childName]?.contains(id) ?? false;

/// بيعرض التلميح إذا ما انشاف قبل. true = الطفل كبس على الزر المقصود
/// (فالشاشة بتكمّل نفس الشي اللي كان رح يصير لو كبسه).
/// [mustTapTarget]: ما بيختفي إلا لما يكبس الزر (لأول حرف بس).
Future<bool> showKidTip(
  BuildContext context, {
  required String childName,
  required String id,
  required String text,
  GlobalKey? target,
  AbberGesture gesture = AbberGesture.pointDown,
  bool mustTapTarget = false,
}) async {
  if (!kidTipsEnabled || kidTipSeen(childName, id)) return false;
  if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
  kidTipsSeen.putIfAbsent(childName, () => {}).add(id);

  Rect? rect;
  final box = target?.currentContext?.findRenderObject();
  if (box is RenderBox && box.attached && box.hasSize) {
    rect = box.localToGlobal(Offset.zero) & box.size;
  }
  HapticFeedback.mediumImpact(); // انتباه للطفل الأصم
  abber.play(gesture);
  final r = await Navigator.of(context).push<bool>(PageRouteBuilder(
    opaque: false,
    transitionDuration: const Duration(milliseconds: 250),
    reverseTransitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (_, a, _) => FadeTransition(
      opacity: a,
      child: _KidTipOverlay(
        text: text,
        target: rect,
        gesture: gesture,
        // إذا الزر مش ظاهر ما منحبس الطفل
        mustTapTarget: mustTapTarget && rect != null,
      ),
    ),
  ));
  return r == true;
}

/// بيعرض التلميح على [child] أول ما الشاشة تخلص حركة الدخول
class KidTipAnchor extends StatefulWidget {
  const KidTipAnchor({
    super.key,
    required this.childName,
    required this.id,
    required this.text,
    required this.child,
    this.gesture = AbberGesture.pointDown,
  });

  final String childName, id, text;
  final AbberGesture gesture;
  final Widget child;

  @override
  State<KidTipAnchor> createState() => _KidTipAnchorState();
}

class _KidTipAnchorState extends State<KidTipAnchor> {
  final _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (!kidTipsEnabled || kidTipSeen(widget.childName, widget.id)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final a = ModalRoute.of(context)?.animation;
      if (a == null || a.isCompleted) return _show();
      void listener(AnimationStatus s) {
        if (s != AnimationStatus.completed) return;
        a.removeStatusListener(listener);
        _show();
      }
      a.addStatusListener(listener);
    });
  }

  void _show() {
    if (!mounted) return;
    showKidTip(context,
        childName: widget.childName,
        id: widget.id,
        text: widget.text,
        target: _key,
        gesture: widget.gesture);
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(key: _key, child: widget.child);
}

const _scrim = Color(0xC0142A2A);

class _KidTipOverlay extends StatefulWidget {
  const _KidTipOverlay({
    required this.text,
    required this.target,
    required this.gesture,
    required this.mustTapTarget,
  });

  final String text;
  final Rect? target;
  final AbberGesture gesture;
  final bool mustTapTarget;

  @override
  State<_KidTipOverlay> createState() => _KidTipOverlayState();
}

class _KidTipOverlayState extends State<_KidTipOverlay>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (kidMotionOn(context) && !_pulse.isAnimating) _pulse.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _close(bool tappedTarget) => Navigator.pop(context, tappedTarget);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final screen = Offset.zero & size;
    final t = widget.target?.intersect(screen);
    final hole = t == null || t.isEmpty ? null : t.inflate(8);

    // الفقاعة بالمكان الأوسع (تحت أو فوق الزر)، وإذا ما في مكان تحت الشاشة
    double? top, bottom;
    if (hole != null) {
      final below = size.height - hole.bottom - pad.bottom - 16;
      final above = hole.top - pad.top - 16;
      if (below >= above && below >= 170) {
        top = hole.bottom + 16;
      } else if (above >= 170) {
        bottom = size.height - hole.top + 16;
      } else {
        bottom = pad.bottom + 24;
      }
    }

    final card = _card();
    return PopScope(
      // زر الرجوع بيسكّر التلميح (ما بيطلّع من الشاشة)
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(false);
      },
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.mustTapTarget ? null : () => _close(false),
                child: CustomPaint(painter: _ScrimPainter(hole)),
              ),
            ),
            if (hole != null) ...[
              Positioned.fromRect(
                rect: hole,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, _) => Transform.scale(
                      scale: 1 + 0.04 * _pulse.value,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.6 + 0.4 * _pulse.value),
                              width: 4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: hole,
                child: Semantics(
                  button: true,
                  label: widget.text,
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: const ValueKey('kid-tip-target'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _close(true),
                  ),
                ),
              ),
            ],
            if (hole == null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  child: card,
                ),
              )
            else
              Positioned(
                left: AppSpacing.screen,
                right: AppSpacing.screen,
                top: top,
                bottom: bottom,
                child: Align(
                  alignment: top != null ? Alignment.topCenter : Alignment.bottomCenter,
                  child: card,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card() => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                MascotView(size: 72, mood: MascotMood.happy, live: true, gesture: widget.gesture),
                const SizedBox(width: 10),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Text(widget.text,
                          style: const TextStyle(
                              fontSize: 18,
                              height: 1.35,
                              fontWeight: FontWeight.w800,
                              color: kidInk)),
                    ),
                  ),
                ),
              ],
            ),
            if (!widget.mustTapTarget) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: 180,
                child: KidButton(text: 'فهمت 👍', onTap: () => _close(false)),
              ),
            ],
          ],
        ),
      );
}

/// الغمقة مع فتحة حوالين الزر
class _ScrimPainter extends CustomPainter {
  const _ScrimPainter(this.hole);
  final Rect? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (hole != null) {
      path.addRRect(RRect.fromRectAndRadius(hole!, const Radius.circular(24)));
    }
    canvas.drawPath(path, Paint()..color = _scrim);
  }

  @override
  bool shouldRepaint(_ScrimPainter old) => old.hole != hole;
}
