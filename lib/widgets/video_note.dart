import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../services/video_notes.dart';
import '../theme/app_colors.dart';
import 'abber_button.dart';

// ===================================================================
// ملاحظة الفيديو (زي فيديو نوت الواتس): دائرة بتتشغّل بالضغط، وشاشة تسجيل
// بالكاميرا الأمامية لحد 30 ثانية.
// ===================================================================

String _clock(int secs) => '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';

/// دائرة الفيديو. ما بتحمّل شي لحد ما ينضغط عليها (توفير إنترنت وبطارية).
class VideoNoteCircle extends StatefulWidget {
  const VideoNoteCircle({super.key, required this.video, this.secs, this.size = 200, this.ring = AppColors.primary});

  /// مسار Supabase أو "file:..."
  final String video;
  final int? secs;
  final double size;
  final Color ring;

  @override
  State<VideoNoteCircle> createState() => _VideoNoteCircleState();
}

class _VideoNoteCircleState extends State<VideoNoteCircle> {
  VideoPlayerController? _c;
  bool _loading = false;
  bool _failed = false;

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  void _tick() {
    final c = _c;
    if (c == null || !mounted) return;
    // خلص ← يرجع للأول
    if (c.value.isInitialized && !c.value.isPlaying && c.value.position >= c.value.duration) {
      c.seekTo(Duration.zero);
    }
    setState(() {});
  }

  Future<void> _tap() async {
    final c = _c;
    if (c != null) {
      c.value.isPlaying ? await c.pause() : await c.play();
      return;
    }
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final uri = await videoNoteUri(widget.video);
      if (uri == null) throw StateError('no url');
      final ctrl =
          uri.scheme == 'file' ? VideoPlayerController.file(File(uri.toFilePath())) : VideoPlayerController.networkUrl(uri);
      await ctrl.initialize();
      if (!mounted) {
        ctrl.dispose();
        return;
      }
      ctrl.addListener(_tick);
      _c = ctrl;
      await ctrl.play();
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final ready = c != null && c.value.isInitialized;
    final playing = ready && c.value.isPlaying;
    final progress = ready && c.value.duration.inMilliseconds > 0
        ? c.value.position.inMilliseconds / c.value.duration.inMilliseconds
        : 0.0;
    final secs = widget.secs;
    return Semantics(
      // عقدة لحالها (ما تندمج مع وقت الملاحظة تحتها)
      container: true,
      button: true,
      label: _failed
          ? 'ملاحظة الفيديو غير متاحة'
          : '${playing ? 'أوقف' : 'شغّل'} ملاحظة الفيديو${secs == null ? '' : '، $secs ثانية'}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _failed ? null : _tap,
        child: SizedBox.square(
          dimension: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // الدائرة: الفيديو، أو خلفية بزر تشغيل
              Container(
                width: widget.size - 8,
                height: widget.size - 8,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF1F2A2A)),
                clipBehavior: Clip.antiAlias,
                child: ready
                    ? FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
                      )
                    : null,
              ),
              // حلقة التقدّم (زي واتساب)
              SizedBox.square(
                dimension: widget.size,
                child: CircularProgressIndicator(
                  value: ready ? progress : 1,
                  strokeWidth: 4,
                  color: widget.ring,
                  backgroundColor: widget.ring.withValues(alpha: .25),
                ),
              ),
              if (_loading)
                const CircularProgressIndicator(color: Colors.white)
              else if (_failed)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('الفيديو غير متاح',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 13)),
                )
              else if (!playing)
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .35), shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
                ),
              if (secs != null && !playing)
                PositionedDirectional(
                  bottom: widget.size * .12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(999)),
                    child: Text(_clock(secs), style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// بيفتح شاشة التسجيل ← (مسار الملف، الثواني)، أو null إذا لغى
Future<(String, int)?> recordVideoNote(BuildContext context, {required String to}) =>
    Navigator.push<(String, int)>(
      context,
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => VideoNoteRecorder(to: to)),
    );

/// تسجيل ملاحظة فيديو بالكاميرا الأمامية، لحد [videoNoteMaxSecs] ثانية
class VideoNoteRecorder extends StatefulWidget {
  const VideoNoteRecorder({super.key, required this.to});

  /// لمين (للعنوان)
  final String to;

  @override
  State<VideoNoteRecorder> createState() => _VideoNoteRecorderState();
}

class _VideoNoteRecorderState extends State<VideoNoteRecorder> {
  CameraController? _cam;
  String? _error;
  bool _recording = false;
  int _ms = 0;
  Timer? _timer;
  XFile? _file;
  VideoPlayerController? _preview;

  static const _max = videoNoteMaxSecs * 1000;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) throw CameraException('none', 'no camera');
      final cam = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cams.first);
      // جودة منخفضة: الدائرة صغيرة، والمساحة على الخطة المجانية محدودة
      final ctrl = CameraController(cam, ResolutionPreset.low, enableAudio: true);
      await ctrl.initialize();
      if (!mounted) {
        ctrl.dispose();
        return;
      }
      setState(() => _cam = ctrl);
    } catch (_) {
      if (mounted) setState(() => _error = 'ما قدرنا نفتح الكاميرا. تأكد من إذن الكاميرا والميكروفون.');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cam?.dispose();
    _preview?.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final cam = _cam;
    if (cam == null || _recording) return;
    try {
      await cam.startVideoRecording();
    } catch (_) {
      return;
    }
    setState(() {
      _recording = true;
      _ms = 0;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      setState(() => _ms += 100);
      if (_ms >= _max) _stop();
    });
  }

  Future<void> _stop() async {
    final cam = _cam;
    if (cam == null || !_recording) return;
    _timer?.cancel();
    setState(() => _recording = false);
    try {
      final file = await cam.stopVideoRecording();
      // أقل من ثانية ← ما بينحسب
      if (_ms < 1000) return;
      final p = VideoPlayerController.file(File(file.path));
      await p.initialize();
      await p.setLooping(true);
      await p.play();
      if (!mounted) {
        p.dispose();
        return;
      }
      setState(() {
        _file = file;
        _preview = p;
      });
    } catch (_) {
      // التسجيل فشل ← بيرجع لزر التسجيل
    }
  }

  void _retake() {
    _preview?.dispose();
    final f = _file;
    if (f != null) File(f.path).delete().ignore();
    setState(() {
      _preview = null;
      _file = null;
      _ms = 0;
    });
  }

  int get _secs => math.max(1, math.min(videoNoteMaxSecs, (_ms / 1000).round()));

  @override
  Widget build(BuildContext context) {
    final d = math.min(MediaQuery.sizeOf(context).width - 64, 300.0);
    final preview = _preview;
    final cam = _cam;
    Widget circle;
    if (preview != null && preview.value.isInitialized) {
      circle = FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(width: preview.value.size.width, height: preview.value.size.height, child: VideoPlayer(preview)),
      );
    } else if (cam != null && cam.value.isInitialized) {
      final ps = cam.value.previewSize;
      circle = ps == null
          ? CameraPreview(cam)
          // previewSize بالعرض (landscape) ← بنقلبه للطول
          : FittedBox(fit: BoxFit.cover, child: SizedBox(width: ps.height, height: ps.width, child: CameraPreview(cam)));
    } else {
      circle = Center(
        child: _error == null
            ? const CircularProgressIndicator(color: Colors.white)
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!,
                    textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4)),
              ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFF101818),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text('ملاحظة فيديو لـ${widget.to}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        centerTitle: true,
        leading: IconButton(
          tooltip: 'إغلاق',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(),
              SizedBox.square(
                dimension: d + 16,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: d,
                      height: d,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.black),
                      clipBehavior: Clip.antiAlias,
                      child: circle,
                    ),
                    SizedBox.square(
                      dimension: d + 16,
                      child: CircularProgressIndicator(
                        value: _ms / _max,
                        strokeWidth: 6,
                        color: _recording ? const Color(0xFFEF4444) : AppColors.primary,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('${_clock(_ms ~/ 1000)} / ${_clock(videoNoteMaxSecs)}',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              const Text('⏳ الملاحظة تختفي بعد 24 ساعة', style: TextStyle(color: Colors.white70, fontSize: 12)),
              const Spacer(),
              if (_file == null)
                Semantics(
                  button: true,
                  label: _recording ? 'أوقف التسجيل' : 'ابدأ التسجيل',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: cam == null ? null : (_recording ? _stop : _start),
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                      ),
                      alignment: Alignment.center,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: _recording ? 30 : 60,
                        height: _recording ? 30 : 60,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(_recording ? 8 : 30),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(child: AbberButton.secondary('أعد التسجيل', onTap: _retake, color: Colors.white)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: AbberButton('أرسل',
                          icon: Icons.send_rounded, onTap: () => Navigator.pop(context, (_file!.path, _secs))),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              Text(_file == null ? (_recording ? 'اضغط لتوقف' : 'اضغط لتبدأ التسجيل') : ' ',
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
