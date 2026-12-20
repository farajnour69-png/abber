import 'package:flutter/material.dart';

import '../demo.dart';
import '../models/care_plan_data.dart';
import '../models/child_progress.dart' show childModeClock;
import '../models/therapist.dart';
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import '../widgets/empty_state.dart';
import 'child_switcher_sheet.dart';
import 'link_therapist_screens.dart';
import 'main_shell.dart' show mainShellTab;

/// سطر بسجل المدفوعات: دفعة وصلت ("مدفوع") أو بانتظار الـ Webhook ("قيد التأكيد")
class PaymentEntry {
  const PaymentEntry({
    required this.childName,
    required this.amountUsd,
    required this.method,
    required this.at,
    required this.renewal,
    required this.paid,
    this.invoice,
  });

  final String childName, method;
  final int amountUsd;
  final DateTime at;
  final bool renewal, paid;
  final String? invoice;
}

/// DEMO: دفعات آدم الشهرية السابقة (آخر 3 شهور، يوم 6)
List<PaymentEntry> _demoHistory() {
  if (!demoMode) return const [];
  final now = childModeClock();
  final t = demoTherapists.first;
  const invoices = ['#097', '#109', '#124'];
  const methods = ['جوال باي', 'بنك فلسطين', 'جوال باي'];
  return [
    for (var i = 0; i < 3; i++)
      PaymentEntry(
        childName: 'آدم حسن',
        amountUsd: t.carePlan.priceUsd,
        method: methods[i],
        at: DateTime(now.year, now.month - 2 + i, 6),
        renewal: false,
        paid: true,
        invoice: invoices[i],
      ),
  ];
}

/// كل الدفعات (الأحدث أول): التجريبية + اللي وصلت فعلاً + اللي بانتظار التأكيد
List<PaymentEntry> paymentHistory() {
  final list = <PaymentEntry>[
    ..._demoHistory(),
    for (final p in payments.value)
      PaymentEntry(
        childName: p.childName,
        amountUsd: p.amountUsd,
        method: p.method,
        at: p.paidAt,
        renewal: p.renewal,
        paid: true,
        invoice: p.invoice,
      ),
    for (final r in linkRequests.value.values)
      if (r.status == LinkStatus.paymentReview)
        PaymentEntry(
          childName: r.child.name,
          amountUsd: r.therapist.carePlan.priceUsd,
          method: payMethodLabel(r.payMethod ?? PayMethod.jawwalPay),
          at: r.paidAt ?? DateTime.now(),
          renewal: false,
          paid: false,
          invoice: r.invoice,
        ),
    for (final MapEntry(key: child, value: p) in renewalPayments.value.entries)
      PaymentEntry(
        childName: child,
        amountUsd: subscriptions.value[child]?.plan.priceUsd ?? 0,
        method: payMethodLabel(p.method),
        at: p.at,
        renewal: true,
        paid: false,
      ),
  ];
  list.sort((a, b) => b.at.compareTo(a.at));
  return list;
}

String _usd(int v) => '\$$v.00';

class PaymentHistoryScreen extends StatelessWidget {
  const PaymentHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([payments, linkRequests, renewalPayments]),
      builder: (context, _) {
        final all = paymentHistory();
        final year = childModeClock().year;
        final paid = all.where((p) => p.paid && p.at.year == year).toList();
        final total = paid.fold(0, (s, p) => s + p.amountUsd);
        final names = {for (final p in all) p.childName};
        final whose = names.length == 1 ? 'خطة ${names.first.split(' ').first} الشهرية' : 'خطط الأطفال الشهرية';
        return AppPage(
          title: 'سجل المدفوعات',
          children: [
            // 30.2.1 Payment History – Empty
            if (all.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 140),
                child: EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'لا توجد دفعات بعد',
                  text: 'تظهر هنا دفعاتك للأخصائية بعد أول حجز.',
                  action: 'تصفّح الأخصائيين',
                  onAction: () {
                    Navigator.popUntil(context, (r) => r.isFirst);
                    mainShellTab.value = 2;
                  },
                ),
              )
            else
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('إجمالي المدفوع في $year', style: const TextStyle(fontSize: 13, color: uiGrey)),
                  const SizedBox(height: 4),
                  Text(_usd(total), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: uiTealDark)),
                  if (all.isNotEmpty)
                    Text('${_count(paid.length)} · $whose', style: const TextStyle(fontSize: 12, color: uiGrey)),
                ],
              ),
            ),
            if (all.isNotEmpty)
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < all.length; i++) ...[
                      _row(all[i]),
                      if (i != all.length - 1) const Divider(height: 22, color: uiLine),
                    ],
                  ],
                ),
              ),
            const InfoNote('تصلك فاتورة على بريدك بعد تأكيد كل دفعة.'),
          ],
        );
      },
    );
  }

  static String _count(int n) => switch (n) {
        1 => 'دفعة واحدة',
        2 => 'دفعتان',
        >= 3 && <= 10 => '$n دفعات',
        _ => '$n دفعة',
      };

  Widget _row(PaymentEntry p) {
    final month = arabicMonths[p.at.month - 1];
    final title = '${p.renewal ? 'تجديد' : 'خطة'} $month';
    final sub = [
      '${p.at.day} $month',
      p.method,
      if (p.invoice != null) 'فاتورة ${p.invoice!.replaceFirst('#', '')}',
    ].join(' · ');
    final multi = demoChildren.length > 1;
    return Row(
      children: [
        const CircleAvatar(
          radius: 21,
          backgroundColor: AppColors.primaryLight,
          child: Icon(Icons.receipt_outlined, color: uiTealDark, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(multi ? '$title · ${p.childName.split(' ').first}' : title,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: uiInk)),
              Text(sub, style: const TextStyle(fontSize: 12, color: uiGrey)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(_usd(p.amountUsd), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: uiInk)),
            const SizedBox(height: 4),
            p.paid
                ? AppPill('مدفوع', bg: AppPill.success.$1, fg: AppPill.success.$2)
                : AppPill('قيد التأكيد', bg: AppColors.warningLightHover, fg: AppColors.warningDark),
          ],
        ),
      ],
    );
  }
}
