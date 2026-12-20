# Abber 3D mascot — Flutter integration (handoff)

Already done (by Claude in the cloud session):
- Unity project: `C:\Users\HP\Downloads\ABBER` (Unity 6000.3.26f1, URP).
  - Mascot prefab `Assets/Mascot/AbberMascot.prefab`, scene `Assets/Mascot/MascotScene.unity` (only scene in Build Settings).
  - `AbberBridge` GameObject (script `Assets/Mascot/Scripts/AbberFlutterBridge.cs`) receives every Flutter command via
    `postMessage("AbberBridge", "Receive", "<command>")` and sends `ready`, `idle`, `gestureFinished:<name>` back.
  - `fuw-6000.1.0.unitypackage` (flutter_unity_widget_2, Unity 6) already imported → `Assets/FlutterUnityIntegration` + `Flutter` menu.
  - Player settings: IL2CPP, ARMv7+ARM64, portrait, Active Input Handling = Both (restart Unity once).
- Flutter files added: `lib/abber/abber_mascot.dart` (widget + controller), `lib/abber/abber_screen_examples.dart`.

Remaining steps:
1. Move (or copy) the Unity project to `flutter_application_1/unity/ABBER`.
   The fuw exporter hard-codes `<UnityProject>/../../android/unityLibrary`.
   Close Unity first; skip `Library/` when copying (Unity rebuilds it). Reopen it from the new path in Unity Hub.
2. `pubspec.yaml` → dependencies: `flutter_unity_widget_2: ^6000.1.0+1`, then `flutter pub get`.
3. Android:
   - `MainActivity.kt`: `import com.xraph.plugin.flutter_unity_widget.FlutterUnityActivity` and `class MainActivity: FlutterUnityActivity()`.
   - `android/app/build.gradle(.kts)`: `minSdk = 25` (matches Unity), `ndkVersion = "27.2.12479018"`; Java 17, Gradle 8.x / AGP 8.7.2.
   - Don't set `ndk.dir` in `local.properties`.
4. In Unity: `Flutter > Export Android (Release)` → creates `android/unityLibrary` and patches settings.gradle / build.gradle.
5. Use it:
   ```dart
   import 'abber/abber_mascot.dart';
   final abber = AbberMascotController();
   AbberMascot(controller: abber, framing: AbberFraming.full, initialGesture: AbberGesture.welcome);
   abber.play(AbberGesture.cheer);
   abber.hold(AbberGesture.angry);           // keeps pose (Match the Feeling)
   ```
   Test on a real Android device (emulators are not supported well).

Commands (`AbberBridge.Receive`): `gesture:<name>[@seconds]`, `expression:<name>`, `sequence:a,b,c`, `talk:on|off`,
`look:x,y` / `look:`, `bg:#RRGGBB`, `framing:full|face|card|seated`, `idle:on|off`.

Gestures: wave, welcome, bye, thanks, cheer, dance, clap, thumbsUp, encourage, nod, shakeHead, love, hug, sad, angry,
scared, shy, sleepy, worried, breathe, meditate, lookAtMe, think, point, pointLeft, pointUp, pointDown, lookAround.
Expressions: neutral, happy, bigSmile, surprised, sad, thinking, angry, scared, shy, sleepy, love, calm, worried.
