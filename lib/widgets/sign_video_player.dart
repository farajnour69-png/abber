import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../models/sign_clips.dart';
import '../theme/app_colors.dart';
import 'sign_clip_player.dart';
import 'sign_image.dart';

/// مسار فيديو إشارة: `assets/videos/signs/<word>.mp4`
String signVideo(String word) => 'assets/videos/signs/$word.mp4';

/// أوامر من برّا للمشغّل: "⟳ Watch Again" و "🐢 Slow (0.5x)" و "Need a hint?"
class SignVideoController extends ChangeNotifier {
  SignVideoController({bool slowMotion = false}) : _slow = slowMotion;

  bool _slow;
  int _restarts = 0;

  bool get slowMotion => _slow;

  /// كل ما يزيد، المشغّل بيرجع للأول وبيشتغل
  int get restartCount => _restarts;

  set slowMotion(bool v) {
    if (v == _slow) return;
    _slow = v;
    notifyListeners();
  }

  void restart() {
    _restarts++;
    notifyListeners();
  }

  /// للتلميح: بطيء ومن الأول
  void replaySlow() {
    _slow = true;
    restart();
  }
}

/// مشغّل فيديو إشارة: كرت مدوّر 16:9، زر تشغيل أبيض لما يكون واقف،
/// والكبس بيشغّل/بيوقّف. إذا الفيديو مش موجود أو ما اشتغل بيعرض
/// placeholder (تدرّج تيل + أيقونة طفل) وما بيكرش أبداً.
class SignVideoPlayer extends StatefulWidget {
  const SignVideoPlayer({
    super.key,
    required this.assetPath,
    this.controller,
    this.autoPlay = false,
    this.loop = false,
    this.slowMotion = false,
    this.compact = false,
    this.semanticLabel = 'فيديو الإشارة',
    this.fallbackImage,
  });

  final String assetPath;
  final SignVideoController? controller;
  final bool autoPlay, loop;

  /// بيُستعمل إذا ما في [controller]
  final bool slowMotion;

  /// صورة مصغّرة (بالشبكات)
  final bool compact;

  final String semanticLabel;

  /// صورة بديلة إذا الفيديو مش موجود (وإذا هي كمان مش موجودة ← الأيقونة)
  final String? fallbackImage;

  /// مقاطع يوتيوب (sign_clips.dart) لما الفيديو المحلي مش موجود.
  /// الاختبارات بتطفيها (المشغّل WebView).
  static bool youtubeEnabled = true;

  @override
  State<SignVideoPlayer> createState() => SignVideoPlayerState();
}

class SignVideoPlayerState extends State<SignVideoPlayer> {
  VideoPlayerController? _video;

  /// مقطع يوتيوب (لما الفيديو المحلي مش موجود)
  SignClip? _clip;
  bool _failed = false;
  int _lastRestart = 0;

  // تشغيل وهمي لما ما في فيديو (عشان الكبس يبيّن إنه "عم يشتغل")
  bool _demoPlaying = false;
  Timer? _demoTimer;

  bool get _slow => widget.controller?.slowMotion ?? widget.slowMotion;

  /// الـ placeholder ظاهر؟ (مفيد بالاختبارات)
  bool get showingPlaceholder => _video == null;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onCommand);
    _lastRestart = widget.controller?.restartCount ?? 0;
    _load();
  }

  @override
  void didUpdateWidget(covariant SignVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget;
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_onCommand);
      widget.controller?.addListener(_onCommand);
    }
    if (old.assetPath != widget.assetPath) {
      _disposeVideo();
      _clip = null;
      _failed = false;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      // بنتأكد إن الفيديو موجود بالـ assets قبل ما نفتحه
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      if (!manifest.listAssets().contains(widget.assetPath)) {
        throw StateError('missing ${widget.assetPath}');
      }
      final video = VideoPlayerController.asset(widget.assetPath);
      await video.initialize();
      if (!mounted) {
        await video.dispose();
        return;
      }
      await video.setLooping(widget.loop);
      await video.setPlaybackSpeed(_slow ? 0.5 : 1);
      setState(() => _video = video);
      if (widget.autoPlay) await video.play();
    } catch (_) {
      // فيديو ناقص أو ما بيشتغل: مقطع يوتيوب إذا في، وإلا الـ placeholder
      final key = widget.assetPath.split('/').last.replaceAll('.mp4', '');
      final clip = SignVideoPlayer.youtubeEnabled ? signClipFor(key) : null;
      if (mounted) setState(() => clip != null ? _clip = clip : _failed = true);
    }
  }

  void _onCommand() {
    final c = widget.controller!;
    final v = _video;
    if (v != null) v.setPlaybackSpeed(c.slowMotion ? 0.5 : 1);
    if (c.restartCount != _lastRestart) {
      _lastRestart = c.restartCount;
      if (v != null) {
        v
          ..seekTo(Duration.zero)
          ..play();
      } else {
        _startDemo();
      }
    }
    if (mounted) setState(() {});
  }

  void _startDemo() {
    _demoTimer?.cancel();
    setState(() => _demoPlaying = true);
    _demoTimer = Timer(Duration(milliseconds: _slow ? 3000 : 1500), () {
      if (mounted) setState(() => _demoPlaying = false);
    });
  }

  void _toggle() {
    final v = _video;
    if (v == null) {
      _demoPlaying ? setState(() => _demoPlaying = false) : _startDemo();
      return;
    }
    setState(() {
      v.value.isPlaying ? v.pause() : v.play();
    });
  }

  void _disposeVideo() {
    _video?.dispose();
    _video = null;
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onCommand);
    _demoTimer?.cancel();
    _disposeVideo();
    super.dispose();
  }

  Widget _placeholder() => _Placeholder(
        key: const ValueKey('sign-video-placeholder'),
        compact: widget.compact,
        playing: _demoPlaying,
        failed: _failed,
      );

  @override
  Widget build(BuildContext context) {
    final v = _video;
    final playing = v?.value.isPlaying ?? _demoPlaying;
    final radius = BorderRadius.circular(widget.compact ? 12 : 18);
    final clip = _clip;
    if (clip != null) {
      return Semantics(
        label: widget.semanticLabel,
        button: true,
        child: ClipRRect(
          borderRadius: radius,
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: SignClipPlayer(
              clip: clip,
              controller: widget.controller,
              autoPlay: widget.autoPlay,
              loop: widget.loop,
              slowMotion: widget.slowMotion,
            ),
          ),
        ),
      );
    }
    final playSize = widget.compact ? 34.0 : 56.0;

    return Semantics(
      label: widget.semanticLabel,
      button: true,
      hint: playing ? 'إيقاف مؤقت' : 'تشغيل',
      child: GestureDetector(
        onTap: _toggle,
        child: ClipRRect(
          borderRadius: radius,
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (v != null)
                  FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: v.value.size.width,
                      height: v.value.size.height,
                      child: VideoPlayer(v),
                    ),
                  )
                else if (widget.fallbackImage != null)
                  SignAssetImage(
                    widget.fallbackImage!,
                    fit: BoxFit.contain,
                    fallback: _placeholder(),
                  )
                else
                  _placeholder(),
                if (!playing) Center(child: SignPlayButton(size: playSize)),
                if (_slow && !widget.compact)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('0.5x',
                          style: TextStyle(fontSize: 11, color: Colors.white)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// زر التشغيل الأبيض فوق الفيديو (لما يكون واقف)
class SignPlayButton extends StatelessWidget {
  const SignPlayButton({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 8)],
        ),
        child: Icon(Icons.play_arrow_rounded, size: size * 0.6, color: AppColors.primary),
      );
}

/// بديل الفيديو: تدرّج تيل ناعم + أيقونة طفل (وبيبيّن "Playing…" وقت التشغيل الوهمي)
class _Placeholder extends StatelessWidget {
  const _Placeholder({
    super.key,
    required this.compact,
    required this.playing,
    required this.failed,
  });

  final bool compact, playing, failed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryLight, AppColors.primaryLightActive],
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Icon(Icons.child_care,
                  size: compact ? 36 : 72,
                  color: AppColors.primary.withValues(alpha: 0.35)),
            ),
            if (playing)
              Positioned(
                left: 0,
                right: 0,
                bottom: compact ? 4 : 10,
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white70,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('عم يشتغل…',
                        style: TextStyle(
                            fontSize: compact ? 9 : 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark)),
                  ),
                ),
              ),
          ],
        ),
      );
}
