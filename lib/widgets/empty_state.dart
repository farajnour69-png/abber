import 'package:flutter/material.dart';
import 'abber_button.dart';

import '../theme/app_colors.dart';

/// حالة فاضية (Figma: 21.3 · 11.6.1 · 30.2.1 · Therapist 22.2 / 23.1 / 10.1 / 12.1)
/// دائرة تيل فاتحة فيها أيقونة، عنوان، سطر شرح، وزر اختياري.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title, text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                child: Icon(icon, size: 34, color: AppColors.primary),
              ),
              const SizedBox(height: 20),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textDark)),
              const SizedBox(height: 8),
              Text(text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.neutralDark)),
              if (action != null) ...[
                const SizedBox(height: 16),
                AbberButton(action!, onTap: onAction, size: AbberButtonSize.medium),
              ],
            ],
          ),
        ),
      );
}
