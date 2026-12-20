import 'package:flutter/material.dart';
import '../demo.dart';
import 'photo.dart';

/// صورة ولي الأمر الدائرية: الصورة اللي اختارها، وإلا أول حرف من اسمه.
/// (بوضع الـ Demo صورة تجريبية من الـ assets إذا موجودة)
class GuardianAvatar extends StatelessWidget {
  const GuardianAvatar({
    super.key,
    required this.name,
    required this.radius,
    required this.backgroundColor,
    required this.letterStyle,
  });

  final String name;
  final double radius;
  final Color backgroundColor;
  final TextStyle letterStyle;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: guardianPhoto,
      builder: (context, path, _) {
        final image = path ?? (demoMode ? 'assets/images/guardian.png' : null);
        return CircleAvatar(
          radius: radius,
          backgroundColor: backgroundColor,
          foregroundImage: image == null ? null : photoProvider(image),
          // الصورة ناقصة أو ما انقرت: بيضل الحرف ظاهر
          onForegroundImageError: image == null ? null : (_, _) {},
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: letterStyle,
          ),
        );
      },
    );
  }
}
