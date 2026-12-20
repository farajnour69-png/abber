import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show RTCVideoView, RTCVideoViewObjectFit;

import '../../models/care_plan_data.dart' show bookings;
import '../../services/firestore_sync.dart' show bookingSync;
import '../../services/video_call.dart';
import '../link_therapist_screens.dart' show linkRequests;
import '../../models/therapist.dart';
import '../../models/therapist_workspace.dart';
import '../../theme/app_colors.dart';
import '../../widgets/photo.dart' show photoProvider;
import 'therapist_details.dart' show TherapistChatScreen;
import 'therapist_report_screens.dart' show TherapistSessionReportScreen;
import 'therapist_widgets.dart';

// ===================================================================
// Therapist 21 · مكالمة الفيديو
// المكالمة: WebRTC حقيقي مع ولي الأمر (services/video_call.dart) لما تكون
// في جلسة محجوزة.
// ===================================================================

class TherapistVideoCallScreen extends StatefulWidget {
  const TherapistVideoCallScreen({
    super.key,
    required this.child,
    required this.therapist,
    required this.start,
    this.kind = 'جلسة فيديو',
  });

  final TherapistChild child;
  final Therapist therapist;

  /// موعد الجلسة (لتقرير الجلسة بعد ما تخلص)
  final DateTime start;
  final String kind;

  @override
  State<TherapistVideoCallScreen> createState() => _TherapistVideoCallScreenState();
}

class _TherapistVideoCallScreenState extends State<TherapistVideoCallScreen> {
  CameraController? _camera;
  bool _mic = true, _cam = true;
  final _sw = Stopwatch()..start();
  Timer? _tick;

  /// مكالمة حقيقية مع ولي الأمر (حساب حقيقي وجلسة محجوزة بهالموعد)
  VideoCall? _call;

  TherapistChild get _c => widget.child;

  @override
  void initState() {
    super.initState();
    final link = linkRequests.value[_c.name];
    final booked = bookings.value.any((b) => b.childName == _c.name && b.start == widget.start);
    if (bookingSync != null && link != null && link.id.isNotEmpty && booked) {
      _call = VideoCall(
        bookingId: link.id,
        sessionId: 's${widget.start.millisecondsSinceEpoch}',
        isTherapist: true,
      )..start(mic: _mic, cam: _cam).ignore();
    } else {
      _openCamera();
    }
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _openCamera() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) return;
      final front =
          cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cams.first);
      final c = CameraController(front, ResolutionPreset.low, enableAudio: false);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _camera = c);
    } catch (_) {
      // ما في كاميرا (محاكي/اختبار): بنعرض صورة الأخصائي
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _camera?.dispose();
    _call?.hangUp().ignore();
    super.dispose();
  }

  String get _elapsed {
    final s = _sw.elapsed.inSeconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  Future<void> _end() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إنهاء الجلسة؟'),
        content: const Text('بعد الإنهاء تنتقل إلى كتابة تقرير الجلسة.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('متابعة الجلسة')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('إنهاء', style: TextStyle(color: AppColors.errorDark)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => TherapistSessionReportScreen(
            child: _c, start: widget.start, kind: widget.kind, minutes: widget.therapist.carePlan.sessionMinutes),
      ),
    );
  }

  Widget _childPlaceholder() => _c.photo == null
      ? Center(child: TAvatar(_c.name, radius: 48))
      : Image(image: photoProvider(_c.photo!), fit: BoxFit.cover);

  Widget _control(IconData icon, String label, VoidCallback onTap,
          {Color bg = AppColors.surface, Color fg = tPurple, bool dot = false, bool filled = false}) =>
      Semantics(
        button: true,
        label: label,
        child: Tooltip(
          message: label,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Container(
              width: filled ? 56 : 48,
              height: filled ? 56 : 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: bg,
                border: filled ? null : Border.all(color: tPurple, width: 1.5),
              ),
              child: Badge(
                isLabelVisible: dot,
                backgroundColor: AppColors.success,
                smallSize: 10,
                alignment: AlignmentDirectional.topEnd,
                child: Icon(icon, color: fg),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final guardian = _c.guardian.split(' (').first;
    final cam = _camera;
    return Scaffold(
      backgroundColor: tBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // الهيدر: سهم الرجوع على اليمين (الشاشة)
            Row(
              children: [
                IconButton(
                  tooltip: 'رجوع',
                  onPressed: _end,
                  icon: const Icon(Icons.arrow_back_ios_new, size: 22, color: tInk),
                ),
                TAvatar(_c.name, photo: _c.photo, radius: 22),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_c.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: tInk)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircleAvatar(radius: 4, backgroundColor: AppColors.success),
                        const SizedBox(width: 4),
                        Text('مع $guardian · $_elapsed', style: const TextStyle(fontSize: 12, color: tMuted)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            // فيديو الطفل + الأخصائي (صغير)
            AspectRatio(
              aspectRatio: 342 / 224,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: AppColors.onPrimary,
                      child: _call == null
                          ? _childPlaceholder()
                          : ListenableBuilder(
                              listenable: Listenable.merge([_call!.state, _call!.remoteVideo]),
                              builder: (context, _) {
                                final c = _call!;
                                if (c.state.value == CallState.connected && c.remoteVideo.value) {
                                  return RTCVideoView(c.remoteRenderer,
                                      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover);
                                }
                                return Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    _childPlaceholder(),
                                    Align(
                                      alignment: Alignment.topCenter,
                                      child: Padding(
                                        padding: const EdgeInsets.all(10),
                                        child: TChip(
                                          c.state.value == CallState.failed
                                              ? 'تعذّر الاتصال'
                                              : 'بانتظار انضمام ${_c.firstName}…',
                                          fg: tInk,
                                          bg: AppColors.surface,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                    ),
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      width: 84,
                      height: 110,
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: AppColors.secondaryLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: !_cam
                            ? const Center(child: Icon(Icons.videocam_off_outlined, color: tPurple))
                            : _call != null
                                ? RTCVideoView(_call!.localRenderer,
                                    mirror: true, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
                                : cam != null && cam.value.isInitialized
                                ? CameraPreview(cam)
                                : Center(
                                    child: TAvatar(widget.therapist.name, photo: widget.therapist.photo, radius: 28)),
                      ),
                    ),
                    PositionedDirectional(
                      bottom: 8,
                      start: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                            color: AppColors.surface.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(6)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.person_outline_rounded, size: 16, color: tInk),
                            const SizedBox(width: 4),
                            Text(_c.name, style: const TextStyle(fontSize: 12, color: tInk)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _control(Icons.chat_outlined, 'المحادثة',
                    () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => TherapistChatScreen(name: guardian))),
                    dot: true),
                _control(_cam ? Icons.videocam_outlined : Icons.videocam_off_outlined,
                    _cam ? 'إيقاف الكاميرا' : 'تشغيل الكاميرا', () {
                  setState(() => _cam = !_cam);
                  _call?.setCam(_cam);
                }),
                _control(_mic ? Icons.mic_none_rounded : Icons.mic_off_outlined,
                    _mic ? 'كتم الصوت' : 'تشغيل الصوت', () {
                  setState(() => _mic = !_mic);
                  _call?.setMic(_mic);
                }),
                _control(Icons.call_end_rounded, 'إنهاء الجلسة', _end,
                    bg: AppColors.error, fg: Colors.white, filled: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
