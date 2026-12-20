import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../models/child_progress.dart';
import '../../models/helper_chat.dart' show clockOnly, nextChildNoteAt, sendChildMessage;
import '../../theme/app_colors.dart';
import '../../widgets/mascot_image.dart' show MascotAnim;
import '../child_switcher_sheet.dart';
import 'kid_widgets.dart';

// ===================================================================
// جوائزي (Child 07 – Rewards): المستوى، العدّادات، الوسام الجاي، الأوسمة
// بفلاتر، وملصقات عبر. + تفاصيل الوسام (07.1 مكسوب / 07.2 مقفل)
// ===================================================================

/// أسماء المستويات
const levelNames = ['مبتدئ', 'مستكشف', 'مُشير', 'نجم الإشارة', 'سوبر مُشير', 'بطل الإشارة', 'أسطورة الإشارة'];

// ألوان التصميم
const _border = AppColors.neutralLightActive;
const _subtle = AppColors.neutralLightHover;
const _muted = AppColors.neutralDark;
const _disabled = AppColors.neutral;
const _mutedBg = AppColors.neutralLight;
const _lockedIcon = AppColors.neutral;
const _purpleSoft = AppColors.secondaryLight;
const _shadow = [BoxShadow(color: Color(0x1A0F6661), blurRadius: 9, offset: Offset(0, 6))];

/// شكل كل وسام: أيقونة (SVG)، إطاره وهو مكسوب، خلفية الدائرة، ولون الأيقونة
typedef BadgeStyle = ({String svg, Color border, Color circle, Color color});

const _badgeStyles = <String, BadgeStyle>{
  'أول إشارة': (svg: 'star', border: Color(0xFFF3D27E), circle: Color(0xFFFFFAED), color: Color(0xFFF5B82E)),
  'نصف الطريق': (svg: 'flag', border: Color(0xFFBFDBFE), circle: Color(0xFFEFF6FF), color: Color(0xFF3B82F6)),
  'بطل الرحلة': (svg: 'award', border: Color(0xFFF3D27E), circle: Color(0xFFFFFAED), color: Color(0xFFE0A100)),
  'صديق المشاعر': (svg: 'heart', border: Color(0xFFF5C2C2), circle: Color(0xFFFCEEEE), color: Color(0xFFE5484D)),
  'قلبي مفتوح': (svg: 'heart', border: Color(0xFFF9C6D8), circle: Color(0xFFFDEEF4), color: Color(0xFFEC4899)),
  'أول قصة': (svg: 'book_open', border: Color(0xFFFDC89A), circle: Color(0xFFFFF3E8), color: Color(0xFFF97316)),
  'قارئ صغير': (svg: 'book', border: Color(0xFFFDC89A), circle: Color(0xFFFFF3E8), color: Color(0xFFEA580C)),
  'نفَس هادئ': (svg: 'cloud', border: Color(0xFFB7E9E7), circle: Color(0xFFE8F8F7), color: Color(0xFF16B8B2)),
  'أعرف الشعور': (svg: 'face_smile', border: Color(0xFFB7E9E7), circle: Color(0xFFE8F8F7), color: Color(0xFF14A6A0)),
  'أول لعبة': (svg: 'gamepad', border: Color(0xFFE3D8F7), circle: _purpleSoft, color: Color(0xFF7A4DDB)),
  'وسام من رفيقي': (svg: 'medal', border: _purpleSoft, circle: _purpleSoft, color: Color(0xFF7A4DDB)),
  '7 أيام': (svg: 'flame', border: Color(0xFFFDC89A), circle: Color(0xFFFFF3E8), color: Color(0xFFF97316)),
};

BadgeStyle badgeStyle(KidBadge b) => _badgeStyles[b.title]!;

Widget _svg(String name, double size, {Color? color}) => SvgPicture.asset(
      'assets/images/badges/$name.svg',
      width: size,
      height: size,
      colorFilter: color == null ? null : ColorFilter.mode(color, BlendMode.srcIn),
    );

Future<T?> _sheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 12, AppSpacing.screen, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(color: _subtle, borderRadius: BorderRadius.circular(3)),
              ),
              const SizedBox(height: 20),
              child,
            ],
          ),
        ),
      ),
    );

BoxDecoration _card({double radius = 20, Color border = _border, double width = 1}) => BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border, width: width),
      boxShadow: _shadow,
    );

/// اسم الأخصائي الأول (لوسام رفيقي والملصقات)، null = ما في
String? _companion(ChildProfile c) {
  final t = c.therapist;
  if (t == null || t.trim().isEmpty) return null;
  final parts = t.replaceFirst('د. ', '').split(' ');
  return parts.first;
}

class RewardsTab extends StatefulWidget {
  const RewardsTab({super.key, required this.child});
  final ChildProfile child;

  @override
  State<RewardsTab> createState() => _RewardsTabState();
}

class _RewardsTabState extends State<RewardsTab> {
  /// الفلتر (null = الكل)
  BadgeGroup? _group;

  ChildProfile get child => widget.child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: progressChanged,
      builder: (context, _, _) {
        final p = progressOf(child);
        final companion = _companion(child);
        final badges = badgesOf(p, companion: companion);
        final earned = badges.where((b) => b.earned).length;
        // أقرب وسام للكسب (أعلى نسبة تقدّم من اللي لسا ما انكسبوا، ومش وسام الأخصائي)
        final pending = badges.where((b) => !b.earned && b.group != BadgeGroup.companion).toList()
          ..sort((a, b) => b.ratio.compareTo(a.ratio));
        final shown = _group == null ? badges : badges.where((b) => b.group == _group).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 16, AppSpacing.screen, 24),
          children: [
            const Text('جوائزي',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 16, height: 1.5, color: kidInk)),
            const SizedBox(height: 16),
            _levelCard(context, p),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _count(_svg('stat_medal', 24), '$earned/${badges.length}', 'أوسمة'),
                  const SizedBox(width: 12),
                  _count(Image.asset('assets/images/stickers/happy.png', width: 24, height: 24),
                      '${stickersUnlocked(p)}/${stickerNames.length}', 'ملصقات'),
                  const SizedBox(width: 12),
                  _count(_svg('stat_check', 24), '${p.activities}', 'أنشطة'),
                ],
              ),
            ),
            if (pending.isNotEmpty) ...[
              const SizedBox(height: 12),
              _nextBadge(context, pending.first),
            ],
            const SizedBox(height: 24),
            const Text('الأوسمة', style: TextStyle(fontSize: 18, height: 1.4, color: kidInk)),
            const Text('اضغط على وسام لتعرف كيف تحصل عليه', style: TextStyle(fontSize: 12, color: _muted)),
            const SizedBox(height: 12),
            _filters(),
            const SizedBox(height: 12),
            for (var r = 0; r < shown.length; r += 2) ...[
              if (r > 0) const SizedBox(height: 12),
              // الكرتين بالصف بنفس الطول (أطولهم)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _badge(context, shown[r])),
                    const SizedBox(width: 12),
                    Expanded(child: r + 1 < shown.length ? _badge(context, shown[r + 1]) : const SizedBox()),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            const Text('ملصقات عبر', style: TextStyle(fontSize: 18, height: 1.4, color: kidInk)),
            Text(
              companion == null
                  ? 'كل نشاط تنهيه يفتح لك ملصقًا جديدًا'
                  : 'كل نشاط تنهيه يفتح لك ملصقًا، ويمكنك أن ترسله إلى $companion',
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
            const SizedBox(height: 12),
            _stickers(context, p, companion),
          ],
        );
      },
    );
  }

  Widget _count(Widget icon, String value, String label) => Expanded(
        child: Semantics(
          label: '$value $label',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
            decoration: _card(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon,
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 16, height: 1.5, color: kidInk)),
                Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _muted)),
              ],
            ),
          ),
        ),
      );

  // ===== المستوى =====

  Widget _levelCard(BuildContext context, ChildProgress p) {
    final level = levelOf(p.points);
    final next = nextLevelPoints(p.points);
    final name = levelNames[(level - 1).clamp(0, levelNames.length - 1)];
    return Semantics(
      button: true,
      label: 'المستوى $level، $name. ${p.points} من $next نقطة. اضغط لترى كل المستويات',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _showLevels(context, p),
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: _card(radius: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('المستوى $level · $name',
                              style: const TextStyle(fontSize: 16, height: 1.5, color: kidInk)),
                          const SizedBox(height: 2),
                          Text('${p.points} / $next نقطة', style: const TextStyle(fontSize: 12, color: _muted)),
                        ],
                      ),
                    ),
                    // عبر ماسك نجمة، وبأعلى مستوى لابس التاج
                    MascotAnim(level >= levelSteps.length ? 'crown' : 'hold_star',
                        still: 'pose_star', size: 68),
                  ],
                ),
                const SizedBox(height: 12),
                GradientBar(p.points / next, height: 10),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _svg('point_star', 16),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text('${p.points} نقطة', style: const TextStyle(fontSize: 13, color: kidInk)),
                    ),
                    _svg('streak_flame', 16),
                    const SizedBox(width: 4),
                    Text('${p.streak} ${p.streak == 1 ? 'يوم' : 'أيام'}',
                        style: const TextStyle(fontSize: 13, color: kidInk)),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right_rounded, size: 20, color: _muted),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLevels(BuildContext context, ChildProgress p) {
    final level = levelOf(p.points);
    _sheet<void>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('المستويات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: kidTitle)),
          const SizedBox(height: 4),
          Text(
              level < levelSteps.length
                  ? 'بقي لك ${nextLevelPoints(p.points) - p.points} نقطة للمستوى ${level + 1}!'
                  : 'وصلت لأعلى مستوى! 🏆',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kidTeal)),
          const SizedBox(height: 12),
          for (var i = 0; i < levelSteps.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: i + 1 == level ? AppColors.primaryLight : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: i + 1 == level ? kidTeal : AppColors.neutralLightActive, width: i + 1 == level ? 2 : 1),
              ),
              child: Row(
                children: [
                  Icon(i + 1 <= level ? Icons.star_rounded : Icons.lock_rounded,
                      color: i + 1 <= level ? AppColors.warning : AppColors.neutral),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('المستوى ${i + 1} · ${levelNames[i]}',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800, color: i + 1 <= level ? kidInk : kidGrey)),
                  ),
                  Text('${levelSteps[i]} نقطة', style: const TextStyle(fontSize: 12, color: kidGrey)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          const Text('كيف تجمع النقاط', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: kidInk)),
          const SizedBox(height: 6),
          const _HowRow('🔤', 'أنهِ درس حرف', '+$pointsPerLesson نقطة'),
          const _HowRow('⭐', 'أنهِ مراجعة', '+$pointsPerReview نقطة'),
        ],
      ),
    );
  }

  // ===== الوسام الجاي =====

  Widget _nextBadge(BuildContext context, KidBadge b) {
    final s = badgeStyle(b);
    return Semantics(
      button: true,
      label: 'الوسام التالي: ${b.title}، ${b.current} من ${b.target}',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showBadgeDetails(context, b),
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: _card(border: _purpleSoft, width: 1.5),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: s.circle, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: _svg(s.svg, 24, color: s.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('الوسام التالي', style: TextStyle(fontSize: 11, color: kidPurple)),
                      Text(b.title, style: const TextStyle(fontSize: 16, height: 1.4, color: kidInk)),
                      const SizedBox(height: 8),
                      GradientBar(b.ratio, height: 7),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text('${b.current.clamp(0, b.target)}/${b.target}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kidTeal)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== الفلاتر =====

  Widget _filters() {
    Widget chip(String label, BadgeGroup? g) {
      final on = _group == g;
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            onTap: () => setState(() => _group = g),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: on ? kidTeal : AppColors.surface,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: on ? kidTeal : _border),
              ),
              child: Text(label, style: TextStyle(fontSize: 12, height: 1.5, color: on ? Colors.white : _muted)),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('الكل', null),
          for (final g in BadgeGroup.values) chip(badgeGroupLabel(g), g),
        ],
      ),
    );
  }

  // ===== الأوسمة =====

  Widget _badge(BuildContext context, KidBadge b) {
    final s = badgeStyle(b);
    final companion = b.group == BadgeGroup.companion;
    final locked = !b.earned;
    // ارتفاع أدنى بس (مش ثابت): مع خط الجهاز الكبير الكرت بيطول بدل ما يطلع overflow
    final box = Container(
      constraints: const BoxConstraints(minHeight: 152),
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      decoration: companion && locked
          ? BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(20))
          : locked
              ? BoxDecoration(
                  color: _mutedBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: _border))
              : _card(border: s.border, width: 1.5),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: locked && !companion ? _subtle : s.circle,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: _svg(s.svg, 24, color: locked && !companion ? _lockedIcon : s.color),
                ),
                const SizedBox(height: 8),
                Text(b.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        fontWeight: FontWeight.w700,
                        color: companion ? kidPurple : (locked ? _muted : kidInk))),
                Text(b.sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: locked ? _disabled : _muted)),
                if (locked && !companion) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: b.ratio,
                      minHeight: 6,
                      backgroundColor: _subtle,
                      color: _lockedIcon,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (locked) PositionedDirectional(end: 0, top: 0, child: _svg('lock', 14)),
        ],
      ),
    );
    return Semantics(
      key: ValueKey('badge-${b.title}'),
      button: true,
      label: '${b.title}، ${b.sub}، ${b.earned ? 'أخدته' : 'مقفل'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showBadgeDetails(context, b),
        // وسام الأخصائي: إطار متقطّع بنفسجي
        child: companion && locked ? CustomPaint(foregroundPainter: const _DashedBorder(), child: box) : box,
      ),
    );
  }

  // ===== ملصقات عبر =====

  Widget _stickers(BuildContext context, ChildProgress p, String? companion) => LayoutBuilder(
        builder: (context, c) {
          const perRow = 5, gap = 12.0;
          final w = ((c.maxWidth - gap * (perRow - 1)) / perRow).floorToDouble();
          final open = stickersUnlocked(p);
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (var i = 0; i < stickerNames.length; i++)
                Semantics(
                  key: ValueKey('sticker-${stickerNames[i]}'),
                  button: true,
                  label: 'ملصق عبر ${i + 1}، ${i < open ? 'مفتوح' : 'مقفل'}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => _showSticker(context, p, i, companion),
                    child: Container(
                      width: w,
                      height: w * 63 / 61,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i < open ? AppColors.background : _subtle,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: i < open ? kidTeal : _border, width: i < open ? 2 : 1),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Opacity(
                            opacity: i < open ? 1 : 0.35,
                            child: Image.asset('assets/images/stickers/${stickerNames[i]}.png',
                                width: w * (i < open ? 50 : 46) / 61, height: w * (i < open ? 50 : 46) / 61),
                          ),
                          if (i >= open)
                            PositionedDirectional(
                              end: 3,
                              top: 3,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
                                alignment: Alignment.center,
                                child: _svg('lock_filled', 14),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );

  void _showSticker(BuildContext context, ChildProgress p, int i, String? companion) {
    final got = i < stickersUnlocked(p);
    _sheet<void>(
      context,
      Builder(
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: got ? 1 : 0.35,
              child: Image.asset('assets/images/stickers/${stickerNames[i]}.png', width: 120, height: 120),
            ),
            const SizedBox(height: 14),
            Text(got ? 'ملصق جديد لك!' : 'ملصق مقفل',
                style: const TextStyle(fontSize: 22, height: 1.3, color: kidInk)),
            const SizedBox(height: 6),
            Text(
              got
                  ? (companion == null ? 'حصلت على هذا الملصق عندما أنهيت نشاطًا.' : 'يمكنك أن ترسله إلى $companion في المحادثة.')
                  : 'أنهِ نشاطًا آخر (درسًا أو قصة أو لعبة) لتفتح هذا الملصق.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, height: 1.45, color: _muted),
            ),
            if (got && companion != null) ...[
              const SizedBox(height: 18),
              KidButton(
                text: 'أرسله إلى $companion',
                leadingIcon: Icons.send_rounded,
                onTap: () {
                  // بيوصل كملاحظة للأخصائي (من حصّة الـ 3 ملاحظات كل 24 ساعة)
                  final sent = sendChildMessage(child, 'ملصق عبر',
                      image: 'assets/images/stickers/${stickerNames[i]}.png');
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(SnackBar(
                        content: Text(sent
                            ? 'أرسلت الملصق إلى $companion'
                            : 'أرسلت ٣ ملاحظات اليوم. جرّب بعد ${clockOnly(nextChildNoteAt(child)!)}')));
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// تفاصيل الوسام: مكسوب (07.1) ← احتفال، مقفل (07.2) ← التقدّم وكيف بينكسب
Future<void> showBadgeDetails(BuildContext context, KidBadge b) {
  final s = badgeStyle(b);
  return _sheet<void>(
    context,
    Stack(
      children: [
        if (b.earned) const Positioned.fill(child: KidConfetti(count: 16, seed: 3)),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 128,
              height: 128,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: b.earned ? s.circle : _mutedBg,
                border: Border.all(color: b.earned ? s.border : _border, width: 3),
              ),
              alignment: Alignment.center,
              child: b.earned ? _svg(s.svg, 52, color: s.color) : _svg('lock_filled', 44, color: _lockedIcon),
            ),
            const SizedBox(height: 16),
            Text(b.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, height: 1.3, color: kidInk)),
            const SizedBox(height: 6),
            Text(b.earned ? b.sub : b.how,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.45, fontWeight: FontWeight.w700, color: _muted)),
            const SizedBox(height: 18),
            if (b.earned)
              const KidPill('حصلت على هذا الوسام! 🎉', bg: AppColors.successLightHover, fg: AppColors.successDark)
            else ...[
              Row(
                children: [
                  Text('${b.current.clamp(0, b.target)} من ${b.target}',
                      style: const TextStyle(fontSize: 12, color: kidTealDark)),
                  const SizedBox(width: 12),
                  Expanded(child: GradientBar(b.ratio, height: 8)),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    Image.asset('assets/images/stickers/idea.png', width: 32, height: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        b.group == BadgeGroup.companion
                            ? 'سيعطيك رفيقك هذا الوسام في الجلسة، انتظره!'
                            : 'كل خطوة تقرّبك من الوسام. أنت قادر على ذلك!',
                        style: const TextStyle(fontSize: 13, height: 1.4, color: kidTealDark),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    ),
  );
}

/// إطار متقطّع (وسام رفيقي وهو مقفل)
class _DashedBorder extends CustomPainter {
  const _DashedBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFD9CCF5)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20)).deflate(0.75));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HowRow extends StatelessWidget {
  const _HowRow(this.emoji, this.text, this.xp);
  final String emoji, text, xp;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 14, color: kidInk))),
            Text(xp, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: kidTeal)),
          ],
        ),
      );
}
