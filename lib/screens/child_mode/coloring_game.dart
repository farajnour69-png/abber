import 'dart:math';

import 'package:flutter/material.dart';

import '../../models/child_progress.dart' show progressOf;
import '../../theme/app_colors.dart';
import '../../widgets/abber_button.dart';
import '../child_switcher_sheet.dart';
import 'kid_widgets.dart';

// ===================================================================
// لوّن الأشكال: نشاط خاص بيبعته الأخصائي للطفل (مش بقائمة الألعاب).
// أشكال هندسية كبيرة، والطفل بيلوّن بإصبعه. اللون ما بيطلع برا خطوط الشكل،
// وبنحسب قديش تلوّن منه، عشان يتدرّب يتحكّم بحركة إيده.
// ===================================================================

/// الأشكال بالترتيب (الاسم، المسار على مربع 1×1)
final coloringShapes = <(String, Path Function(Size))>[
  ('الدائرة', (s) => Path()..addOval(Rect.fromLTRB(s.width * .08, s.height * .08, s.width * .92, s.height * .92))),
  ('المربع', (s) => Path()..addRect(Rect.fromLTRB(s.width * .12, s.height * .12, s.width * .88, s.height * .88))),
  ('المثلث', (s) => _poly(s, const [Offset(.5, .07), Offset(.95, .9), Offset(.05, .9)])),
  ('المستطيل', (s) => Path()..addRect(Rect.fromLTRB(s.width * .05, s.height * .22, s.width * .95, s.height * .78))),
  ('المعيّن', (s) => _poly(s, const [Offset(.5, .05), Offset(.93, .5), Offset(.5, .95), Offset(.07, .5)])),
  ('النجمة', (s) => _poly(s, _starPoints)),
];

Path _poly(Size s, List<Offset> pts) =>
    Path()..addPolygon([for (final p in pts) Offset(p.dx * s.width, p.dy * s.height)], true);

/// نجمة خماسية برؤوس عريضة (أسهل للطفل من النجمة الرفيعة)
final _starPoints = [
  for (var i = 0; i < 10; i++)
    Offset(
      .5 + (i.isEven ? .47 : .23) * cos(-pi / 2 + i * pi / 5),
      .54 + (i.isEven ? .47 : .23) * sin(-pi / 2 + i * pi / 5),
    ),
];

/// ألوان كبيرة وواضحة (الاسم للقارئ الصوتي)
const coloringPalette = <(String, Color)>[
  ('أحمر', Color(0xFFE53935)),
  ('برتقالي', Color(0xFFFB8C00)),
  ('أصفر', Color(0xFFFDD835)),
  ('أخضر', Color(0xFF43A047)),
  ('أزرق', Color(0xFF1E88E5)),
  ('بنفسجي', Color(0xFF8E24AA)),
];

/// لما يتلوّن هالقدّ من الشكل بنقول برافو
const coloringDoneAt = 0.85;

/// عرض الفرشاة (نصف القطر، من ضلع اللوحة). عريضة عشان الطفل يتحكّم بسهولة
const _brush = 0.07;

/// شبكة لحساب قديش تلوّن (25×25 خانة)
const _grid = 25;

class _Stroke {
  _Stroke(this.color, Offset first) : points = [first];
  final Color color;
  final List<Offset> points; // من 0 لـ 1 (بتضل صح لو تغيّر حجم اللوحة)
}

class ColoringGameScreen extends StatefulWidget {
  const ColoringGameScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  State<ColoringGameScreen> createState() => _ColoringGameScreenState();
}

class _ColoringGameScreenState extends State<ColoringGameScreen> {
  int _shape = 0;
  Color _color = coloringPalette.first.$2;
  final _strokes = <_Stroke>[];
  final _covered = <int>{};
  late Set<int> _inside = _insideCells(0);
  bool _done = false;

  String get _name => coloringShapes[_shape].$1;
  bool get _last => _shape == coloringShapes.length - 1;
  double get _progress => _inside.isEmpty ? 0 : _covered.length / _inside.length;

  /// خانات الشبكة اللي جوّا الشكل
  static Set<int> _insideCells(int shape) {
    final path = coloringShapes[shape].$2(const Size(1, 1));
    return {
      for (var y = 0; y < _grid; y++)
        for (var x = 0; x < _grid; x++)
          if (path.contains(Offset((x + .5) / _grid, (y + .5) / _grid))) y * _grid + x,
    };
  }

  void _mark(Offset p) {
    final lo = (p - const Offset(_brush, _brush)) * _grid.toDouble();
    final hi = (p + const Offset(_brush, _brush)) * _grid.toDouble();
    for (var y = max(0, lo.dy.floor()); y <= min(_grid - 1, hi.dy.floor()); y++) {
      for (var x = max(0, lo.dx.floor()); x <= min(_grid - 1, hi.dx.floor()); x++) {
        final i = y * _grid + x;
        if (_inside.contains(i) && (Offset((x + .5) / _grid, (y + .5) / _grid) - p).distance <= _brush) {
          _covered.add(i);
        }
      }
    }
  }

  void _start(Offset local, double side) {
    final p = local / side;
    setState(() {
      _strokes.add(_Stroke(_color, p));
      _mark(p);
      _check();
    });
  }

  void _move(Offset local, double side) {
    if (_strokes.isEmpty) return;
    final p = local / side;
    final pts = _strokes.last.points;
    // نقاط بين الحركتين (لو الإصبع تحرّك بسرعة، ما بتضل فراغات بالحساب)
    final from = pts.last;
    final steps = max(1, ((p - from).distance / (_brush / 2)).ceil());
    setState(() {
      for (var i = 1; i <= steps; i++) {
        _mark(Offset.lerp(from, p, i / steps)!);
      }
      pts.add(p);
      _check();
    });
  }

  void _check() {
    if (!_done && _progress >= coloringDoneAt) _done = true;
  }

  void _clear() => setState(() {
        _strokes.clear();
        _covered.clear();
        _done = false;
      });

  Future<void> _next() async {
    if (!_last) {
      setState(() {
        _shape++;
        _inside = _insideCells(_shape);
        _strokes.clear();
        _covered.clear();
        _done = false;
      });
      return;
    }
    progressOf(widget.child).finishGame();
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('لوّنت كل الأشكال! 🎨', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/mascot/pose_celebrate.png', height: 110),
            const SizedBox(height: 8),
            const Text('إيدك صارت تتحكّم بالألوان أحلى وأحلى. برافو!', textAlign: TextAlign.center),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('رائع! 💙'))],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Widget _swatch(String name, Color c) {
    final on = c == _color;
    return Semantics(
      button: true,
      selected: on,
      label: 'اللون $name',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => setState(() => _color = c),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: kidMinTap * (on ? .9 : .75),
          height: kidMinTap * (on ? .9 : .75),
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            border: Border.all(color: on ? kidInk : Colors.white, width: on ? 4 : 3),
            boxShadow: const [BoxShadow(color: Color(0x2618274B), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: on ? const Icon(Icons.check_rounded, color: Colors.white, size: 28) : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pct = (_progress * 100).round();
    return Scaffold(
      body: KidBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    KidRoundButton(icon: Icons.chevron_left_rounded, label: 'رجوع', onTap: () => Navigator.pop(context)),
                    const Expanded(
                      child: Text('لوّن الأشكال',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: AppColors.textDark)),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
                const SizedBox(height: 8),
                Text(_done ? 'برافو! لوّنت $_name 🎉' : 'لوّن $_name، وحاول تخلّي اللون جوّا الخط',
                    key: const ValueKey('coloring-title'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kidInk)),
                const SizedBox(height: 4),
                Text('الشكل ${_shape + 1} من ${coloringShapes.length} · تلوّن $pct٪',
                    style: const TextStyle(fontSize: 12, color: kidGrey)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: _progress.clamp(0, 1),
                    minHeight: 8,
                    backgroundColor: AppColors.neutralLight,
                    color: _done ? AppColors.success : kidTeal,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: LayoutBuilder(builder: (context, c) {
                    final side = min(c.maxWidth, c.maxHeight);
                    return Center(
                      child: Semantics(
                        label: 'لوحة التلوين: $_name',
                        child: GestureDetector(
                          key: const ValueKey('coloring-canvas'),
                          onPanStart: (d) => _start(d.localPosition, side),
                          onPanUpdate: (d) => _move(d.localPosition, side),
                          onTapDown: (d) => _start(d.localPosition, side),
                          child: CustomPaint(
                            size: Size.square(side),
                            painter: _ShapePainter(coloringShapes[_shape].$2, _strokes, _strokes.length,
                                _strokes.isEmpty ? 0 : _strokes.last.points.length),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [for (final (n, c) in coloringPalette) _swatch(n, c)],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: AbberButton('امسح',
                          kind: AbberButtonKind.secondary,
                          size: AbberButtonSize.medium,
                          onTap: _strokes.isEmpty ? null : _clear),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AbberButton(_last ? 'انتهيت' : 'الشكل التالي',
                          buttonKey: const ValueKey('coloring-next'), size: AbberButtonSize.medium, onTap: _next),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.shape, this.strokes, this.count, this.lastLen);
  final Path Function(Size) shape;
  final List<_Stroke> strokes;

  /// للمقارنة بـ shouldRepaint (القائمة نفسها بتتغيّر بمكانها)
  final int count, lastLen;

  @override
  void paint(Canvas canvas, Size size) {
    final path = shape(size);
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.save();
    canvas.clipPath(path);
    for (final s in strokes) {
      final paint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _brush * 2 * size.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final pts = [for (final p in s.points) Offset(p.dx * size.width, p.dy * size.height)];
      if (pts.length == 1) {
        canvas.drawCircle(pts.first, _brush * size.width, paint..style = PaintingStyle.fill);
      } else {
        canvas.drawPath(Path()..addPolygon(pts, false), paint);
      }
    }
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..color = kidInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.shape != shape || old.count != count || old.lastLen != lastLen || old.strokes != strokes;
}
