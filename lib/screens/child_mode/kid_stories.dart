import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../models/helper_chat.dart' show therapistActivities, therapistActivityOn;
import '../child_switcher_sheet.dart';
import 'coloring_game.dart';
import 'kid_games.dart';
import 'kid_widgets.dart';

// ===================================================================
// حكايات + يلا نلعب (من التصميم: Child 04 – Stories، Child 05 – Games)
// ===================================================================

const _mascot = 'assets/images/mascot';

/// قصة بالإشارة: مشاهد (رسمة + جملة + الراوي بالإشارة) وبعدها سؤال
class KidStory {
  const KidStory({required this.id, required this.title, required this.about, required this.feeling, required this.icon});
  final String id, title, about, feeling, icon;
}

const kidStories = [
  KidStory(
    id: 'layla',
    title: 'ليلى والسمّاعة الزرقاء',
    about: 'قصة عن الخجل، وكيف نفخر بأنفسنا',
    feeling: 'الخجل',
    icon: '$_mascot/pose_reading_cushion.png',
  ),
  KidStory(
    id: 'cloud',
    title: 'الغيمة التي تكبر',
    about: 'قصة عن الغضب، وكيف نهدّئ أنفسنا',
    feeling: 'الغضب',
    icon: '$_mascot/face_angry.png',
  ),
];

/// لعبة مشاعر
class KidGame {
  const KidGame(this.id, this.title, this.about, this.minutes, this.tag);
  final String id, title, about, tag;
  final int minutes;
}

const kidGames = [
  KidGame('know_feeling', 'اعرف الشعور', 'خمّن شعور رفيقي، ثم أخبرنا بما تشعر', 3, '3 جولات'),
  KidGame('cloud', 'الغيمة', 'تنفّس ببطء حتى تصغر الغيمة', 3, 'تمرين تنفّس'),
];

/// نشاط خاص بالأخصائي (مش بـ kidGames، بيظهر بس لما يفعّله)
const _coloringGame = KidGame('coloring', 'لوّن الأشكال', 'لوّن الشكل وخلّي اللون جوّا الخط', 5, '6 أشكال');

/// "2 ألعاب عن المشاعر" بكرت الرئيسية
String get kidGamesLine => switch (kidGames.length) {
      1 => 'لعبة عن المشاعر',
      2 => 'لعبتان عن المشاعر',
      final n => '$n ألعاب عن المشاعر',
    };

void _openStory(BuildContext context, ChildProfile child, String id) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => StoryPlayerScreen(child: child, storyId: id)));

/// هيدر صفحات الطفل: زر رجوع + عنوان بالنص
class _KidHeader extends StatelessWidget {
  const _KidHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
        child: Row(
          children: [
            KidRoundButton(icon: Icons.chevron_left_rounded, label: 'رجوع', onTap: () => Navigator.pop(context)),
            Expanded(
              child: Text(title,
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppColors.textDark)),
            ),
            const SizedBox(width: 44),
          ],
        ),
      );
}

/// ألوان Child Button من الديزاين سيستم (Figma 2779:13592): (خلفية، نص)
enum KidButtonColor {
  teal(Color(0xFF0D6E6B), Colors.white),
  purple(Color(0xFF7A4DDB), Colors.white),
  orange(Color(0xFFEA580C), Color(0xFF351000));

  const KidButtonColor(this.bg, this.fg);
  final Color bg, fg;
}

/// Child Button: حبّة ارتفاعها 56، بادينغ 20، نص 14 SemiBold + أيقونة تشغيل
/// (زر "العب" / "شاهد القصة")
Widget _playButton(String text, KidButtonColor c, VoidCallback onTap) => Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      child: Material(
        color: c.bg,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.fg)),
                  const SizedBox(width: 4),
                  Icon(Icons.play_arrow_rounded, color: c.fg),
                ],
              ),
            ),
          ),
        ),
      ),
    );

Widget _tag(String text, Color fg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: AppColors.surface.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(fontSize: 11, color: fg)),
    );

// ===================================================================
// حكايات
// ===================================================================

class StoriesScreen extends StatelessWidget {
  const StoriesScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    final featured = kidStories.first;
    return Scaffold(
      body: KidBackground(
        child: SafeArea(
          child: Column(
            children: [
              const _KidHeader('حكايات'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  children: [
                    const Text('قصص قصيرة بالإشارة عن المشاعر وعن يومنا.',
                        style: TextStyle(fontSize: 13, color: kidGrey)),
                    const SizedBox(height: 14),
                    // القصة المميّزة
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppColors.warningLightActive, AppColors.warningLight]),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [BoxShadow(color: Color(0x1AA23F00), blurRadius: 12, offset: Offset(0, 6))],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(featured.title,
                                    style: const TextStyle(
                                        fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.warningDarker)),
                                const SizedBox(height: 4),
                                Text(featured.about, style: const TextStyle(fontSize: 13, color: AppColors.warningDarker)),
                                const SizedBox(height: 8),
                                Wrap(spacing: 6, children: [
                                  _tag('دقيقة ونصف', AppColors.warningDarker),
                                  _tag('بالإشارة 🤟', AppColors.warningDarker),
                                ]),
                                const SizedBox(height: 10),
                                _playButton('شاهد القصة', KidButtonColor.orange,() => _openStory(context, child, featured.id)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Image.asset(featured.icon, width: 110, height: 120, fit: BoxFit.contain),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Expanded(
                            child: Text('كل القصص', style: TextStyle(fontSize: 17, color: AppColors.textDark))),
                        Text(kidStories.length == 2 ? 'قصتان' : '${kidStories.length} قصص',
                            style: const TextStyle(fontSize: 12, color: kidGrey)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final s in kidStories.skip(1))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Material(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _openStory(context, child, s.id),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.neutralLightActive),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                        color: AppColors.errorLight, borderRadius: BorderRadius.circular(12)),
                                    child: Image.asset(s.icon),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(s.title, style: const TextStyle(fontSize: 15, color: AppColors.textDark)),
                                        Text('دقيقة ونصف • ${s.feeling}',
                                            style: const TextStyle(fontSize: 12, color: kidGrey)),
                                      ],
                                    ),
                                  ),
                                  const CircleAvatar(
                                    radius: 16,
                                    backgroundColor: AppColors.neutralLight,
                                    child: Icon(Icons.play_arrow_rounded, color: kidGrey),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================================================================
// يلا نلعب
// ===================================================================

class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key, required this.child});
  final ChildProfile child;

  Widget _game(BuildContext context, KidGame g,
          {required List<Color> colors,
          required Color fg,
          required Widget art,
          required Widget Function() open,
          String? badge}) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors),
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(color: Color(0x1A0F6661), blurRadius: 9, offset: Offset(0, 6))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (badge != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(badge, style: const TextStyle(fontSize: 11, color: AppColors.primaryDark)),
                        const SizedBox(width: 4),
                        const Icon(Icons.favorite, size: 14, color: Color(0xFFE85A9C)),
                      ]),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(g.title, style: TextStyle(fontSize: 16, color: fg)),
                  Text(g.about, style: TextStyle(fontSize: 13, color: fg)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // Figma Child 05: كل أزرار «العب» Teal
                      _playButton('العب', KidButtonColor.teal,
                          () => Navigator.push(context, MaterialPageRoute(builder: (_) => open()))),
                      _tag('${g.minutes} دقائق', fg),
                      _tag(g.tag, fg),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
              alignment: Alignment.center,
              child: art,
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: KidBackground(
          child: SafeArea(
            child: Column(
              children: [
                const _KidHeader('هيا نلعب'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    children: [
                      const Text('ألعاب صغيرة تساعدك على فهم مشاعرك.', style: TextStyle(fontSize: 13, color: kidGrey)),
                      const SizedBox(height: 16),
                      _game(
                        context,
                        kidGames[0],
                        colors: const [AppColors.secondaryLightActive, AppColors.secondaryLight],
                        fg: AppColors.secondaryDarkHover,
                        open: () => KnowFeelingGameScreen(child: child),
                        art: Row(mainAxisSize: MainAxisSize.min, children: [
                          for (final f in ['face_happy', 'face_teary', 'face_angry'])
                            Image.asset('$_mascot/$f.png', width: 28, height: 28),
                        ]),
                      ),
                      const SizedBox(height: 16),
                      _game(
                        context,
                        kidGames[1],
                        colors: const [AppColors.primaryLightActive, AppColors.primaryLight],
                        fg: AppColors.primaryDark,
                        open: () => CloudBreathingScreen(child: child),
                        badge: 'مقترحة لك',
                        art: Image.asset('$_mascot/pose_breathe.png', width: 80, height: 80),
                      ),
                      // نشاط خاص: بيظهر بس لما الأخصائي يفعّله من ملف الطفل
                      ValueListenableBuilder(
                        valueListenable: therapistActivities,
                        builder: (context, _, _) => !therapistActivityOn(child.name, 'coloring')
                            ? const SizedBox.shrink()
                            : Padding(
                                key: const ValueKey('game-coloring'),
                                padding: const EdgeInsets.only(top: 16),
                                child: _game(
                                  context,
                                  _coloringGame,
                                  colors: const [AppColors.warningLightActive, AppColors.warningLight],
                                  fg: AppColors.warningDarker,
                                  open: () => ColoringGameScreen(child: child),
                                  badge: 'من صديقك المساعد',
                                  art: const Icon(Icons.palette_rounded, size: 56, color: AppColors.warningDark),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
