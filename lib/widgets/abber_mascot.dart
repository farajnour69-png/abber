// شخصية عبر (Abber): صور PNG/WebP وحركات GIF (بلا 3D).
//
// الشاشات بتحكي مع [abber] بس (play / hold / sequence / stop)، و MascotView
// (الـ live) بيسمع على [AbberMascotController.cue] وبيبدّل الصورة / الـ GIF.

import 'package:flutter/foundation.dart';

import 'mascot_view.dart';

/// الحركات اللي بيطلبها التطبيق من عبر (كل وحدة إلها صورة أو GIF بـ mascot_image)
enum AbberGesture {
  // greetings
  wave, welcome, bye, thanks,
  // rewards
  cheer, dance, clap, thumbsUp,
  // encouragement
  encourage, nod, shakeHead,
  // feelings
  love, hug, sad, angry, scared, shy, sleepy, worried,
  // calming
  breathe, meditate,
  // teaching / attention
  lookAtMe, think, point, pointLeft, pointUp, pointDown, lookAround,
  // poses from the app screens
  trophy, // holds a gold trophy (lesson done / reward)
  clasp, // hands together at the chest, eyes ^ ^ (proud / try again gently)
  peek, // leans in from the side with a small wave (bottom sheets)
  // feelings & rest
  sleepCloud, // asleep on a cloud (z z)
  wakeUp, // opens the eyes, stretches, waves — then keeps sitting on the cloud
  sitCloud, // awake, sitting on the cloud
  armsCrossed, // angry, arms crossed
  listen, // hand next to the ear
  yawn, // tired yawn
  sitSad, // sitting on the floor, sad
  heartHand, // one hand on the heart
}

/// آخر حركة انطلبت. [tick] بيتغيّر كل مرة، حتى لو نفس الحركة.
typedef AbberCue = ({AbberGesture? gesture, bool held, int tick});

/// أوامر عبر من الشاشات ← MascotView الـ live بيتحرك حسبها
class AbberMascotController {
  /// آخر حركة — MascotView بيسمع عليها
  final cue = ValueNotifier<AbberCue>((gesture: null, held: false, tick: 0));

  void _cue(AbberGesture? g, {bool held = false}) =>
      cue.value = (gesture: g, held: held, tick: cue.value.tick + 1);

  /// حركة مرة وحدة (ردّة فعل قصيرة وبيرجع)
  Future<void> play(AbberGesture g) async => _cue(g);

  /// حركة بتضل لحد الأمر الجاي (شاشات "بيّن شعور")
  Future<void> hold(AbberGesture g, {double seconds = 600}) async => _cue(g, held: true);

  /// بيرجع لوضعه العادي
  Future<void> stop() async => _cue(null);

  /// سلسلة حركات: أول وحدة هي اللي بتبيّن
  Future<void> sequence(List<AbberGesture> gestures) async {
    if (gestures.isNotEmpty) _cue(gestures.first);
  }

  /// فمّه بيتحرك كأنه بيحكي (كان بالـ 3D). بالصور ما في إشي يتغيّر.
  Future<void> talk(bool on) async {}
}

/// عبر واحد بكل التطبيق
final abber = AbberMascotController();

/// المزاج اللي بيشبه الحركة
MascotMood moodForGesture(AbberGesture g) => switch (g) {
      AbberGesture.wave || AbberGesture.welcome || AbberGesture.bye => MascotMood.wave,
      AbberGesture.cheer || AbberGesture.dance || AbberGesture.clap => MascotMood.cheer,
      AbberGesture.trophy => MascotMood.trophy,
      AbberGesture.clasp => MascotMood.gentle,
      AbberGesture.peek => MascotMood.wave,
      AbberGesture.thanks || AbberGesture.love || AbberGesture.hug => MascotMood.hug,
      AbberGesture.thumbsUp || AbberGesture.nod || AbberGesture.lookAtMe => MascotMood.happy,
      AbberGesture.point || AbberGesture.pointLeft || AbberGesture.pointUp ||
      AbberGesture.pointDown => MascotMood.happy,
      AbberGesture.think || AbberGesture.lookAround => MascotMood.thinking,
      AbberGesture.sleepy || AbberGesture.sleepCloud || AbberGesture.yawn => MascotMood.sleepy,
      AbberGesture.wakeUp || AbberGesture.sitCloud || AbberGesture.listen => MascotMood.wave,
      AbberGesture.heartHand => MascotMood.hug,
      _ => MascotMood.gentle, // تشجيع، مشاعر صعبة، تنفّس
    };
