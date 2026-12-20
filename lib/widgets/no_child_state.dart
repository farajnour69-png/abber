import 'package:flutter/material.dart';
import 'abber_button.dart';
import '../screens/add_child_screens.dart';
import '../theme/app_colors.dart';
import 'mascot_view.dart';

/// حالة فاضية لما الحساب ما فيه أطفال لسا: المسكوت + رسالة + زر Add Child
class NoChildState extends StatelessWidget {
  const NoChildState({
    super.key,
    required this.title,
    required this.message,
    this.buttonLabel = 'أضف طفلك',
  });

  final String title, message, buttonLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryLightActive),
      ),
      child: Column(
        children: [
          const MascotView(size: 96, mood: MascotMood.wave),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 14, height: 1.45, color: AppColors.neutralDark)),
          const SizedBox(height: 20),
          AbberButton(buttonLabel,
              icon: Icons.add,
              size: AbberButtonSize.medium,
              onTap: () {
                if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AddChildBasicInfoScreen()),
                );
              }),
        ],
      ),
    );
  }
}
