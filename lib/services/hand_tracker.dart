// تتبّع اليد بالكاميرا (MediaPipe Hand Landmarker، على الجهاز بس) + مراجع الإشارات.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' show max;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hand_landmarker/hand_landmarker.dart' as mp;
import 'package:shared_preferences/shared_preferences.dart';

import 'sign_matcher.dart';

/// بيستقبل فريمات الكاميرا وبيطلّع الإيدين (21 نقطة لكل يد)
abstract class HandTracker {
  Stream<HandFrame> get frames;
  void process(CameraImage image, int sensorOrientation);
  void dispose();

  /// null = الجهاز ما بيدعم (بالاختبارات، ويندوز...) ← الكاميرا بتشتغل بلا تتبّع
  static HandTracker? Function() create = _defaultCreate;

  static HandTracker? _defaultCreate() {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      return _MediaPipeTracker();
    } catch (e) {
      debugPrint('HandTracker: $e');
      return null;
    }
  }
}

class _MediaPipeTracker implements HandTracker {
  _MediaPipeTracker()
      : _plugin = mp.HandLandmarkerPlugin.create(
          numHands: 2,
          minHandDetectionConfidence: 0.5,
          delegate: mp.HandLandmarkerDelegate.gpu,
        );

  final mp.HandLandmarkerPlugin _plugin;
  bool _closed = false;

  @override
  late final Stream<HandFrame> frames = _plugin.landmarkStream
      .map((hands) => [
            for (final h in hands)
              [for (final l in h.landmarks) (x: l.x, y: l.y, z: l.z)],
          ])
      .asBroadcastStream();

  @override
  void process(CameraImage image, int sensorOrientation) {
    if (_closed) return;
    try {
      _plugin.processFrame(image, sensorOrientation);
    } catch (e) {
      debugPrint('HandTracker.process: $e');
    }
  }

  @override
  void dispose() {
    _closed = true;
    _plugin.dispose();
  }
}

/// كاميرا أمامية + تتبّع اليد، مع تخفيف (فريم من كل 2) عشان الجوال ما يسخن
class HandCamera {
  HandCamera._(this.controller, this.tracker);

  final CameraController controller;
  final HandTracker? tracker;
  int _n = 0;

  /// عرض/طول الصورة (عمودي) — نفسه للمعاينة والنقاط
  double get aspect {
    final s = controller.value.previewSize;
    return s == null ? 0.75 : s.height / s.width;
  }

  bool get mirrored => controller.description.lensDirection == CameraLensDirection.front;

  /// null = ما في كاميرا أو ما في إذن
  static Future<HandCamera?> open() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) return null;
      final front = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cams.first);
      final c = CameraController(front, ResolutionPreset.medium,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.yuv420);
      await c.initialize();
      final t = HandTracker.create();
      final cam = HandCamera._(c, t);
      if (t != null) {
        await c.startImageStream((img) {
          if ((cam._n++).isOdd) return;
          t.process(img, front.sensorOrientation);
        });
      }
      return cam;
    } catch (e) {
      debugPrint('HandCamera: $e');
      return null;
    }
  }

  Future<void> dispose() async {
    tracker?.dispose();
    try {
      if (controller.value.isStreamingImages) await controller.stopImageStream();
    } catch (_) {}
    await controller.dispose();
  }
}

// ===================================================================
// مراجع الإشارات: assets/sign_refs/refs.json (مع التطبيق) + اللي انسجّل على الجهاز
// ===================================================================

class SignReferences {
  SignReferences._();
  static final instance = SignReferences._();

  static const _prefsKey = 'sign_refs_v1';
  static const assetPath = 'assets/sign_refs/refs.json';

  // كل إشارة ممكن يكون إلها كذا مرجع (أشخاص مختلفين) ← المطابقة مع الأقرب
  final _bundled = <String, List<SignReference>>{};
  final _local = <String, List<SignReference>>{};
  final changed = ValueNotifier<int>(0);
  Future<void>? _loading;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      _bundled.addAll(decodeReferenceSets(await rootBundle.loadString(assetPath)));
    } catch (_) {}
    try {
      final s = (await SharedPreferences.getInstance()).getString(_prefsKey);
      if (s != null) _local.addAll(decodeReferenceSets(s));
    } catch (_) {}
    changed.value++;
  }

  /// كل مراجع الإشارة: اللي انسجّلت على الجهاز أول، وبعدها اللي مع التطبيق
  /// (لحد [maxReferencesPerSign]).
  List<SignReference> all(String id) =>
      [...?_local[id], ...?_bundled[id]].take(maxReferencesPerSign).toList();

  /// أول مرجع (أو null إذا الإشارة مش مسجّلة)
  SignReference? operator [](String id) {
    final a = all(id);
    return a.isEmpty ? null : a.first;
  }

  /// مطابق لكل مراجع الإشارة (null إذا مش مسجّلة)
  SignMatcher? matcherFor(String id, {required double aspect}) {
    final a = all(id);
    return a.isEmpty ? null : SignMatcher.any(a, aspect: aspect);
  }

  bool isLocal(String id) => localCount(id) > 0;
  int localCount(String id) => _local[id]?.length ?? 0;
  int referenceCount(String id) => all(id).length;
  bool isFull(String id) => referenceCount(id) >= maxReferencesPerSign;

  /// عدد الإشارات المسجّلة (مش عدد التسجيلات)
  int get count => {..._bundled.keys, ..._local.keys}.where((id) => all(id).isNotEmpty).length;

  /// تسجيل جديد للإشارة (بينضاف للموجود). إذا وصلنا الحد، بيروح أقدم تسجيل
  /// عالجهاز.
  Future<void> save(String id, SignReference r) async {
    final list = _local.putIfAbsent(id, () => []);
    list.add(r);
    final room = maxReferencesPerSign - (_bundled[id]?.length ?? 0);
    while (list.length > max(1, room)) {
      list.removeAt(0);
    }
    await _persist();
  }

  /// بيمسح آخر تسجيل عالجهاز للإشارة
  Future<void> removeLast(String id) async {
    final list = _local[id];
    if (list == null || list.isEmpty) return;
    list.removeLast();
    if (list.isEmpty) _local.remove(id);
    await _persist();
  }

  /// بيمسح كل تسجيلات الجهاز للإشارة (اللي مع التطبيق بتضل)
  Future<void> remove(String id) async {
    _local.remove(id);
    await _persist();
  }

  Future<void> _persist() async {
    changed.value++;
    try {
      await (await SharedPreferences.getInstance()).setString(_prefsKey, encodeReferenceSets(_local));
    } catch (_) {}
  }

  /// كل المراجع (مع التطبيق + الجهاز) كـ JSON ← بنحطه بـ [assetPath] عشان يوصل لكل الأجهزة
  String export() => encodeReferenceSets({
        for (final id in {..._bundled.keys, ..._local.keys}) id: all(id),
      });

  @visibleForTesting
  void debugReset() {
    _bundled.clear();
    _local.clear();
    _loading = Future.value();
    changed.value = 0;
  }
}

// ===================================================================
// رسم نقاط اليد فوق المعاينة (BoxFit.cover، ومعكوسة للكاميرا الأمامية)
// ===================================================================

/// وصلات اليد (MediaPipe)
const _bones = [
  (0, 1), (1, 2), (2, 3), (3, 4), // الإبهام
  (0, 5), (5, 6), (6, 7), (7, 8), // السبابة
  (5, 9), (9, 10), (10, 11), (11, 12), // الوسطى
  (9, 13), (13, 14), (14, 15), (15, 16), // البنصر
  (13, 17), (0, 17), (17, 18), (18, 19), (19, 20), // الخنصر
];

class HandOverlayPainter extends CustomPainter {
  HandOverlayPainter({required this.frame, required this.aspect, required this.mirrored, required this.color});

  final HandFrame frame;
  final double aspect;
  final bool mirrored;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // نفس BoxFit.cover تبع المعاينة
    final imgH = size.width / aspect >= size.height ? size.width / aspect : size.height;
    final imgW = imgH * aspect;
    final dx = (size.width - imgW) / 2, dy = (size.height - imgH) / 2;
    Offset at(HandPoint p) => Offset(dx + (mirrored ? 1 - p.x : p.x) * imgW, dy + p.y * imgH);

    final line = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = Colors.white;
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final h in frame) {
      if (h.length != 21) continue;
      for (final (a, b) in _bones) {
        canvas.drawLine(at(h[a]), at(h[b]), line);
      }
      for (final p in h) {
        canvas.drawCircle(at(p), 4, dot);
        canvas.drawCircle(at(p), 4, ring);
      }
    }
  }

  @override
  bool shouldRepaint(HandOverlayPainter old) => old.frame != frame || old.color != color;
}
