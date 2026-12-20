import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// صورة إشارة حرف: `assets/images/signs/letter_<id>.svg` (أو `.png`).
/// بنمرّر المسار بدون امتداد، والـ SVG بيغلب إذا موجود.
String signImageBase(String id) => 'assets/images/signs/letter_$id';

// قائمة الـ assets بتنقرا مرة وحدة بس
Future<Set<String>>? _assets;
Future<Set<String>> _loadAssets() => _assets ??= AssetManifest.loadFromAssetBundle(rootBundle)
    .then((m) => m.listAssets().toSet())
    .catchError((Object _) => <String>{});

/// بيعرض `<base>.svg` أو `<base>.png`، وإذا ما في ولا وحدة بيعرض [fallback]
class SignAssetImage extends StatelessWidget {
  const SignAssetImage(this.base, {super.key, this.fit = BoxFit.contain, required this.fallback});

  final String base;
  final BoxFit fit;
  final Widget fallback;

  @override
  Widget build(BuildContext context) => FutureBuilder<Set<String>>(
        future: _loadAssets(),
        builder: (context, snap) {
          final assets = snap.data;
          if (assets == null) return const SizedBox.shrink();
          if (assets.contains('$base.svg')) {
            return SvgPicture.asset('$base.svg', fit: fit, errorBuilder: (_, _, _) => fallback);
          }
          if (assets.contains('$base.png')) {
            return Image.asset('$base.png', fit: fit, errorBuilder: (_, _, _) => fallback);
          }
          return fallback;
        },
      );
}
