import 'package:flutter/material.dart';

import '../models/child_progress.dart' show childModeClock;
import '../models/helper_chat.dart';
import '../theme/app_colors.dart';
import '../widgets/empty_state.dart';
import '../widgets/note_bubble.dart';
import '../widgets/screen_header.dart';
import '../widgets/video_note.dart';
import 'child_switcher_sheet.dart' show ChildProfile;

/// ولي الأمر بيشوف ملاحظات طفله مع الأخصائي (نص، ملصقات، فيديو) — آخر 24 ساعة.
/// للقراءة بس. بتنفتح من «الخصوصية والأمان» لما تكون ملاحظات الفيديو مفعّلة.
class ChildNotesLogScreen extends StatelessWidget {
  const ChildNotesLogScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            ScreenHeader(title: 'ملاحظات ${child.firstName}', subtitle: 'آخر 24 ساعة'),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: chatChanged,
                builder: (context, _, _) {
                  final notes = notesOf(child).reversed.toList();
                  if (notes.isEmpty) {
                    return const Center(
                      child: EmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'لا توجد ملاحظات',
                        text: 'تظهر هنا ملاحظات طفلك والأخصائي خلال آخر 24 ساعة.',
                      ),
                    );
                  }
                  final now = childModeClock();
                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                        AppSpacing.screen, 12, AppSpacing.screen, 24 + MediaQuery.paddingOf(context).bottom),
                    children: [
                      for (final m in notes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.fromChild ? child.firstName : 'الأخصائي',
                                  style: const TextStyle(
                                      fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.neutralDark)),
                              const SizedBox(height: 6),
                              if (m.video != null) ...[
                                VideoNoteCircle(
                                    video: m.video!,
                                    secs: m.secs,
                                    size: 160,
                                    ring: m.fromChild ? AppColors.secondary : AppColors.primary),
                                const SizedBox(height: 4),
                                Text(noteAge(m.time, now),
                                    style: const TextStyle(fontSize: 11, color: AppColors.neutralDark)),
                              ] else
                                NoteBubble(
                                    text: m.text, image: m.image, age: noteAge(m.time, now), mine: m.fromChild),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      );
}
