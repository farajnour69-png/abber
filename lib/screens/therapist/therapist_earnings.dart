import 'package:flutter/material.dart';

import '../../models/care_plan_data.dart' show arabicMonths, payments;
import '../../models/child_progress.dart' show childModeClock;
import '../../models/therapist.dart';
import '../../models/therapist_subscription.dart';
import '../../models/therapist_workspace.dart' show therapistMonth;
import '../../theme/app_colors.dart';
import 'therapist_widgets.dart';

// ===================================================================
// الأرباح (Figma: Therapist 20): دفعات هذا الشهر، أرباح الشهر، خطتي، المعاملات
// - الأهالي بيدفعوا للأخصائي مباشرة (جوال باي / بنك / محفظة) وهو بيأكد الاستلام،
//   فالدفعة بتوصله كاملة. التطبيق ما بيستلم مبالغ وما في سحب.
// - بعد الفترة المجانية بيدفع لعبّر 15% من أرباح كل شهر (فاتورة الاشتراك).
// TODO: Firestore (payments المؤكدة من الأخصائي)
// ===================================================================

class EarningTxn {
  const EarningTxn({required this.title, required this.date, required this.amount, this.method = 'جوال باي'});
  final String title;
  final DateTime date;
  final double amount;

  /// طريقة الدفع اللي حوّل فيها ولي الأمر
  final String method;
}

/// دفعات الديمو (زي التصميم): 11 اشتراك هالشهر، و10 الشهر الماضي
final therapistLedger = ValueNotifier<List<EarningTxn>>(_demoLedger());

List<EarningTxn> _demoLedger() {
  final now = childModeClock();
  const kids = ['آدم حسن', 'لينا عودة', 'يوسف صالح', 'عمر خليل'];
  const methods = ['جوال باي', 'بنك فلسطين', 'جوال باي', 'محفظة إلكترونية'];
  final days = now.day.clamp(1, 28);
  return [
    for (var i = 0; i < 11; i++)
      EarningTxn(
        title: 'اشتراك ${kids[i % kids.length]}',
        date: DateTime(now.year, now.month, 1 + (i * 5) % days, 10 + i % 6),
        amount: 36,
        method: methods[i % methods.length],
      ),
    for (var i = 0; i < 10; i++)
      EarningTxn(
        title: 'اشتراك ${kids[i % kids.length]}',
        date: DateTime(now.year, now.month - 1, 2 + i * 2, 11),
        amount: 36,
        method: methods[i % methods.length],
      ),
  ];
}

void resetTherapistLedger() => therapistLedger.value = _demoLedger();

/// كل الدفعات المؤكدة (الديمو + اللي أكّدها الأخصائي من الأهالي) من الأحدث
List<EarningTxn> ledgerOf(Therapist t) {
  final live = [
    for (final p in payments.value)
      if (p.therapist.name == t.name)
        EarningTxn(
          title: 'اشتراك ${p.childName}',
          date: p.paidAt,
          amount: p.amountUsd.toDouble(),
          method: p.method,
        ),
  ];
  return [...therapistLedger.value, ...live]..sort((a, b) => b.date.compareTo(a.date));
}

/// دفعات شهر معيّن
List<EarningTxn> paymentsInMonth(Therapist t, int year, int month) =>
    [for (final x in ledgerOf(t)) if (x.date.year == year && x.date.month == month) x];

double monthIncome(Therapist t, int year, int month) =>
    paymentsInMonth(t, year, month).fold(0.0, (s, x) => s + x.amount);

String money(double v) => '\$${v.abs().toStringAsFixed(2)}';

class TherapistEarningsView extends StatelessWidget {
  const TherapistEarningsView({super.key, required this.therapist, this.onEditPlan});
  final Therapist therapist;
  final VoidCallback? onEditPlan;

  void _all(BuildContext context) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => _AllTransactionsScreen(therapist: therapist)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([therapistLedger, payments]),
        builder: (context, _) {
          final now = childModeClock();
          final all = ledgerOf(therapist);
          final month = paymentsInMonth(therapist, now.year, now.month);
          final total = month.fold(0.0, (s, x) => s + x.amount);
          final plan = therapist.carePlan;
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            children: [
              const Center(
                child: Text('الأرباح', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: tInk)),
              ),
              const SizedBox(height: 16),
              _incomeCard(context, total),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text('أرباح ${arabicMonths[now.month - 1]} ${now.year}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tInk)),
                  ),
                  TChip('+${therapistMonth.change}% عن الشهر الماضي', fg: AppColors.successDark, bg: AppColors.successLight),
                ],
              ),
              const SizedBox(height: 10),
              TCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('إجمالي الاشتراكات',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: tInk)),
                              Text('${month.length} اشتراكًا فعّالًا × ${money(plan.priceUsd.toDouble())}',
                                  style: const TextStyle(fontSize: 12, color: tMuted)),
                            ],
                          ),
                        ),
                        Text(money(total), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                      ],
                    ),
                    const Divider(height: 24, color: AppColors.neutralLight),
                    Row(
                      children: [
                        const Expanded(
                          child: Text('صافي أرباح الشهر',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                        ),
                        Text(money(total),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tTealDark)),
                      ],
                    ),
                  ],
                ),
              ),
              TCard(
                onTap: onEditPlan,
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.description_outlined, color: tTealDark),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('خطتي الشهرية',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                          Text('لكل طفل شهريًا · تصلك كاملة ${money(plan.priceUsd.toDouble())}',
                              style: const TextStyle(fontSize: 12, color: tMuted)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: tMuted),
                  ],
                ),
              ),
              Row(
                children: [
                  const Expanded(
                    child: Text('المعاملات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tInk)),
                  ),
                  TextButton(
                    onPressed: () => _all(context),
                    child: const Text('عرض الكل', style: TextStyle()),
                  ),
                ],
              ),
              TCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Column(
                  children: [
                    for (final (i, x) in all.take(4).indexed) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.neutralLight),
                      TransactionRow(x),
                    ],
                    if (all.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('لا توجد دفعات بعد', style: TextStyle(color: tMuted)),
                      ),
                  ],
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, size: 20, color: tMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        'يدفع لك الأهالي مباشرة عبر بوابات الدفع خارج التطبيق. بعد الفترة المجانية، '
                        'تدفع لعبّر $commissionPercent من أرباح كل شهر.',
                        style: const TextStyle(fontSize: 12, height: 1.5, color: tMuted)),
                  ),
                ],
              ),
            ],
          );
        },
      );

  Widget _incomeCard(BuildContext context, double total) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: tTeal, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('دفعات هذا الشهر', style: TextStyle(fontSize: 13, color: Colors.white)),
            const SizedBox(height: 4),
            Text(money(total), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: Colors.white)),
            const Text('تصلك مباشرة من الأهالي عبر بوابات الدفع', style: TextStyle(fontSize: 12, color: Colors.white)),
            const SizedBox(height: 12),
            AbberButton.secondary('كشف الدفعات',
                size: AbberButtonSize.small, icon: Icons.upload_rounded, onTap: () => _all(context)),
          ],
        ),
      );
}

/// سطر دفعة: سهم لتحت، العنوان والتاريخ وطريقة الدفع، والمبلغ
class TransactionRow extends StatelessWidget {
  const TransactionRow(this.x, {super.key});
  final EarningTxn x;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.successLight,
              child: Icon(Icons.arrow_downward_rounded, color: AppColors.successDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(x.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tInk)),
                  Text('${x.date.day} ${arabicMonths[x.date.month - 1]} · عبر ${x.method}',
                      style: const TextStyle(fontSize: 12, color: tMuted)),
                ],
              ),
            ),
            Text('+${money(x.amount)}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.successDark)),
          ],
        ),
      );
}

class _AllTransactionsScreen extends StatelessWidget {
  const _AllTransactionsScreen({required this.therapist});
  final Therapist therapist;

  @override
  Widget build(BuildContext context) => TPage(
        title: 'كشف الدفعات',
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  for (final (i, x) in ledgerOf(therapist).indexed) ...[
                    if (i > 0) const Divider(height: 1, color: AppColors.neutralLight),
                    TransactionRow(x),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}
