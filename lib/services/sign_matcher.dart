// مقارنة حركة يد الطفل بمرجع مسجّل للإشارة (على الجهاز بس، بلا صور ولا فيديو).
//
// كل فريم = 0..2 يد، كل يد = 21 نقطة (MediaPipe Hand Landmarker).
// شكل اليد بيتطبّع: الرسغ هو الأصل، والحجم = المسافة رسغ ← مفصل الإصبع الوسطاني،
// فبيصير مستقل عن بُعد الطفل عن الكاميرا. اليد اليمين واليسار متل بعض (بنجرّب المعكوس).
// الإشارات المتحركة (ألوان، جمل): بنقارن تسلسل الفريمات بـ DTW، فالطفل
// بيقدر يكون أسرع أو أبطأ شوي من المرجع.
library;

import 'dart:convert';
import 'dart:math';

/// نقطة من اليد: x و y من 0 لـ 1 بالصورة (معدولة)، z عمق نسبي
typedef HandPoint = ({double x, double y, double z});

/// يد = 21 نقطة
typedef HandPose = List<HandPoint>;

/// فريم = الإيدين اللي بالصورة (0..2)
typedef HandFrame = List<HandPose>;

/// مرجع إشارة: فريمات أساسية من تسجيل شخص بيعرف الإشارة
class SignReference {
  SignReference({required this.frames, required this.aspect, required this.durationMs, this.usePosition = true});

  /// منقارن مكان الإيد بالصورة كمان؟ لأ للمراجع المطلّعة من فيديوهات يوتيوب
  /// (المؤدّي واقف بمكان تاني عن الطفل قدّام الجوال) ← بس شكل الإيد وحركتها
  final bool usePosition;

  /// فريمات أساسية (عادةً 10) بالتساوي على مدة الإشارة
  final List<HandFrame> frames;

  /// عرض/طول صورة الكاميرا وقت التسجيل (عشان x و y يصيروا بنفس الوحدة)
  final double aspect;
  final int durationMs;

  /// عدد الإيدين بالإشارة (الأكثر تكرارًا بالفريمات)
  int get hands {
    final c = [0, 0, 0];
    for (final f in frames) {
      c[f.length.clamp(0, 2)]++;
    }
    return c[2] > c[1] ? 2 : 1;
  }

  Map<String, Object> toJson() => {
        'a': _r(aspect),
        'd': durationMs,
        if (!usePosition) 'p': 0,
        'f': [
          for (final f in frames)
            [
              for (final h in f) [for (final p in h) ...[_r(p.x), _r(p.y), _r(p.z)]],
            ],
        ],
      };

  factory SignReference.fromJson(Map<String, dynamic> j) => SignReference(
        aspect: (j['a'] as num).toDouble(),
        durationMs: (j['d'] as num).toInt(),
        usePosition: j['p'] != 0,
        frames: [
          for (final f in j['f'] as List)
            [
              for (final h in f as List)
                [
                  for (var i = 0; i + 2 < (h as List).length; i += 3)
                    (x: (h[i] as num).toDouble(), y: (h[i + 1] as num).toDouble(), z: (h[i + 2] as num).toDouble()),
                ],
            ],
        ],
      );

  static double _r(double v) => (v * 1000).roundToDouble() / 1000;

  /// من التسجيل الخام: بنشيل الفريمات الفاضية من الأول والآخر، وبناخد [keyframes] بالتساوي.
  /// null = ما بانت يد كفاية.
  static SignReference? fromRecording(List<(int ms, HandFrame frame)> raw,
      {required double aspect, int keyframes = 10}) {
    var a = 0, b = raw.length - 1;
    while (a <= b && raw[a].$2.isEmpty) {
      a++;
    }
    while (b >= a && raw[b].$2.isEmpty) {
      b--;
    }
    final kept = raw.sublist(a, b + 1);
    if (kept.where((r) => r.$2.isNotEmpty).length < 3) return null;
    final t0 = kept.first.$1, t1 = kept.last.$1;
    final frames = <HandFrame>[];
    for (var k = 0; k < keyframes; k++) {
      final t = t0 + (t1 - t0) * k / max(1, keyframes - 1);
      // أقرب فريم فيه يد للوقت هاد
      final best = kept
          .where((r) => r.$2.isNotEmpty)
          .reduce((x, y) => (x.$1 - t).abs() <= (y.$1 - t).abs() ? x : y);
      frames.add(best.$2);
    }
    return SignReference(frames: frames, aspect: aspect, durationMs: t1 - t0);
  }
}

/// أقصى عدد مراجع للإشارة الوحدة (أشخاص مختلفين بيعملوها)
const maxReferencesPerSign = 5;

/// كل المراجع (اسم الإشارة ← المرجع) كـ JSON
String encodeReferences(Map<String, SignReference> refs) =>
    encodeReferenceSets({for (final e in refs.entries) e.key: [e.value]});

/// أول مرجع لكل إشارة (للكود اللي بيحتاج مرجع واحد)
Map<String, SignReference> decodeReferences(String json) => {
      for (final e in decodeReferenceSets(json).entries)
        if (e.value.isNotEmpty) e.key: e.value.first,
    };

/// كل الإشارات مع كل مراجعها. الإشارة بمرجع واحد بتنكتب {..} متل قبل،
/// وبأكتر من مرجع [{..}, {..}] (الملفات القديمة بتنقرأ عادي).
String encodeReferenceSets(Map<String, List<SignReference>> refs) => jsonEncode({
      for (final e in refs.entries)
        if (e.value.isNotEmpty)
          e.key: e.value.length == 1 ? e.value.first.toJson() : [for (final r in e.value) r.toJson()],
    });

Map<String, List<SignReference>> decodeReferenceSets(String json) {
  final m = jsonDecode(json);
  if (m is! Map) return {};
  SignReference one(Object v) => SignReference.fromJson((v as Map).cast<String, dynamic>());
  return {
    for (final e in m.entries)
      if (e.value is Map)
        e.key as String: [one(e.value as Object)]
      else if (e.value is List)
        e.key as String: [for (final v in e.value as List) if (v is Map) one(v)],
  };
}

// ===== الخصائص والمسافة =====

/// يد مطبّعة: شكل (21×3) + مكان الرسغ بالصورة
class _HandFeat {
  _HandFeat(this.shape, this.wx, this.wy);
  final List<double> shape;
  final double wx, wy;
}

/// فريم مطبّع، عادي ومعكوس (يمين ↔ يسار)
class _FrameFeat {
  _FrameFeat(this.normal, this.mirrored);
  final List<_HandFeat> normal, mirrored;
}

_HandFeat _hand(HandPose p, double aspect, bool mirror) {
  double x(HandPoint q) => (mirror ? 1 - q.x : q.x) * aspect;
  final w = p[0], m = p[9];
  final s = max(1e-3, sqrt(pow(x(m) - x(w), 2) + pow(m.y - w.y, 2)));
  final shape = <double>[
    for (final q in p) ...[
      (x(q) - x(w)) / s,
      (q.y - w.y) / s,
      (q.z - w.z) * aspect / s * 0.5,
    ],
  ];
  return _HandFeat(shape, x(w), w.y);
}

List<_HandFeat> _hands(HandFrame f, double aspect, bool mirror) {
  final hs = [for (final h in f) if (h.length == 21) _hand(h, aspect, mirror)];
  hs.sort((a, b) => a.wx.compareTo(b.wx));
  return hs;
}

_FrameFeat _feat(HandFrame f, double aspect) => _FrameFeat(_hands(f, aspect, false), _hands(f, aspect, true));

/// وزن مكان اليد بالصورة مقابل شكلها
const _posWeight = 0.35;

/// مسافة كبيرة: عدد الإيدين مش نفسه / ما في يد
const _missing = 1.5;

double _handsDist(List<_HandFeat> a, List<_HandFeat> b, double posW) {
  if (a.isEmpty || b.isEmpty) return _missing;
  if (a.length != b.length) {
    // إيد وحدة بدل تنتين (أو العكس): بنقارن أقرب يد وبنزيد عقوبة
    final one = a.length == 1 ? a.first : b.first;
    final many = a.length == 1 ? b : a;
    return many.map((h) => _handDist(one, h, posW)).reduce(min) + 0.6;
  }
  var d = 0.0;
  for (var i = 0; i < a.length; i++) {
    d += _handDist(a[i], b[i], posW);
  }
  return d / a.length;
}

double _handDist(_HandFeat a, _HandFeat b, double posW) {
  var d = 0.0;
  for (var i = 0; i < 63; i += 3) {
    final dx = a.shape[i] - b.shape[i], dy = a.shape[i + 1] - b.shape[i + 1], dz = a.shape[i + 2] - b.shape[i + 2];
    d += sqrt(dx * dx + dy * dy + dz * dz);
  }
  if (posW == 0) return d / 21;
  final pos = min(1.0, sqrt(pow(a.wx - b.wx, 2) + pow(a.wy - b.wy, 2)));
  return d / 21 + posW * pos;
}

/// مسافة فريم الطفل عن فريم المرجع (الأقرب بين العادي والمعكوس)
double _frameDist(_FrameFeat live, _FrameFeat ref, double posW) =>
    min(_handsDist(live.normal, ref.normal, posW), _handsDist(live.mirrored, ref.normal, posW));

/// المسافة ← نسبة تطابق 0..100.
/// معايَرة على مراجع الفيديو (44 إشارة): الإشارة مع حالها ~0.04 (90%: 0.21)،
/// وإشارتين مختلفتين ~0.48 (أقرب 10%: 0.25). "ممتاز" (80%) ← مسافة 0.23 أو أقل.
const matchGood = 0.15, matchBad = 0.55;
int scoreFor(double d) => (((matchBad - d) / (matchBad - matchGood)).clamp(0.0, 1.0) * 100).round();

/// بيستقبل فريمات الطفل لايف وبيعطي نسبة التطابق مع [reference]
/// (أو مع أقرب مرجع من [SignMatcher.any]).
class SignMatcher {
  SignMatcher(SignReference reference, {required double aspect}) : this.any([reference], aspect: aspect);

  /// كذا مرجع لنفس الإشارة (أشخاص مختلفين): النسبة = الأقرب منهم
  SignMatcher.any(List<SignReference> references, {required this.aspect})
      : assert(references.isNotEmpty),
        references = List.unmodifiable(references),
        _refs = [
          for (final r in references) [for (final f in r.frames) _feat(f, r.aspect)],
        ];

  final List<SignReference> references;
  SignReference get reference => references.first;

  /// عرض/طول صورة كاميرا الطفل
  final double aspect;
  final List<List<_FrameFeat>> _refs;
  final _window = <(int, _FrameFeat)>[];

  /// الطفل ممكن يكون أبطأ لحد الضعف (حسب أطول مرجع)
  int get _windowMs => max(1200, (references.map((r) => r.durationMs).reduce(max) * 1.6).round());

  /// فريم جديد من الكاميرا ← نسبة التطابق الحالية (0..100)
  int add(HandFrame frame, int ms) {
    _window.add((ms, _feat(frame, aspect)));
    _window.removeWhere((w) => ms - w.$1 > _windowMs);
    return scoreFor(distance());
  }

  /// أقل مسافة بين أي مرجع وأي مقطع من آخر [_windowMs]
  double distance() {
    if (_window.isEmpty) return _missing;
    var best = double.infinity;
    for (var i = 0; i < references.length; i++) {
      best = min(best, _distanceTo(references[i], _refs[i]));
    }
    return best;
  }

  double _distanceTo(SignReference reference, List<_FrameFeat> ref) {
    // الفريمات الحية بنفس معدّل المرجع تقريبًا
    final k = ref.length;
    final step = reference.durationMs / max(1, k - 1);
    final live = <_FrameFeat>[];
    final t0 = _window.first.$1, t1 = _window.last.$1;
    for (var t = t0.toDouble(); t <= t1 + 1; t += max(40, step)) {
      live.add(_window.reduce((a, b) => (a.$1 - t).abs() <= (b.$1 - t).abs() ? a : b).$2);
    }
    final m = live.length;
    final posW = reference.usePosition ? _posWeight : 0.0;
    // DTW: كل فريم بالمرجع بياخد فريم حي، والحي بيتقدّم 0..2 بكل خطوة، وبيبلّش من وين ما كان
    var prev = List<double>.generate(m, (j) => _frameDist(live[j], ref[0], posW));
    for (var i = 1; i < k; i++) {
      final cur = List<double>.filled(m, double.infinity);
      for (var j = 0; j < m; j++) {
        var best = prev[j];
        if (j >= 1 && prev[j - 1] < best) best = prev[j - 1];
        if (j >= 2 && prev[j - 2] < best) best = prev[j - 2];
        if (best.isFinite) cur[j] = best + _frameDist(live[j], ref[i], posW);
      }
      prev = cur;
    }
    return prev.reduce(min) / k;
  }

  void reset() => _window.clear();
}
