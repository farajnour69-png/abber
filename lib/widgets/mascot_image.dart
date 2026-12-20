import 'package:flutter/material.dart';

import 'abber_mascot.dart' show AbberGesture;
import 'mascot_view.dart';

/// عبر ثابت: شخصيات عبر الرسمية (PNG شفاف بـ assets/images/mascot/):
/// - وجوه `face_*`: happy, calm, content, crying, teary, angry, worried, sleepy, love,
///   hearteyes, laugh, wink, stars, surprised, idea
/// - نص جسم `bust_*`: happy, love, sad, surprised, wink_thumbs
/// - وضعيات `pose_*`: wave, thumbsup, celebrate, trophy, medal, star, gift, present, point,
///   palm, two_hands, breathe, moon, read, reading_cushion, backpack, camera, key, flag,
///   gaming, balloons, mystery_box
/// - السكون: abber_sleep / abber_wake
class MascotImage extends StatelessWidget {
  const MascotImage(this.name, {super.key, required this.size, this.fallback});

  /// اسم الملف بلا .png (مثلاً 'face_teary')
  final String name;

  /// أطول ضلع (الصورة بتنحط جوّا مربع بهالحجم)
  final double size;

  /// إذا الصورة مش موجودة
  final Widget? fallback;

  static String path(String name) => 'assets/images/mascot/$name.png';

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: Image.asset(
          path(name),
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => fallback ?? const SizedBox.shrink(),
        ),
      );
}

/// عبر متحرك: WebP متحرك شفاف بـ assets/images/mascot/webp/
/// idle, wave, hello, cheer, celebrate, dance, clap, jump, laugh, love, blow_kiss, shy, hug_self,
/// thumbs_up, wink_thumb, nod, shake_head, think, confused, worried, wipe_tears, cry, angry,
/// (wake فيه أيقونة غريبة بأوله ← مش مستعمل)
/// surprised, breathe, talk, walk, run, peek, peace, dizzy, excited_fists, trophy, crown, gift,
/// hold_star, balloons, read_book, lie_down, sleep_cloud, sit_cloud, wake
class MascotGif extends StatelessWidget {
  const MascotGif(this.name, {super.key, required this.size, this.fallback});

  /// اسم الملف بلا .webp (مثلاً 'balloons')
  final String name;
  final double size;
  final Widget? fallback;

  static String path(String name) => 'assets/images/mascot/webp/$name.webp';

  @override
  Widget build(BuildContext context) {
    // بنفك الفريمات على قد الحجم المعروض بس (الحركة فيها عشرات الفريمات)
    final px = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        path(name),
        fit: BoxFit.contain,
        cacheHeight: px,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback ?? const SizedBox.shrink(),
      ),
    );
  }
}

/// عبر متحرك بمكان صورة ثابتة: الحركة [anim] (WebP)، والصورة [still] (PNG)
/// لما الحركة مطفية (الاختبارات، أو "تقليل الحركة" بالجهاز) أو الملف مش موجود.
class MascotAnim extends StatelessWidget {
  const MascotAnim(this.anim, {super.key, required this.still, required this.size});

  final String anim, still;
  final double size;

  @override
  Widget build(BuildContext context) {
    final stillImage = MascotImage(still, size: size);
    final on = MascotView.animationsEnabled && !MediaQuery.disableAnimationsOf(context);
    return on ? MascotGif(anim, size: size, fallback: stillImage) : stillImage;
  }
}

/// الحركة المتحركة لكل مزاج (null = صورة ثابتة)
String? mascotGifForMood(MascotMood m) => switch (m) {
      MascotMood.cheer => 'cheer',
      MascotMood.trophy => 'trophy',
      MascotMood.wave => 'wave',
      MascotMood.hug => 'love',
      MascotMood.happy => 'thumbs_up',
      MascotMood.sleepy => 'sleep_cloud',
      MascotMood.idle => 'idle',
      MascotMood.thinking => 'think',
      _ => null,
    };

/// حركة GIF لكل أمر من أوامر عبر (بدل Unity). null = ما في GIF لهالحركة لسا
/// ← بنرجع لحركة المزاج أو للصورة الثابتة.
String? mascotGifForGesture(AbberGesture g) => switch (g) {
      AbberGesture.wave || AbberGesture.welcome => 'wave',
      AbberGesture.bye => 'peace',
      AbberGesture.thanks => 'blow_kiss',
      AbberGesture.cheer => 'cheer',
      AbberGesture.dance => 'dance',
      AbberGesture.clap => 'clap',
      AbberGesture.thumbsUp => 'thumbs_up',
      AbberGesture.encourage => 'wink_thumb',
      AbberGesture.nod => 'nod',
      AbberGesture.shakeHead => 'shake_head',
      AbberGesture.love || AbberGesture.hug => 'love',
      AbberGesture.shy => 'shy',
      AbberGesture.worried => 'worried',
      AbberGesture.scared => 'surprised',
      AbberGesture.sad => 'wipe_tears',
      AbberGesture.sleepy || AbberGesture.yawn || AbberGesture.sleepCloud => 'sleep_cloud',
      AbberGesture.sitCloud || AbberGesture.wakeUp => 'sit_cloud',
      AbberGesture.trophy => 'trophy',
      AbberGesture.peek => 'peek',
      AbberGesture.angry || AbberGesture.armsCrossed => 'angry',
      AbberGesture.think || AbberGesture.lookAround => 'think',
      AbberGesture.breathe || AbberGesture.meditate => 'breathe',
      AbberGesture.lookAtMe => 'talk', // بيحكي وبيشرح بإيده
      AbberGesture.listen => 'hello',
      AbberGesture.clasp => 'excited_fists',
      AbberGesture.sitSad => 'cry',
      AbberGesture.heartHand => 'hug_self',
      _ => null,
    };

/// الصورة اللي بتمثّل المزاج (الوجه لحال للأحجام الصغيرة)
String mascotImageForMood(MascotMood m, {bool head = false}) {
  if (head) {
    return switch (m) {
      MascotMood.gentle => 'face_calm',
      MascotMood.hug => 'face_hearteyes',
      MascotMood.sleepy => 'face_sleepy',
      MascotMood.thinking => 'face_idea',
      MascotMood.cheer || MascotMood.trophy => 'face_laugh',
      _ => 'face_happy',
    };
  }
  return switch (m) {
    MascotMood.idle => 'bust_happy',
    MascotMood.happy => 'pose_thumbsup',
    MascotMood.thinking => 'face_idea',
    MascotMood.cheer => 'pose_celebrate',
    MascotMood.wave => 'pose_wave',
    MascotMood.gentle => 'bust_wink_thumbs',
    MascotMood.hug => 'bust_love',
    MascotMood.trophy => 'pose_trophy',
    MascotMood.sleepy => 'pose_moon',
  };
}

/// وجه عبر لكل شعور (كروت المشاعر، التقارير، اللعبة)
/// 'happy' 'calm' 'sad' 'worried' 'angry' 'tired' + باللعبة 'love' 'scared' 'shy'
String feelingFace(String feeling) => switch (feeling) {
      'happy' => 'face_happy',
      'calm' => 'face_calm',
      'sad' => 'face_teary',
      'worried' => 'face_worried',
      'angry' => 'face_angry',
      'tired' => 'face_sleepy',
      'love' => 'face_hearteyes',
      'scared' => 'face_surprised',
      'shy' => 'face_content',
      _ => 'face_happy',
    };

/// مسار وجه الشعور (لـ Image.asset)
String feelingFacePath(String feeling) => MascotImage.path(feelingFace(feeling));

/// عبر بجسمه كامل (أو نصه) لكل شعور، للشخصية الكبيرة اللي بتعيش الشعور
String feelingBody(String feeling) => switch (feeling) {
      'happy' => 'bust_happy',
      'sad' => 'bust_sad',
      'love' => 'bust_love',
      'scared' => 'bust_surprised',
      'calm' => 'pose_breathe',
      'tired' => 'pose_moon',
      'wave' => 'pose_wave',
      final f => feelingFace(f), // غضب، قلق، خجل: الوجه بيعبّر أوضح
    };
