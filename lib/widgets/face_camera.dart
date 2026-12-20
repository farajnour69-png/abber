import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

// ===================================================================
// كاميرا الوجه (تسجيل الوجه بالإعداد + دخول الطفل بوجهه)
// الكاميرا الأمامية بتشتغل بس وهي ظاهرة، وما في تسجيل ولا صور بتنحفظ.
// TODO: تعرّف حقيقي على الوجه على الجهاز (google_mlkit_face_detection)،
// وبيانات الوجه ما بتطلع من الجهاز أبداً
// ===================================================================

/// بالاختبارات ما في كاميرا: بنعتبرها اشتغلت (بدون صورة)
bool debugFakeFaceCamera = false;

class FaceCamera extends StatefulWidget {
  const FaceCamera({super.key, required this.placeholder, this.onReady, this.onUnavailable});

  /// اللي بيظهر لحد ما تشتغل الكاميرا
  final Widget placeholder;

  /// الكاميرا اشتغلت (بنبلّش المسح)
  final VoidCallback? onReady;

  /// ما في كاميرا أو ما في إذن
  final VoidCallback? onUnavailable;

  @override
  State<FaceCamera> createState() => FaceCameraState();
}

class FaceCameraState extends State<FaceCamera> with WidgetsBindingObserver {
  CameraController? _camera;
  bool _busy = false;

  /// بيلقط صورة للفحص (ملف مؤقت، اللي بيستعمله بيمسحه). null = ما قدر.
  Future<String?> capture() async {
    if (debugFakeFaceCamera) return 'fake_face.jpg';
    final c = _camera;
    if (c == null || !c.value.isInitialized || _busy || c.value.isTakingPicture) return null;
    _busy = true;
    try {
      final f = await c.takePicture();
      return f.path;
    } catch (_) {
      return null;
    } finally {
      _busy = false;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  Future<void> _open() async {
    if (debugFakeFaceCamera) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onReady?.call();
      });
      return;
    }
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) throw CameraException('none', 'no camera');
      final front =
          cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cams.first);
      final c = CameraController(front, ResolutionPreset.medium, enableAudio: false);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _camera = c);
      widget.onReady?.call();
    } catch (_) {
      if (mounted) widget.onUnavailable?.call();
    }
  }

  // التطبيق راح عالخلفية ← بنسكّر الكاميرا، ولما يرجع بنفتحها
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _camera;
    if (c == null) return;
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      setState(() => _camera = null);
      c.dispose();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _camera;
    if (c == null || !c.value.isInitialized) return widget.placeholder;
    // المعاينة أفقية من الكاميرا: بنقلبها عمودي وبنعبّي الإطار
    final size = c.value.previewSize;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size?.height ?? 300,
          height: size?.width ?? 400,
          child: CameraPreview(c),
        ),
      ),
    );
  }
}
