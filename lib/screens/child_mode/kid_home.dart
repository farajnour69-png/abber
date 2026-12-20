import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../models/child_progress.dart';
import '../../theme/app_colors.dart';
import '../../widgets/mascot_image.dart' show MascotGif;
import '../child_switcher_sheet.dart';
import 'kid_stories.dart';
import 'kid_widgets.dart';

// ===================================================================
// الرئيسية بوضع الطفل (من التصميم: Child 02 – Home): حكايات، يلا نلعب، رحلتي
// ===================================================================

const _mascot = 'assets/images/mascot';

/// صورة عبر بمربع أبيض (رسمة الكرت)
class _Art extends StatelessWidget {
  const _Art(this.asset, {this.anim});
  final String asset;

  /// حركة عبر (WebP) بدل الصورة الثابتة، null = ثابتة
  final String? anim;
  static const size = 80.0;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 2, offset: Offset(0, 1))],
        ),
        child: anim == null || !kidMotionOn(context)
            ? Image.asset(asset, fit: BoxFit.contain)
            : MascotGif(anim!, size: size - 12, fallback: Image.asset(asset, fit: BoxFit.contain)),
      );
}

/// كرت كبير بالرئيسية (لون فاتح + دائرة بالخلفية + رسمة + عنوان)
class _HomeCard extends StatelessWidget {
  const _HomeCard({
    required this.title,
    required this.art,
    this.anim,
    required this.bg,
    required this.blob,
    required this.titleColor,
    required this.onTap,
    required this.child,
  });
  final String title, art;
  final String? anim;
  final Color bg, blob, titleColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: title,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                PositionedDirectional(
                  end: -24,
                  bottom: -24,
                  child: Container(
                    width: 124,
                    height: 128,
                    decoration: BoxDecoration(color: blob, shape: BoxShape.circle),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 116),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: TextStyle(fontSize: 24, height: 1.25, color: titleColor)),
                              const SizedBox(height: 4),
                              child,
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _Art(art, anim: anim),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class KidHomeView extends StatelessWidget {
  const KidHomeView({
    super.key,
    required this.child,
    required this.onOpenJourney,
    required this.onExit,
    this.onChat,
    this.chatBadge = false,
  });
  final ChildProfile child;
  final VoidCallback onOpenJourney, onExit;

  /// من 10 سنين: المحادثة من أيقونة فوق (مش من البار التحتاني)، null = ما في
  final VoidCallback? onChat;

  /// في رسالة جديدة من الأخصائي
  final bool chatBadge;

  Widget _chatButton() => Semantics(
        button: true,
        label: 'المحادثة',
        excludeSemantics: true,
        child: Material(
          color: AppColors.surface,
          shape: const CircleBorder(side: BorderSide(color: AppColors.primaryLight)),
          child: InkWell(
            key: const ValueKey('kid-chat-button'),
            customBorder: const CircleBorder(),
            onTap: onChat,
            child: SizedBox.square(
              dimension: 48,
              child: Badge(
                isLabelVisible: chatBadge,
                smallSize: 9,
                backgroundColor: kidBlue,
                alignment: AlignmentDirectional.topEnd,
                child: const Icon(Icons.chat_rounded, size: 24, color: kidBlue),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = progressOf(child);
    final total = journeyItems.length;
    final pct = total == 0 ? 0.0 : p.completedLetters / total;
    final journeyLine = switch (pct) {
      0 => 'هيا نبدأ الطريق!',
      < 0.5 => 'أنت تتقدّم في الطريق 💪',
      < 1 => 'أنهيت نصف الطريق',
      _ => 'أنهيت الطريق كله! 🏆',
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        // المحادثة (من 10 سنين) يمين، وقفل ولي الأمر يسار (زي التصميم)
        Row(
          children: [
            if (onChat != null) _chatButton(),
            const Spacer(),
            GuardianLock(onUnlock: onExit),
          ],
        ),
        Row(
          children: [
            Image.asset('$_mascot/pose_wave.png', width: 100, height: 108, cacheWidth: 300),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('مرحبًا يا ${child.firstName}!',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kidTitle)),
                  const Text('هيا نكمل الرحلة!', style: TextStyle(fontSize: 13, color: AppColors.primaryActive)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _HomeCard(
          title: 'حكايات',
          art: '$_mascot/pose_reading_cushion.png',
          anim: 'read_book',
          bg: AppColors.errorLight.withValues(alpha: 0.5),
          blob: const Color(0x1AFD8041),
          titleColor: AppColors.warningDarker,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoriesScreen(child: child))),
          child: const Text('قصص عن المشاعر والمواقف اليومية',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.warningDarker)),
        ),
        const SizedBox(height: 16),
        _HomeCard(
          title: 'هيا نلعب',
          art: '$_mascot/pose_gaming.png',
          bg: AppColors.secondaryLight.withValues(alpha: 0.6),
          blob: AppColors.secondary.withValues(alpha: 0.1),
          titleColor: AppColors.secondaryDarkHover,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GamesScreen(child: child))),
          child: Text(kidGamesLine,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.secondaryDarkHover)),
        ),
        const SizedBox(height: 16),
        _HomeCard(
          title: 'رحلتي',
          art: '$_mascot/pose_flag.png',
          anim: 'walk',
          bg: AppColors.primaryLightActive.withValues(alpha: 0.4),
          blob: AppColors.primaryDark.withValues(alpha: 0.1),
          titleColor: kidTitle,
          onTap: onOpenJourney,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                    value: pct, minHeight: 10, backgroundColor: AppColors.surface, color: AppColors.primaryDark),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                      child: Text(journeyLine, style: const TextStyle(fontSize: 11, color: AppColors.primaryDark))),
                  Text('${(pct * 100).round()}%', style: const TextStyle(fontSize: 11, color: AppColors.primaryDark)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ===================================================================
// البار التحتاني (Child Nav): الرئيسية، جوائزي، ملفي
// ===================================================================

class KidNavBar extends StatelessWidget {
  const KidNavBar({super.key, required this.tab, required this.onTab, required this.chat, this.chatBadge = false});

  /// 0 الرئيسية، 1 جوائزي، 2 المحادثة، 3 ملفي
  final int tab;
  final ValueChanged<int> onTab;
  final bool chat, chatBadge;

  Widget _item(int i, String label, Widget icon, Color soft) {
    final on = tab == i;
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: on ? null : () => onTab(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: on ? null : soft,
                    gradient: on
                        ? const LinearGradient(
                            begin: Alignment.bottomLeft,
                            end: Alignment.topRight,
                            colors: [Color(0xFF006A66), Color(0xFF18B5AE), Color(0xFFA7E0DD)],
                          )
                        : null,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: on
                        ? [BoxShadow(color: kidTeal.withValues(alpha: 0.35), blurRadius: 7, offset: const Offset(0, 6))]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: icon,
                ),
                const SizedBox(height: 4),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: on ? AppColors.primaryDark : kidGrey)),
                const SizedBox(height: 4),
                Container(
                  width: 18,
                  height: 4,
                  decoration: BoxDecoration(
                    color: on ? kidTeal : Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Container(
          // 8 فوق: مسافة بين آخر المحتوى والبار
          margin: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.neutralLight),
            boxShadow: const [BoxShadow(color: Color(0x240F5E59), blurRadius: 12, offset: Offset(0, 8))],
          ),
          child: Row(
            children: [
              _item(0, 'الرئيسية', SvgPicture.asset('assets/images/kid_nav/home.svg', width: 28, height: 28),
                  AppColors.primaryLight),
              // المحادثة (من 10 سنين) صارت أيقونة فوق بالرئيسية، مش تاب
              _item(1, 'جوائزي', SvgPicture.asset('assets/images/kid_nav/gift_box.svg', width: 28, height: 28),
                  AppColors.warningLight),
              _item(3, 'ملفي', SvgPicture.asset('assets/images/kid_nav/child_avatar.svg', width: 28, height: 28),
                  AppColors.neutralLight),
            ],
          ),
        ),
      );
}
