import 'sessions_screen.dart';
import '../models/guardian_profile.dart';
import '../models/weekly_reports.dart';
import '../models/guardian_course.dart';
import '../models/notifications.dart';
import 'notifications_screen.dart';
import '../models/care_plan_data.dart';
import '../models/therapist_workspace.dart' show therapistNotes;
import 'care_plan_screens.dart';
import '../demo.dart';
import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../theme/app_colors.dart';
import 'camera_session_card.dart';
import 'child_mode_setup_screens.dart';
import 'child_switcher_sheet.dart';
import 'link_therapist_screens.dart';
import 'messages_screen.dart';
import '../widgets/care_plan_status.dart';
import '../widgets/child_avatar.dart';
import '../widgets/no_child_state.dart';

const _teal = AppColors.primary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _border = AppColors.neutralLightActive;

/// الشاشة الرئيسية لولي الأمر (المحتوى بس، البوتم ناف بالـ MainShell)
class GuardianHomeScreen extends StatelessWidget {
  const GuardianHomeScreen({
    super.key,
    this.parentName = '',
    this.hasNewNotifications = false,
    this.unreadMessages = 0,
    this.onOpenMessages,
    this.onOpenSessions,
    this.onOpenNotifications,
    this.onOpenReports,
    this.onOpenLearn,
  });

  final String parentName;
  final bool hasNewNotifications;
  final int unreadMessages;
  final VoidCallback? onOpenMessages;
  final VoidCallback? onOpenSessions;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenReports;
  final VoidCallback? onOpenLearn;

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'صباح الخير' : 'مساء الخير';
  }

  @override
  Widget build(BuildContext context) {
    // MainShell بيمدّ المحتوى ورا البوتم ناف (extendBody)، فارتفاع الناف بيجي
    // هون كـ padding سفلي وبنضيفه لآخر الليست عشان آخر بطاقة ما تتغطى.
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // الشريط العلوي ثابت: الرسائل + الجرس (ما بيطلع مع السكرول)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 4),
            child: _topBar(context),
          ),
          Expanded(
            // بيتحدّث لما ينضاف أول طفل أو يتبدّل الطفل
            child: ListenableBuilder(
              listenable: Listenable.merge(
                  [childrenListenable, bookings, subscriptions, learnedLessons]),
              builder: (context, _) => ListView(
              padding: EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 24 + bottomInset),
              children: [
                ValueListenableBuilder(
                  valueListenable: guardianName,
                  builder: (context, _, _) => Text(
                    displayGuardianName(parentName).isEmpty
                        ? _greeting
                        : '$_greeting يا ${displayGuardianName(parentName).split(' ').first}',
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w400,
                        color: _ink))),
                const SizedBox(height: 4),
                const Text('إليك ملخص يومك',
                    style: TextStyle(fontSize: 15, color: _ink)),
                const SizedBox(height: 18),
                // حساب جديد بدون أطفال: بطاقة "Add your first child" بس
                if (!hasChildren)
                  const NoChildState(
                    title: 'لنُضِف طفلك الأول',
                    message:
                        'أضف طفلك ليبدأ رحلته في لغة الإشارة، وجهّز وضع الطفل وتواصل مع أخصائي.',
                  )
                else ...[
                _childCard(context),
                const SizedBox(height: 18),
                // حالة خطة الرعاية للطفل المختار (طلب ← موافقة ← دفع ← مفعّلة)
                ListenableBuilder(
                  listenable: Listenable.merge([linkRequests, renewalPayments]),
                  builder: (context, _) => CarePlanEntry(child: currentChild),
                ),
                const SizedBox(height: 18),
                // طلب جلسة كاميرا من الأخصائي (موافقة ولي الأمر)
                ValueListenableBuilder<int>(
                  valueListenable: currentChildIndex,
                  builder: (context, _, _) => CameraSessionCard(child: currentChild),
                ),
                // المواعيد والتقارير بتيجي من الأخصائي: حساب جديد ما فيه لسا
                // TODO: من Firestore (جلسات وتقارير الأخصائي المربوط)
                // أقرب جلسة محجوزة (لازم تتحدّث بعد الحجز/الإلغاء)
                if (nextBookingOf(currentChild) case final b?) ...[
                  _appointmentCard(
                    therapist: b.therapist.name,
                    when: '${fullDate(b.start)}\n${timeRange(b.start, b.end)}',
                    onDetails: () => showBookingDetails(context, currentChild, b),
                    onAll: onOpenSessions ??
                        () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const SessionsScreen())),
                  ),
                  const SizedBox(height: 18),
                ],
                // ملاحظة سريعة من الأخصائي (Therapist 13.1)
                ValueListenableBuilder(
                  valueListenable: therapistNotes,
                  builder: (context, notes, _) {
                    final n = notes[currentChild.name];
                    if (n == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 36),
                      child: _Card(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.sticky_note_2_outlined, color: AppColors.primaryDark),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('ملاحظة من ${n.therapist}',
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Text(n.text, style: const TextStyle(fontSize: 14, height: 1.5)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                // التقارير بس لطفل مربوط بأخصائي
                if (demoMode && currentChild.therapist != null) ...[
                  _reportCard(),
                  const SizedBox(height: 36),
                ],
                _learningCard(),
                ],
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: 'الرسائل',
          onPressed: onOpenMessages ??
              () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const MessagesScreen())),
          icon: Badge(
            isLabelVisible: unreadMessages > 0,
            label: Text('$unreadMessages'),
            backgroundColor: AppColors.error,
            child: const Icon(Icons.chat_bubble_outline, size: AppSpacing.icon),
          ),
        ),
        // نقطة حمرا إذا في إشعارات مش مقروءة
        ValueListenableBuilder(
          valueListenable: notices,
          builder: (context, _, _) => IconButton(
            tooltip: 'الإشعارات',
            onPressed: onOpenNotifications ??
                () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const NotificationsScreen())),
            icon: Badge(
              isLabelVisible: hasNewNotifications || unreadNotices > 0,
              smallSize: 9,
              backgroundColor: AppColors.error,
              child: const Icon(Icons.notifications_none, size: AppSpacing.icon),
            ),
          ),
        ),
      ],
    );
  }

  // ===== بطاقة الطفل (الطفل المختار من نافذة Switch) =====
  Widget _childCard(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: currentChildIndex,
      builder: (context, _, _) => _childCardFor(context, currentChild),
    );
  }

  Widget _childCardFor(BuildContext context, ChildProfile child) {
    return _Card(
      child: Column(
        children: [
          Row(
            children: [
              ChildAvatar(radius: 24, name: child.name, photo: child.photo),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(child.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 6),
                        const _Pill('نشط',
                            bg: AppColors.successLightActive,
                            fg: AppColors.successDarker,
                            border: AppColors.successLightActive),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                        '${child.age} سنوات  •  ${child.therapist ?? 'لا يوجد أخصائي بعد'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: _grey)),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              AbberButton.secondary('تبديل',
                  onTap: () => showChildSwitcherSheet(context),
                  icon: Icons.keyboard_arrow_down,
                  iconAfter: true,
                  size: AbberButtonSize.small,
                  expand: false),
            ],
          ),
          const Divider(height: 28, color: _border),
          // Figma 11: Primary Small 40 جوّا الكرت
          // مش مجهّز ← Set Up Child Mode، مجهّز ← يفتح Child Mode مباشرة
          AbberButton('الدخول إلى وضع الطفل',
              icon: Icons.star,
              size: AbberButtonSize.small,
              onTap: () => enterChildMode(context, child)),
        ],
      ),
    );
  }

  // ===== الموعد القادم =====
  Widget _appointmentCard({
    required String therapist,
    required String when,
    required VoidCallback onDetails,
    required VoidCallback onAll,
  }) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionTitle('الموعد القادم'),
              const _Pill('مؤكد',
                  bg: AppColors.successLight,
                  fg: AppColors.successDark,
                  border: AppColors.successLight),
            ],
          ),
          const Divider(height: 24, color: _border),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.secondaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.videocam_outlined,
                    color: AppColors.secondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(therapist,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                    const Text('جلسة علاج بالفيديو',
                        style: TextStyle(fontSize: 13, color: _grey)),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.access_time, size: 14, color: _grey),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(when,
                              style: const TextStyle(fontSize: 13, color: _grey)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _GreyButton('عرض تفاصيل الموعد', onTap: onDetails),
        ],
      ),
    );
  }

  // ===== آخر تقرير =====
  // TODO: آخر تقرير من الأخصائي المربوط (Firestore)
  static WeeklyReport get _latest => weeklyReports.value.first;

  Widget _reportCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionTitle('أحدث تقرير أسبوعي'),
              _Pill('جديد',
                  bg: AppColors.warningLightHover,
                  fg: AppColors.warningDark,
                  border: AppColors.warningLightActive),
            ],
          ),
          const Divider(height: 24, color: _border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_latest.period, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 8),
              // Flexible عشان النص ينقص بـ ... عالشاشات الضيقة بدل الـ overflow
              Flexible(
                child: Text('الأخصائية: ${_latest.therapist}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _grey)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.neutralLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '«${_latest.summary}»',
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
          const SizedBox(height: 12),
          _GreyButton('عرض التقرير', onTap: onOpenReports ?? () {}),
        ],
      ),
    );
  }

  // ===== متابعة التعلّم =====
  Widget _learningCard() {
    // كورس ولي الأمر (نفس تقدّم تاب Learn): الوحدة اللي هو فيها هلق
    final m = nextLesson?.$1 ?? guardianCourse.length - 1;
    final module = guardianCourse[m];
    final done = moduleDone(m);
    final total = module.lessons.length;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(done == 0 ? 'ابدأ التعلّم' : 'تابع التعلّم',
                  style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                      color: _teal)),
              Text('$done من $total دروس',
                  style: const TextStyle(fontSize: 12, color: _grey)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(module.title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w600)),
              ),
              Text('${(done * 100 / total).round()}%',
                  style: const TextStyle(
                      color: _teal, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: done / total,
              minHeight: 7,
              backgroundColor: AppColors.neutralLight,
              color: _teal,
            ),
          ),
          const SizedBox(height: 14),
          AbberButton.secondary(done == 0 ? 'ابدأ الكورس' : 'متابعة الكورس',
              onTap: onOpenLearn, size: AbberButtonSize.medium),
        ],
      ),
    );
  }
}

// ===== ويدجتس صغيرة =====

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 11,
          letterSpacing: 1,
          fontWeight: FontWeight.w600,
          color: _grey));
}

class _Pill extends StatelessWidget {
  const _Pill(this.text,
      {required this.bg, required this.fg, required this.border});
  final String text;
  final Color bg, fg, border;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
      );
}

class _GreyButton extends StatelessWidget {
  const _GreyButton(this.label, {required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  // نفس الزر الثانوي الموحّد (Small 40)
  Widget build(BuildContext context) => AbberButton.secondary(label,
      onTap: onTap,
      icon: Icons.chevron_right,
      iconAfter: true,
      size: AbberButtonSize.small);
}
