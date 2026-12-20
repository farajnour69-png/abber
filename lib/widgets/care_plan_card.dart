import 'package:flutter/material.dart';
import '../models/therapist.dart';
import '../theme/app_colors.dart';
import 'app_ui.dart' show ArrowLink;

/// بطاقة الخطة الشهرية، مبنية من therapist.carePlan.
/// نفس البطاقة بملف الأخصائي وبحالة Accepted، فالسعر والمميزات ما بيختلفوا.
/// [pill] و[trailing] و[footer] بس اللي بيتغيّر حسب الشاشة.
class CarePlanCard extends StatelessWidget {
  const CarePlanCard({
    super.key,
    required this.therapist,
    this.pill = 'خطة الرعاية الشهرية',
    this.trailing,
    this.footer,
  });

  final Therapist therapist;
  final String pill;

  /// نص صغير على يمين الشارة (مثلاً "Cancel anytime")
  final String? trailing;

  /// شي تحت القائمة (ملاحظة الدفع مثلاً)
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final plan = therapist.carePlan;
    final first = therapist.firstName;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Color(0x0D000000), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.secondaryLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(pill,
                    style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary)),
              ),
              const Spacer(),
              if (trailing != null)
                Text(trailing!,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.neutralDark)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(plan.price,
                  style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark)),
              const Padding(
                padding: EdgeInsetsDirectional.only(bottom: 5, start: 4),
                child: Text('/ شهرياً',
                    style: TextStyle(fontSize: 14, color: AppColors.neutralDark)),
              ),
            ],
          ),
          Text('خطة من إعداد $first',
              style: const TextStyle(fontSize: 12, color: AppColors.neutral)),
          const SizedBox(height: 8),
          const Text(
            'إرشاد مهني مستمر ودعم علاجي للتواصل.',
            style: TextStyle(fontSize: 13, color: AppColors.neutralDarkHover),
          ),
          // 17.6: خيار الدفع لكل جلسة (بدون اشتراك)
          const SizedBox(height: 4),
          Text('أو ادفع لكل جلسة: ${plan.singleSessionUsd} دولار للجلسة، بدون اشتراك.',
              style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF474747))),
          const SizedBox(height: 14),
          for (final f in plan.features(first))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 10,
                    backgroundColor: AppColors.primary,
                    child: Icon(Icons.check, size: 14, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(f,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textDark)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 2),
          GestureDetector(
            onTap: () => showPlanDetails(context, therapist),
            child: const ArrowLink('عرض تفاصيل الخطة كاملة',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark)),
          ),
          if (footer != null) ...[
            const SizedBox(height: 12),
            footer!,
          ],
        ],
      ),
    );
  }
}

/// تفاصيل الخطة كاملة (نفس الشيت بكل مكان فيه "View Full Plan Details")
Future<void> showPlanDetails(BuildContext context, Therapist t) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceHigh,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 20, AppSpacing.screen, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('خطة الرعاية الشهرية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('${t.carePlan.price} / شهرياً • من إعداد ${t.name}',
                  style: const TextStyle(fontSize: 13, color: AppColors.neutralDark)),
              const SizedBox(height: 12),
              for (final f in t.carePlan.features(t.firstName))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle, size: 20, color: AppColors.primaryDarkHover),
                      const SizedBox(width: 10),
                      Expanded(child: Text(f, style: const TextStyle(fontSize: 14, height: 1.3))),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              const Text(
                  'يمكن حجز جلسات إضافية بشكل منفصل. يتم الدفع عبر جوال باي أو البنك أو المحفظة، وتبقى الخطة فعّالة لمدة شهر من تفعيلها.',
                  style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.neutralDark)),
            ],
          ),
        ),
      ),
    );
