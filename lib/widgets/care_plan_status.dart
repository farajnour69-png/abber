import 'package:flutter/material.dart';
import 'abber_button.dart';

import '../models/care_plan_data.dart';
import '../models/child_progress.dart' show childModeClock;
import '../models/therapist.dart';
import '../screens/browse_therapists_screen.dart';
import '../screens/care_plan_screens.dart';
import '../screens/child_switcher_sheet.dart';
import '../screens/link_therapist_screens.dart';
import '../theme/app_colors.dart';

// ===================================================================
// حالة خطة الرعاية لطفل (من التصميم: Care Plan – Status / Entry):
// الطلب ← الموافقة ← الدفع ← التأكيد، وبعدها مفعّلة أو بدها تجديد.
// ===================================================================

enum PlanStage { none, pending, awaitingPayment, paymentReview, declined, active, renewal }

/// كم يوم قبل نهاية الخطة بنطلب التجديد
const renewalNoticeDays = 3;

PlanStage planStageOf(ChildProfile c) {
  final sub = subscriptions.value[c.name];
  if (sub != null) {
    final left = sub.ends.difference(childModeClock()).inDays;
    return sub.isActive && left >= renewalNoticeDays ? PlanStage.active : PlanStage.renewal;
  }
  return switch (linkStatusOf(c)) {
    LinkStatus.pending => PlanStage.pending,
    LinkStatus.accepted => PlanStage.awaitingPayment,
    LinkStatus.paymentReview => PlanStage.paymentReview,
    LinkStatus.declined => PlanStage.declined,
    _ => PlanStage.none,
  };
}

/// الأخصائي المرتبط بالطفل أو اللي طلب منه
Therapist? planTherapistOf(ChildProfile c) =>
    subscriptions.value[c.name]?.therapist ?? linkRequests.value[c.name]?.therapist ?? therapistByName(c.therapist);

/// (العنوان، اللون، الأيقونة، نص الحبّة، الشرح، الخطوة الحالية 0..3)
({String title, Color color, Color soft, IconData icon, String pill, String text, int step}) _look(
    PlanStage s, ChildProfile c, Therapist? t) {
  final name = t?.name ?? 'الأخصائي';
  final sub = subscriptions.value[c.name];
  final r = linkRequests.value[c.name];
  switch (s) {
    case PlanStage.pending:
      return (title: 'بانتظار موافقة $name', color: AppColors.warning, soft: AppColors.warningLight, icon: Icons.hourglass_empty_rounded,
          pill: 'قيد المراجعة', text: 'يراجع $name طلبك ويرد عادةً خلال يومين.', step: 1);
    case PlanStage.awaitingPayment:
      final secs = (r!.payBy ?? DateTime.now().add(paymentWindow)).difference(DateTime.now()).inSeconds;
      final left = secs <= 0 ? 0 : (secs / 60).ceil();
      return (title: 'وافق $name على الموعد', color: AppColors.primary, soft: AppColors.primaryLight, icon: Icons.account_balance_wallet_outlined,
          pill: 'متبقٍ $left دقيقة', text: 'ادفع الخطة الشهرية خلال ${paymentWindow.inMinutes} دقيقة لتأكيد الحجز.', step: 2);
    case PlanStage.paymentReview:
      return (title: 'جارٍ تأكيد الدفع', color: AppColors.secondary, soft: AppColors.secondaryLight, icon: Icons.receipt_long_outlined,
          pill: 'قيد التأكيد', text: 'نتحقق من وصول دفعتك، عادةً خلال دقائق.', step: 3);
    case PlanStage.declined:
      return (title: 'لم يتم تأكيد الحجز', color: AppColors.error, soft: AppColors.errorLight, icon: Icons.close_rounded,
          pill: 'مرفوض', text: '$name غير متاح في هذا الموعد.', step: 1);
    case PlanStage.renewal when renewalPayments.value[c.name]?.missingAt != null:
      return (title: 'لم تصل دفعة التجديد', color: AppColors.warningDarker, soft: AppColors.warningLight, icon: Icons.receipt_long_outlined,
          pill: 'تحتاج متابعة', text: 'تأكد من الرقم والمبلغ، ثم أعد إرسال الإيصال.', step: 1);
    case PlanStage.renewal when renewalPayments.value.containsKey(c.name):
      return (title: 'بانتظار تأكيد الدفعة', color: AppColors.secondary, soft: AppColors.secondaryLight, icon: Icons.receipt_long_outlined,
          pill: 'قيد التأكيد', text: 'أرسلنا إيصال التجديد إلى $name، وتتجدد الخطة بعد تأكيد الاستلام.', step: 1);
    case PlanStage.renewal:
      final days = sub!.ends.difference(childModeClock()).inDays;
      return (title: 'حان موعد تجديد الخطة', color: AppColors.primary, soft: AppColors.primaryLight, icon: Icons.autorenew_rounded,
          pill: sub.isActive ? 'متبقٍ ${days < 1 ? 1 : days} أيام' : 'انتهت', text: 'حوّل المبلغ عبر جوال باي أو البنك أو المحفظة وارفع الإيصال.', step: 2);
    case PlanStage.active:
      return (title: 'خطة الرعاية الشهرية', color: AppColors.success, soft: AppColors.successLight, icon: Icons.check_rounded,
          pill: 'مفعّلة', text: '', step: 3);
    case PlanStage.none:
      return (title: '', color: AppColors.primary, soft: AppColors.primaryLight, icon: Icons.link, pill: '', text: '', step: 0);
  }
}

/// "حجزت جلسة واحدة من جلستين هذا الشهر"
String bookedLine(ChildProfile c) {
  final plan = subscriptions.value[c.name]!.plan;
  final n = sessionsBooked(c);
  final booked = switch (n) { 0 => 'لم تحجز أي جلسة', 1 => 'حجزت جلسة واحدة', 2 => 'حجزت جلستين', _ => 'حجزت $n جلسات' };
  // بعد "من" المثنّى بالياء: "من جلستين"
  final total = plan.sessionsPerMonth == 2 ? 'جلستين' : sessionsCount(plan.sessionsPerMonth);
  return '$booked من $total هذا الشهر';
}

/// شو بيصير لما ولي الأمر يكبس على الخطة (أو زرّها)
void openPlanAction(BuildContext context, ChildProfile c) {
  final s = planStageOf(c);
  final t = planTherapistOf(c);
  final Widget screen = switch (s) {
    PlanStage.pending || PlanStage.awaitingPayment || PlanStage.paymentReview => LinkRequestScreen(child: c),
    PlanStage.declined => t == null
        ? TherapistsBrowseScreen(child: c)
        : SelectDateTimeScreen(child: c, therapist: t, firstSession: true),
    PlanStage.renewal => PlanRenewalScreen(child: c),
    PlanStage.active => const MyPlanScreen(),
    PlanStage.none => TherapistsBrowseScreen(child: c),
  };
  if (s == PlanStage.declined) cancelLinkRequest(c);
  Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}

/// بطاقة صغيرة بالرئيسية (Care Plan – Entry)
class CarePlanEntry extends StatelessWidget {
  const CarePlanEntry({super.key, required this.child});
  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    final s = planStageOf(child);
    final t = planTherapistOf(child);
    final l = _look(s, child, t);
    final renewalSent = renewalPayments.value.containsKey(child.name);
    final subtitle = switch (s) {
      PlanStage.none => 'ابحث عن أخصائي لـ ${child.firstName}',
      PlanStage.active => 'مفعّلة · ${bookedLine(child).replaceFirst(' هذا الشهر', '').replaceFirst('حجزت ', '')}',
      PlanStage.awaitingPayment => '${l.title} · ${l.pill}',
      PlanStage.renewal when renewalSent => l.title,
      PlanStage.renewal => subscriptions.value[child.name]!.isActive ? 'تنتهي بعد ${l.pill.replaceFirst('متبقٍ ', '')}' : 'انتهت الخطة',
      _ => l.title,
    };
    final action = switch (s) {
      PlanStage.awaitingPayment => 'ادفع الآن',
      PlanStage.renewal when renewalSent => null,
      PlanStage.renewal => 'تجديد',
      PlanStage.declined => 'موعد آخر',
      _ => null,
    };
    return Semantics(
      button: true,
      label: 'خطة الرعاية: $subtitle',
      child: Material(
        color: l.soft,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => openPlanAction(context, child),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: l.color),
            ),
            child: Row(
              children: [
                CircleAvatar(radius: 20, backgroundColor: l.color, child: Icon(l.icon, color: Colors.white, size: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('خطة الرعاية', style: TextStyle(fontSize: 11, color: AppColors.neutralDark)),
                      Text(subtitle,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                    ],
                  ),
                ),
                if (action != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(color: l.color, borderRadius: BorderRadius.circular(14)),
                    child: Text(action, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                  )
                else
                  const Icon(Icons.chevron_right, color: AppColors.textDark),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// البطاقة الكاملة (Care Plan – Status) بجلساتي
class CarePlanStatusCard extends StatelessWidget {
  const CarePlanStatusCard({super.key, required this.child});
  final ChildProfile child;

  static const _steps = ['الطلب', 'الموافقة', 'الدفع', 'التأكيد'];

  @override
  Widget build(BuildContext context) {
    final s = planStageOf(child);
    if (s == PlanStage.none) return const SizedBox.shrink();
    final t = planTherapistOf(child);
    final l = _look(s, child, t);
    final action = switch (s) {
      PlanStage.awaitingPayment => 'ادفع الآن',
      PlanStage.renewal when renewalPayments.value.containsKey(child.name) => null,
      PlanStage.renewal => 'تجديد الخطة',
      PlanStage.declined => 'اختيار موعد آخر',
      _ => null,
    };
    final steps = s == PlanStage.renewal ? const ['الدفع', 'التأكيد'] : _steps;
    final current = s == PlanStage.renewal ? 0 : l.step;
    final failed = s == PlanStage.declined;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.neutralLightHover),
        boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: l.soft,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                CircleAvatar(radius: 18, backgroundColor: l.color, child: Icon(l.icon, color: Colors.white, size: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(l.title,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color.lerp(l.color, Colors.black, 0.35))),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
                  child: Text(l.pill, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: s == PlanStage.active
                ? _active(context)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l.text, style: const TextStyle(fontSize: 13, color: AppColors.textDark)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (var i = 0; i < steps.length; i++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                child: Column(
                                  children: [
                                    Container(
                                      height: 4,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(2),
                                        color: i < current
                                            ? l.color
                                            : i == current
                                                ? (failed ? AppColors.error : l.color.withValues(alpha: 0.45))
                                                : AppColors.neutralLightActive,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(steps[i],
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: i == current ? FontWeight.w700 : FontWeight.w400,
                                            color: i == current ? Color.lerp(l.color, Colors.black, 0.35) : AppColors.neutralDark)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (action == null)
                        const Center(
                          child: Text('لا يلزمك أي إجراء الآن', style: TextStyle(fontSize: 12, color: AppColors.neutralDark)),
                        )
                      else
                        // زر جوّا الكرت: Small 40
                        AbberButton(action,
                            kind: failed ? AbberButtonKind.secondary : AbberButtonKind.primary,
                            size: AbberButtonSize.small,
                            onTap: () => openPlanAction(context, child)),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _active(BuildContext context) {
    final sub = subscriptions.value[child.name]!;
    final plan = sub.plan;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: sessionsBooked(child) / plan.sessionsPerMonth,
            minHeight: 6,
            backgroundColor: AppColors.neutralLight,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: Text(bookedLine(child), style: const TextStyle(fontSize: 12, color: AppColors.neutralDark))),
            Text('${plan.price} / شهريًا',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryDarkHover)),
          ],
        ),
      ],
    );
  }
}
