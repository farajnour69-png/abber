import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'photo.dart';

/// صورة الطفل الدائرية: صورته إذا موجودة، وإلا أول حرف من اسمه
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({
    super.key,
    required this.radius,
    required this.name,
    this.photo,
    this.color = AppColors.primary,
  });

  final double radius;
  final String name;

  /// asset أو مسار ملف من الجهاز (null = أول حرف)
  final String? photo;

  /// لون الحرف وخلفيته لما ما في صورة
  final Color color;

  @override
  Widget build(BuildContext context) {
    final image = photo;
    return CircleAvatar(
      radius: radius,
      backgroundColor:
          image == null ? color.withValues(alpha: 0.15) : AppColors.primaryLight,
      foregroundImage: image == null ? null : photoProvider(image),
      // الصورة ما انقرت: بيضل الحرف
      onForegroundImageError: image == null ? null : (_, _) {},
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(
          fontSize: radius * 0.75,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
