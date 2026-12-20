import 'package:flutter/material.dart';
import '../models/care_plan_data.dart';
import '../models/child_progress.dart';
import '../models/therapist.dart';
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import '../widgets/care_plan_status.dart';
import '../widgets/child_avatar.dart';
import '../widgets/no_child_state.dart';
import 'browse_therapists_screen.dart';
import 'care_plan_screens.dart';
import 'child_switcher_sheet.dart';
import 'link_therapist_screens.dart';
import 'session_screens.dart';
import 'therapist_profile_screen.dart';
import 'video_session_screen.dart';

/// جلسات الطفل المختار: أخصائيه وخطته والجلسة الجاية واللي خلصت.
/// طفل بدون أخصائي ← تصفّح الأخصائيين والأعلى تقييمًا.
class SessionsScreen extends StatelessWidget {
  const SessionsScreen({super.key, this.isTab = false});

  /// تاب بالبوتم ناف (بدون سهم رجوع)
  final bool isTab;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([childrenListenable, bookings, subscriptions, linkRequests, renewalPayments]),
      builder: (context, _) {
        if (!hasChildren) {
          return AppPage(
            title: 'جلساتي',
            showBack: !isTab,
            children: const [NoChildState(title: 'أضف طفلك أولًا', message: 'بعد إضافة طفلك، اختر له أخصائيًا واحجز جلساته.')],
          );
        }
        final c = currentChild;
        final therapist = therapistByName(c.therapist) ?? subscriptions.value[c.name]?.therapist;
        final stage = planStageOf(c);
        final linked = therapist != null && (stage == PlanStage.active || stage == PlanStage.renewal);
        return AppPage(
          title: 'جلساتي',
          showBack: !isTab,
          gap: 14,
          children: [
            _childHeader(context, c, therapist),
            if (linked)
              ..._withTherapist(context, c, therapist)
            else if (stage != PlanStage.none)
              CarePlanStatusCard(child: c)
            else
              ..._noTherapist(context, c),
          ],
        );
      },
    );
  }

  Widget _childHeader(BuildContext context, ChildProfile c, Therapist? t) {
    final stage = planStageOf(c);
    final (status, color) = t != null && stage != PlanStage.none && stage != PlanStage.declined
        ? ('${t.gender == 'ذكر' ? 'الأخصائي' : 'الأخصائية'}: ${t.name}', uiGrey)
        : stage == PlanStage.pending
            ? ('بانتظار موافقة الأخصائي', AppColors.warningDark)
            : ('بانتظار أخصائي', AppColors.warningDark);
    return AppCard(
      child: Row(
        children: [
          ChildAvatar(radius: 24, name: c.name, photo: c.photo),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(c.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
                    ),
                    const SizedBox(width: 6),
                    AppPill('${c.age} سنوات', bg: AppPill.teal.$1, fg: AppPill.teal.$2),
                  ],
                ),
                Text(status, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          if (demoChildren.length > 1)
            AbberButton.secondary('تبديل',
                onTap: () => showChildSwitcherSheet(context),
                icon: Icons.keyboard_arrow_down,
                iconAfter: true,
                size: AbberButtonSize.small,
                expand: false),
        ],
      ),
    );
  }

  List<Widget> _noTherapist(BuildContext context, ChildProfile c) {
    final top = [...demoTherapists]..sort((a, b) => b.rating.compareTo(a.rating));
    void browse() =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => TherapistsBrowseScreen(child: c)));
    return [
      AppCard(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.primaryLight,
              child: Icon(Icons.person_search_outlined, size: 34, color: uiTealDark),
            ),
            const SizedBox(height: 14),
            Text('لا يوجد أخصائي لـ ${c.firstName} بعد',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: uiInk)),
            const SizedBox(height: 6),
            Text('اختر أخصائيًا يتقن لغة الإشارة، ليتابع تقدّم ${c.firstName} وتحجزوا جلساته معًا.',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.45, color: uiGrey)),
            const SizedBox(height: 16),
            PrimaryButton('تصفّح الأخصائيين', onTap: browse),
          ],
        ),
      ),
      Row(
        children: [
          const Expanded(child: Text('الأعلى تقييمًا', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk))),
          TextButton(onPressed: browse, child: const Text('عرض الكل', style: TextStyle())),
        ],
      ),
      for (final t in top.take(2))
        TherapistBrowseCard(
          therapist: t,
          compact: true,
          onOpen: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => TherapistProfileScreen(therapist: t, initialChild: c))),
        ),
    ];
  }

  List<Widget> _withTherapist(BuildContext context, ChildProfile c, Therapist t) {
    final now = childModeClock();
    final mine = bookingsOf(c);
    final upcoming = mine.where((b) => b.end.isAfter(now)).toList()..sort((a, b) => a.start.compareTo(b.start));
    final past = mine.where((b) => !b.end.isAfter(now)).toList()..sort((a, b) => b.start.compareTo(a.start));
    final canBook = subscriptionOf(c) != null && sessionsLeft(c) > 0;
    return [
      Row(
        children: [
          Expanded(
            child: Text(t.gender == 'ذكر' ? 'أخصائي ${c.firstName}' : 'أخصائية ${c.firstName}',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
          ),
          TextButton(
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => TherapistsBrowseScreen(child: c))),
            child: Text(t.gender == 'ذكر' ? 'تغيير الأخصائي' : 'تغيير الأخصائية',
                style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
      TherapistBrowseCard(
        therapist: t,
        compact: true,
        onOpen: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => TherapistProfileScreen(therapist: t, initialChild: c))),
      ),
      CarePlanStatusCard(child: c),
      if (upcoming.isNotEmpty) ...[
        const Text('الجلسة القادمة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
        _upcoming(context, c, upcoming.first),
      ],
      if (canBook)
        PrimaryButton('احجز جلسة',
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => SelectDateTimeScreen(child: c, therapist: t)))),
      if (past.isNotEmpty) ...[
        const Text('الجلسات السابقة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
        for (final b in past) _past(context, b),
      ],
    ];
  }

  Widget _upcoming(BuildContext context, ChildProfile c, SessionBooking b) {
    final live = isJoinable(b);
    return AppCard(
      onTap: () => showBookingDetails(context, c, b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppPill(live ? '● انضم الآن' : 'الجلسة القادمة',
                  bg: (live ? AppPill.success : AppPill.teal).$1, fg: (live ? AppPill.success : AppPill.teal).$2),
              const Spacer(),
              b.inPerson
                  ? AppPill('حضوري', bg: AppPill.teal.$1, fg: AppPill.teal.$2, icon: Icons.location_on_outlined)
                  : AppPill('مكالمة فيديو', bg: AppPill.teal.$1, fg: AppPill.teal.$2, icon: Icons.videocam_outlined),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.calendar_month_outlined, color: uiTealDark),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fullDate(b.start), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: uiInk)),
                    Text(timeRange(b.start, b.end), style: const TextStyle(fontSize: 14, color: uiTealDark)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: uiLine),
          Row(
            children: [
              Expanded(child: Text('${b.modeLabel} مدتها ${b.minutes} دقيقة', style: const TextStyle(fontSize: 12, color: uiGrey))),
              AppPill('بتوقيتك المحلي', bg: AppPill.neutral.$1, fg: AppPill.neutral.$2),
            ],
          ),
          if (b.inPerson && b.therapist.inPersonAddress.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, size: 18, color: uiTealDark),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(b.therapist.inPersonAddress,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: uiInk))),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// جلسة خلص وقتها: ولي الأمر بيأكّد "تمت الجلسة" (COMPLETED) ← بتتحوّل حصة
  /// الأخصائي (80%) وعبّر بتحتفظ بالعمولة (20%).
  Future<void> _confirmDone(BuildContext context, SessionBooking b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('هل تمت الجلسة؟'),
        content: Text('أكّد أن جلسة ${fullDate(b.start)} مع ${b.therapist.name} تمّت، ليحصل الأخصائي على أجرها.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('ليس بعد')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('نعم، تمت')),
        ],
      ),
    );
    if (ok == true) markSessionCompleted(b);
  }

  Widget _past(BuildContext context, SessionBooking b) => AppCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${b.modeLabel} مع ${b.therapist.name}',
                      overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: uiInk)),
                  Text('${fullDate(b.start)} • ${b.completed ? 'مكتملة' : 'بانتظار تأكيدك'}',
                      style: TextStyle(fontSize: 12, color: b.completed ? uiGrey : AppColors.warningDark)),
                ],
              ),
            ),
            if (b.completed)
              TextButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => SessionSummaryScreen(child: currentChild, booking: b))),
                child: const Text('الملخّص'),
              )
            else
              AbberButton.secondary('تمت الجلسة',
                  onTap: () => _confirmDone(context, b),
                  size: AbberButtonSize.small,
                  expand: false),
          ],
        ),
      );
}
