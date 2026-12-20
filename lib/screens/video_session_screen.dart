import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show RTCVideoView, RTCVideoViewObjectFit;
import '../models/care_plan_data.dart';
import '../models/therapist.dart';
import '../services/firestore_sync.dart' show bookingSync;
import '../services/video_call.dart';
import 'link_therapist_screens.dart' show linkRequests;
import '../models/child_progress.dart';
import '../models/helper_chat.dart';
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import 'care_plan_screens.dart';
import 'child_switcher_sheet.dart';
import 'session_screens.dart';

/// الجلسة بتنفتح قبل موعدها بـ 10 دقايق ولحد نهايتها
bool isJoinable(SessionBooking b) {
  // الجلسة الحضورية ما إلها مكالمة
  if (b.inPerson) return false;
  final now = childModeClock();
  return !now.isBefore(b.start.subtract(const Duration(minutes: 10))) && now.isBefore(b.end);
}

/// زر الفيديو بالشات: إذا في جلسة هلق ← بيدخلها، وإلا بيشرح متى بتصير المكالمات
Future<void> openVideoFromChat(BuildContext context, String therapistName) async {
  for (final b in bookings.value) {
    if (b.therapist.name == therapistName && isJoinable(b)) {
      final child = demoChildren.firstWhere((c) => c.name == b.childName, orElse: () => currentChild);
      await Navigator.push(context, MaterialPageRoute(builder: (_) => SessionLobbyScreen(booking: b, child: child)));
      return;
    }
  }
  final upcoming = bookings.value.where((b) => b.therapist.name == therapistName && b.end.isAfter(childModeClock())).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  final withPlan = [
    for (final c in demoChildren)
      if (subscriptionOf(c)?.therapist.name == therapistName) c,
  ];
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceHigh,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      // scroll عشان الشاشات الصغيرة
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 20, AppSpacing.screen, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconTile(Icons.videocam_outlined, bg: AppColors.secondaryLight, fg: uiPurple),
            const SizedBox(height: 12),
            const Text('مكالمات الفيديو تتم في الجلسات المحجوزة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
                upcoming.isEmpty
                    ? 'احجز جلسة من خطتك الشهرية. يمكنك الانضمام قبل بدايتها بـ 10 دقائق.'
                    : 'جلستك القادمة ${fullDate(upcoming.first.start)} الساعة ${clockOnly(upcoming.first.start)}. يمكنك الانضمام قبل بدايتها بـ 10 دقائق.',
                style: const TextStyle(fontSize: 14, height: 1.45, color: uiGrey)),
            const SizedBox(height: 16),
            if (withPlan.isNotEmpty && upcoming.isEmpty)
              PrimaryButton('احجز جلسة', icon: Icons.calendar_month, onTap: () {
                Navigator.pop(ctx);
                final c = withPlan.first;
                Navigator.push(context, MaterialPageRoute(
                    builder: (_) => SelectDateTimeScreen(child: c, therapist: subscriptionOf(c)!.therapist)));
              })
            else
              SecondaryButton('حسناً', onTap: () => Navigator.pop(ctx)),
          ],
        ),
      ),
    ),
  );
}

/// جلسة الفيديو لولي الأمر (مع الطفل) والأخصائي: WebRTC حقيقي (services/video_call.dart).
/// ما في تسجيل للفيديو.
class VideoSessionScreen extends StatefulWidget {
  const VideoSessionScreen({super.key, required this.booking, required this.child, this.mic = true, this.cam = true});
  final SessionBooking booking;
  final ChildProfile child;

  /// من شاشة الانتظار (الميكروفون والكاميرا زي ما اختارهم)
  final bool mic, cam;

  @override
  State<VideoSessionScreen> createState() => _VideoSessionScreenState();
}

class _VideoSessionScreenState extends State<VideoSessionScreen> {
  CameraController? _camera;
  late bool _mic = widget.mic, _cam = widget.cam;
  int _seconds = 0;
  Timer? _timer;

  /// مكالمة حقيقية (حساب حقيقي وحجز على Firestore). الديمو والاختبارات: معاينة الكاميرا بس
  VideoCall? _call;

  @override
  void initState() {
    super.initState();
    final link = linkRequests.value[widget.booking.childName];
    if (bookingSync != null && link != null && link.id.isNotEmpty) {
      _call = VideoCall(
        bookingId: link.id,
        sessionId: 's${widget.booking.start.millisecondsSinceEpoch}',
        isTherapist: false,
      )..start(mic: _mic, cam: _cam).ignore();
    } else {
      _openCamera();
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  Future<void> _openCamera() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) return;
      final front = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cams.first);
      final c = CameraController(front, ResolutionPreset.low, enableAudio: false);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _camera = c);
    } catch (_) {
      // ما في كاميرا (أو المحاكي): بنعرض الحرف الأول
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _camera?.dispose();
    _call?.hangUp().ignore();
    super.dispose();
  }

  Future<void> _leave() async {
    final ok = await confirmDialog(context,
        title: 'مغادرة الجلسة؟', message: 'يمكنك العودة ما دامت الجلسة مستمرة.', confirm: 'مغادرة',
        destructive: true);
    if (!ok || !mounted) return;
    final ending = !childModeClock().isBefore(widget.booking.end.subtract(const Duration(minutes: 5)));
    if (ending) {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => CallEndedScreen(booking: widget.booking, child: widget.child)));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.booking.therapist;
    final cam = _camera;
    final mm = (_seconds ~/ 60).toString().padLeft(2, '0');
    final ss = (_seconds % 60).toString().padLeft(2, '0');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: AppColors.callBackground,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    const AppPill('● مباشر • غير مسجّل', bg: AppColors.surface, fg: AppColors.errorDark),
                    const Spacer(),
                    Text('$mm:$ss', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              Expanded(
                child: _call == null
                    ? _therapistCard(t)
                    : ListenableBuilder(
                        listenable: Listenable.merge([_call!.state, _call!.remoteVideo]),
                        builder: (context, _) {
                          final c = _call!;
                          // الأخصائي وصل وكاميرته شغّالة ← صورته على كامل الشاشة
                          if (c.state.value == CallState.connected && c.remoteVideo.value) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: RTCVideoView(c.remoteRenderer,
                                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
                            );
                          }
                          return _therapistCard(t, status: switch (c.state.value) {
                            CallState.waiting || CallState.connecting => 'بانتظار انضمام ${t.name}…',
                            CallState.failed => 'تعذّر الاتصال. تأكد من الإنترنت وأذونات الكاميرا والميكروفون.',
                            CallState.elsewhere => 'الجلسة مفتوحة على جهاز آخر',
                            _ => null,
                          });
                        },
                      ),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Container(
                  margin: const EdgeInsetsDirectional.only(end: 20, bottom: 16),
                  width: 96,
                  height: 128,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.surface, width: 2),
                    color: AppColors.primaryLight,
                  ),
                  child: _cam && _call != null
                      ? RTCVideoView(_call!.localRenderer,
                          mirror: true, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
                      : _cam && cam != null && cam.value.isInitialized
                          ? CameraPreview(cam)
                          : Center(
                              child: Icon(_cam ? Icons.person : Icons.videocam_off, size: 40, color: uiTealDark)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _round(_mic ? Icons.mic_rounded : Icons.mic_off_rounded, _mic ? 'كتم الصوت' : 'إلغاء الكتم', Colors.white24,
                        () {
                      setState(() => _mic = !_mic);
                      _call?.setMic(_mic);
                    }),
                    const SizedBox(width: 18),
                    _round(_cam ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                        _cam ? 'إيقاف الكاميرا' : 'تشغيل الكاميرا', Colors.white24, () {
                      setState(() => _cam = !_cam);
                      _call?.setCam(_cam);
                    }),
                    const SizedBox(width: 18),
                    _round(Icons.call_end_rounded, 'مغادرة الجلسة', AppColors.error, _leave),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _therapistCard(Therapist t, {String? status}) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TherapistAvatar(therapist: t, radius: 64),
            const SizedBox(height: 14),
            Text(t.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
            Text('جلسة ${widget.child.firstName} • ${timeRange(widget.booking.start, widget.booking.end)}',
                style: const TextStyle(fontSize: 13, color: AppColors.primaryLightActive)),
            if (status != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: 280,
                child: Text(status,
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Colors.white70)),
              ),
            ],
          ],
        ),
      );

  Widget _round(IconData icon, String label, Color bg, VoidCallback onTap) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: bg,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 64, height: 64, child: Icon(icon, size: 28, color: Colors.white)),
          ),
        ),
      );
}
