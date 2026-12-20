import 'dart:async';

import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../models/sign_clips.dart';
import 'sign_video_player.dart';

/// مقطع إشارة من يوتيوب (المشغّل الرسمي): من [SignClip.start] لـ [SignClip.end]،
/// بلا أزرار يوتيوب. الكبس بيشغّل/بيوقّف، و[SignVideoController] (Watch Again،
/// 0.5x) بيشتغل متل الفيديو المحلي.
class SignClipPlayer extends StatefulWidget {
  const SignClipPlayer({
    super.key,
    required this.clip,
    this.controller,
    this.autoPlay = false,
    this.loop = false,
    this.slowMotion = false,
    this.episode = false,
  });

  final SignClip clip;
  final SignVideoController? controller;
  final bool autoPlay, loop, slowMotion;

  /// حلقة كاملة لولي الأمر (كورس جمعية أطفالنا): بالصوت وأزرار يوتيوب، من أولها لآخرها
  final bool episode;

  @override
  State<SignClipPlayer> createState() => _SignClipPlayerState();
}

class _SignClipPlayerState extends State<SignClipPlayer> {
  late final YoutubePlayerController _yt;
  StreamSubscription<YoutubePlayerValue>? _sub;
  int _lastRestart = 0;

  bool get _slow => widget.controller?.slowMotion ?? widget.slowMotion;

  @override
  void initState() {
    super.initState();
    final c = widget.clip;
    _yt = YoutubePlayerController.fromVideoId(
      videoId: c.videoId,
      startSeconds: c.start,
      endSeconds: c.end > c.start ? c.end : null,
      autoPlay: widget.autoPlay,
      params: YoutubePlayerParams(
        showControls: widget.episode,
        showFullscreenButton: widget.episode,
        enableCaption: widget.episode,
        showVideoAnnotations: false,
        strictRelatedVideos: true,
        privacyEnhancedMode: true,
        playsInline: true,
        // الإشارة بالعين: مقاطع الطفل بلا صوت، وحلقات ولي الأمر فيها شرح
        mute: !widget.episode,
        // الكبس لازم يوصل ليوتيوب نفسه: WebView أندرويد ما بيشغّل الفيديو بلا لمسة
        // حقيقية عليه (لما كانت الطبقة عنا فوقه، الكبس ما كان يعمل إشي)
        pointerEvents: PointerEvents.auto,
      ),
    );
    _sub = _yt.listen((v) {
      // السرعة البطيئة بتنحط أول ما يبلّش (بعد كبسة الطفل)
      if (v.playerState == PlayerState.playing && _slow) _yt.setPlaybackRate(0.5);
      if (v.playerState == PlayerState.ended && widget.loop) _replay();
    });
    widget.controller?.addListener(_onCommand);
    _lastRestart = widget.controller?.restartCount ?? 0;
  }

  /// المقطع من أوله (loadVideoById بيحترم البداية والنهاية، seekTo لأ)
  Future<void> _replay() async {
    final c = widget.clip;
    await _yt.loadVideoById(videoId: c.videoId, startSeconds: c.start, endSeconds: c.end > c.start ? c.end : null);
    await _yt.setPlaybackRate(_slow ? 0.5 : 1);
  }

  void _onCommand() {
    final c = widget.controller!;
    _yt.setPlaybackRate(c.slowMotion ? 0.5 : 1);
    if (c.restartCount != _lastRestart) {
      _lastRestart = c.restartCount;
      _replay();
    }
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant SignClipPlayer old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?.removeListener(_onCommand);
      widget.controller?.addListener(_onCommand);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onCommand);
    _sub?.cancel();
    _yt.close();
    super.dispose();
  }

  // الكبس على المقطع بيوصل ليوتيوب مباشرة (زر التشغيل تبعه، وكبسة بتوقّف/بتكمّل).
  // "شاهد مرة أخرى" و0.5x بيضلوا من [SignVideoController].
  @override
  Widget build(BuildContext context) => YoutubePlayer(controller: _yt, aspectRatio: 16 / 9);
}

/// حلقة يوتيوب كاملة (كورس ولي الأمر). بالاختبارات (يوتيوب مطفي) بنعرض بطاقة بدالها.
class SignEpisodePlayer extends StatelessWidget {
  const SignEpisodePlayer({super.key, required this.videoId, required this.title});
  final String videoId, title;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'حلقة: $title',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: SignVideoPlayer.youtubeEnabled
                ? SignClipPlayer(clip: (videoId: videoId, start: 0, end: 0), episode: true)
                : const ColoredBox(
                    color: Color(0xFFE6F4F3),
                    child: Center(child: SignPlayButton()),
                  ),
          ),
        ),
      );
}