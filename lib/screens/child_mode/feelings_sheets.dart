import 'package:flutter/material.dart';
import '../../models/child_progress.dart';
import '../../theme/app_colors.dart';
import '../../widgets/abber_mascot.dart';
import '../../widgets/feeling_mascot.dart';
import '../../widgets/mascot_image.dart';
import '../../widgets/mascot_view.dart';
import '../child_switcher_sheet.dart';
import 'kid_widgets.dart';

/// حركة عبر لما الطفل يختار شعور (بيعيشه معه)
AbberGesture feelingGesture(Feeling f) => switch (f) {
      Feeling.happy => AbberGesture.cheer,
      Feeling.calm => AbberGesture.meditate,
      Feeling.sad => AbberGesture.sad,
      Feeling.worried => AbberGesture.worried,
      Feeling.angry => AbberGesture.armsCrossed,
      Feeling.tired => AbberGesture.yawn,
    };

/// (الشعور، إيموجي، عنوان، وصف، خلفية، لون الإطار، لون الوصف والشارة)
const feelingCards = <(Feeling, String, String, String, Color, Color, Color)>[
  (Feeling.happy, '😊', 'سعيد', 'أشعر بفرح كبير', AppColors.warningLight,
      AppColors.warningLightActive, AppColors.warningDark),
  (Feeling.calm, '😌', 'هادئ', 'مرتاح وهادئ', AppColors.primaryLight,
      AppColors.primaryLightActive, AppColors.primaryDark),
  (Feeling.sad, '🥺', 'حزين', 'قلبي حزين', kidSoftBlue,
      kidBlueBorder, kidBlue),
  (Feeling.worried, '😟', 'قلق', 'خائف قليلًا', AppColors.secondaryLight,
      AppColors.secondaryLightActive, AppColors.secondary),
  (Feeling.angry, '😤', 'غاضب', 'منزعج', AppColors.errorLight,
      AppColors.errorLightActive, AppColors.error),
  (Feeling.tired, '🥱', 'متعب', 'أريد أن أرتاح', AppColors.neutralLight,
      AppColors.neutralLightActive, AppColors.neutralDark),
];

/// شكل الشيت: المسكوت طالّ من فوق، والكرت الأبيض تحته.
/// [top] = شخصية بدل المسكوت حسب [mood] (كاملة فوق الكرت، مش ورا)
Widget _sheetFrame(BuildContext context,
    {MascotMood? mood, Widget? top, required Widget child}) {
  final maxH = MediaQuery.sizeOf(context).height * 0.94;
  return ConstrainedBox(
    constraints: BoxConstraints(maxHeight: maxH),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // المسكوت فوق الشيت (نصّه التحتاني ورا الكرت). null = عبر جوّا الشيت نفسه
        if (top != null)
          Padding(padding: const EdgeInsets.only(bottom: 4), child: top)
        else if (mood != null)
          Transform.translate(
            offset: const Offset(0, 40),
            child: MascotView(size: 112, mood: mood, live: true),
          )
        else
          const SizedBox(height: 40),
        Flexible(
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen, 12, AppSpacing.screen, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.neutralLightActive,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 18),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Future<T?> _showKidSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      barrierColor: const Color(0x66203A3A),
      builder: builder,
    );

Widget _title(String text) => Text(text,
    textAlign: TextAlign.center,
    style: const TextStyle(
        fontSize: 22, fontWeight: FontWeight.w900, color: kidInk));

Widget _textButton(String text, VoidCallback onTap) => SizedBox(
      height: 48,
      child: TextButton(
        onPressed: onTap,
        child: Text(text,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.neutral)),
      ),
    );

// ===================================================================
// "How do you feel today?"
// ===================================================================

/// null = "Maybe later" (بنسأل مرة تانية لما يفتح Child Mode اليوم)
Future<Feeling?> showFeelingsSheet(BuildContext context, ChildProfile child) =>
    _showKidSheet<Feeling>(context, (_) => _FeelingsSheet(child: child));

class _FeelingsSheet extends StatefulWidget {
  const _FeelingsSheet({required this.child});
  final ChildProfile child;

  @override
  State<_FeelingsSheet> createState() => _FeelingsSheetState();
}

class _FeelingsSheetState extends State<_FeelingsSheet> {
  Feeling? _selected;

  /// كل كبسة بتعيد حركة رفيقي (حتى لو نفس الشعور)
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    return _sheetFrame(
      context,
      // رفيقي كامل فوق النافذة، وبيعيش الشعور اللي بيختاره الطفل
      top: FeelingMascot(
        key: const ValueKey('feelings-mascot'),
        feeling: _selected?.name ?? 'wave',
        size: 140,
        replay: _taps,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _title('كيف حالك اليوم يا ${widget.child.firstName}؟'),
          const SizedBox(height: 6),
          const Text('اضغط على البطاقة التي تشبه شعورك',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.neutral)),
          const SizedBox(height: 18),
          for (var r = 0; r < feelingCards.length; r += 2) ...[
            if (r > 0) const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _card(feelingCards[r])),
                  const SizedBox(width: 12),
                  Expanded(child: _card(feelingCards[r + 1])),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          KidButton(
            text: 'انتهيت',
            icon: Icons.arrow_forward_rounded,
            onTap: _selected == null
                ? null
                : () => Navigator.pop(context, _selected),
          ),
          const SizedBox(height: 4),
          _textButton('لاحقًا', () => Navigator.pop(context)),
        ],
      ),
    );
  }

  Widget _card((Feeling, String, String, String, Color, Color, Color) f) {
    final (feeling, emoji, title, sub, bg, edge, fg) = f;
    final selected = _selected == feeling;
    final negative = negativeFeelings.contains(feeling);
    return Semantics(
      key: ValueKey('feeling-${feeling.name}'),
      button: true,
      selected: selected,
      label: '$title, $sub',
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Material(
              color: bg,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                // رفيقي فوق النافذة بيتحرك بالشعور
                onTap: () => setState(() {
                  _selected = feeling;
                  _taps++;
                }),
                // TODO: ضغطة طويلة ← SignVideoPlayer بإشارة هالشعور
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: selected ? kidTeal : edge,
                        width: selected ? 2.5 : 1.5),
                  ),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Container(
              constraints: const BoxConstraints(minHeight: 76),
              padding: const EdgeInsets.fromLTRB(10, 12, 18, 12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: edge.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    // راس عبر بنفس الشعور (والإيموجي إذا الصورة مش موجودة)
                    child: MascotImage(
                      feelingFace(feeling.name),
                      size: 38,
                      fallback: Text(emoji, style: const TextStyle(fontSize: 22)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(title,
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: selected ? kidTealDark : kidInk)),
                        ),
                        const SizedBox(height: 2),
                        Text(sub,
                            maxLines: 2,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: fg)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // شارة الزاوية: يد الإشارة للمشاعر المريحة، "!" للصعبة
          Positioned(
            right: 8,
            top: 8,
            child: IgnorePointer(
              child: negative
                  ? CircleAvatar(
                      radius: 7,
                      backgroundColor: fg.withValues(alpha: 0.7),
                      child: const Text('!',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Colors.white)),
                    )
                  : Icon(Icons.sign_language,
                      size: 16, color: fg.withValues(alpha: 0.7)),
            ),
          ),
          if (selected)
            const Positioned(
              left: -8,
              top: -10,
              child: IgnorePointer(
                child: CircleAvatar(
                  radius: 13,
                  backgroundColor: AppColors.surface,
                  child: CircleAvatar(
                    radius: 11,
                    backgroundColor: kidTeal,
                    child: Icon(Icons.check, size: 15, color: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ===================================================================
// "Thank you for telling me 💙"
// ===================================================================

enum TopicResult { done, talk, skip }

const topics = <(String, IconData)>[
  ('المدرسة', Icons.backpack_outlined),
  ('البيت', Icons.home_outlined),
  ('أصدقائي', Icons.people_outline),
  ('عائلتي', Icons.favorite_border),
  ('جسمي', Icons.healing_outlined),
  ('شيء آخر', Icons.auto_awesome_outlined),
];

/// [therapistFirstName] null = الطفل مش مربوط بأخصائي (زر Talk ما بيطلع)
Future<TopicResult> showTopicSheet(
  BuildContext context, {
  required CheckIn checkIn,
  String? therapistFirstName,
}) async =>
    await _showKidSheet<TopicResult>(
      context,
      (_) => _TopicSheet(checkIn: checkIn, therapist: therapistFirstName),
    ) ??
    TopicResult.skip;

class _TopicSheet extends StatefulWidget {
  const _TopicSheet({required this.checkIn, this.therapist});
  final CheckIn checkIn;
  final String? therapist;

  @override
  State<_TopicSheet> createState() => _TopicSheetState();
}

class _TopicSheetState extends State<_TopicSheet>
    with SingleTickerProviderStateMixin {
  // الحضن 1.5 ثانية وبعدها بنرجع عالخريطة
  late final _hug = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        Navigator.pop(context, TopicResult.done);
      }
    });
  String? _topic;

  @override
  void dispose() {
    _hug.dispose();
    super.dispose();
  }

  void _done() {
    widget.checkIn.topic = _topic;
    progressChanged.value++;
    _hug.forward();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_hug.isAnimating || _hug.isCompleted) {
      return _sheetFrame(
        context,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MascotView(size: 110, mood: MascotMood.hug, live: true),
              const SizedBox(height: 16),
              _title('أنا هنا معك 💙'),
            ],
          ),
        ),
      );
    }
    return _sheetFrame(
      context,
      mood: MascotMood.gentle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _title('شكرًا لأنك أخبرتني 💙'),
          const SizedBox(height: 4),
          const Text('عن ماذا؟',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: kidGrey)),
          const SizedBox(height: 18),
          for (var r = 0; r < topics.length; r += 3) ...[
            if (r > 0) const SizedBox(height: 10),
            Row(
              children: [
                for (var i = r; i < r + 3; i++) ...[
                  if (i > r) const SizedBox(width: 10),
                  Expanded(child: _topicTile(topics[i])),
                ],
              ],
            ),
          ],
          const SizedBox(height: 20),
          KidButton(text: 'انتهيت', onTap: _topic == null ? null : _done),
          if (widget.therapist != null) ...[
            const SizedBox(height: 10),
            KidButton(
              text: 'تحدّث مع ${widget.therapist}',
              leadingIcon: Icons.chat_bubble_outline_rounded,
              outlined: true,
              background: AppColors.primaryLight,
              onTap: () {
                widget.checkIn.topic = _topic;
                Navigator.pop(context, TopicResult.talk);
              },
            ),
          ],
          const SizedBox(height: 4),
          _textButton('تخطَّ', () => Navigator.pop(context, TopicResult.skip)),
        ],
      ),
    );
  }

  Widget _topicTile((String, IconData) t) {
    final (label, icon) = t;
    final selected = _topic == label;
    return Semantics(
      key: ValueKey('topic-$label'),
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? kidTeal : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        elevation: selected ? 3 : 0,
        shadowColor: kidTeal.withValues(alpha: 0.4),
        child: InkWell(
          onTap: () => setState(() => _topic = label),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 80),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: selected ? kidTeal : AppColors.neutralLightActive,
                  width: 1.5),
            ),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon,
                          size: 26,
                          color: selected
                              ? Colors.white
                              : AppColors.neutralDarkActive),
                      const SizedBox(height: 6),
                      Text(label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: selected ? Colors.white : kidInk)),
                    ],
                  ),
                ),
                if (selected)
                  const Positioned(
                    right: 2,
                    top: 0,
                    child: Icon(Icons.check_circle,
                        size: 18, color: Colors.white),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
