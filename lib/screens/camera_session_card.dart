import 'package:flutter/material.dart';
import '../models/helper_chat.dart';
import '../theme/app_colors.dart';
import '../widgets/abber_button.dart';
import 'child_switcher_sheet.dart';

const _purple = AppColors.secondary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;

/// طلب جلسة كاميرا من الأخصائي (بيوصل قبلها بيوم). الكاميرا عند الطفل ما بتشتغل
/// إلا إذا ولي الأمر وافق، وما في تسجيل.
class CameraSessionCard extends StatelessWidget {
  const CameraSessionCard({super.key, required this.child});
  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: cameraSessions,
      builder: (context, _, _) {
        final s = cameraSessionOf(child);
        if (s == null) return const SizedBox.shrink();
        final name = child.firstName;
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: s.status == CameraStatus.pending
                      ? AppColors.secondaryLightActive
                      : AppColors.neutralLightActive),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.secondaryLight,
                      child: Icon(Icons.videocam_outlined, size: AppSpacing.icon, color: _purple),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              switch (s.status) {
                                CameraStatus.pending => 'طلب جلسة فيديو',
                                CameraStatus.approved => 'تمت الموافقة على جلسة الفيديو',
                                CameraStatus.declined => 'تم رفض جلسة الفيديو',
                              },
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
                          Text('${friendlyTime(s.time)} · ${s.minutes} دقيقة',
                              style: const TextStyle(fontSize: 12, color: _grey)),
                        ],
                      ),
                    ),
                    if (s.status != CameraStatus.pending)
                      Icon(
                          s.status == CameraStatus.approved
                              ? Icons.check_circle
                              : Icons.cancel_outlined,
                          size: AppSpacing.icon,
                          color: s.status == CameraStatus.approved
                              ? AppColors.success
                              : AppColors.neutral),
                  ],
                ),
                if (s.status == CameraStatus.pending) ...[
                  const SizedBox(height: 12),
                  Text(
                      'يودّ ${s.therapist} إجراء جلسة فيديو قصيرة مع $name. '
                      'تعمل الكاميرا أثناء الجلسة فقط، ولا يتم تسجيل أي شيء. '
                      'يمكنك الجلوس مع $name.',
                      style: const TextStyle(fontSize: 13, height: 1.45, color: _ink)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: AbberButton.secondary('رفض',
                            size: AbberButtonSize.medium,
                            onTap: () => answerCameraSession(child, allow: false)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AbberButton('سماح',
                            size: AbberButtonSize.medium,
                            onTap: () => answerCameraSession(child, allow: true)),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  Text(
                      s.status == CameraStatus.approved
                          ? 'سيرى $name ملاحظة «وقت الفيديو». تعمل الكاميرا فقط عند بدء الجلسة.'
                          : 'ستبقى الكاميرا مطفأة. المحادثة مع الأخصائي ما زالت متاحة.',
                      style: const TextStyle(fontSize: 12, height: 1.4, color: _grey)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
