import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../../models/care_plan_data.dart' show arabicMonths, longDate;
import '../../models/helper_chat.dart' show clockOnly;
import '../../models/therapist.dart';
import '../../models/therapist_subscription.dart';
import '../../theme/app_colors.dart';
import '../payment_receipt_screens.dart' show ReceiptUpload, pickReceiptImage;
import '../settings_screens.dart' show ContactSupportScreen;
import 'therapist_earnings.dart';
import 'therapist_widgets.dart';

String _monthYear(DateTime d) => '${arabicMonths[d.month - 1]} ${d.year}';
String _dayMonth(DateTime d) => '${d.day} ${arabicMonths[d.month - 1]}';

/// مبلغ الفاتورة المفتوحة: 15% من دفعات شهرها
({List<EarningTxn> items, double income, double due}) invoiceOf(Therapist t) {
  final sub = subscriptionOfTherapist(t);
  final m = sub.invoiceMonth;
  final items = paymentsInMonth(t, m.year, m.month);
  final income = items.fold(0.0, (s, x) => s + x.amount);
  return (items: items, income: income, due: income * platformCommission);
}

/// «إدارة الاشتراك والدفع»: بيفتح الشاشة المناسبة لحالة الاشتراك
void openSubscriptionPayment(BuildContext context, Therapist t) {
  final sub = subscriptionOfTherapist(t);
  final Widget? screen = switch (sub) {
    _ when sub.underReview => TherapistInvoiceReviewScreen(therapist: t),
    _ when sub.tier == TherapistTier.expired => TherapistOverdueScreen(therapist: t),
    _ when sub.invoiceOpen => TherapistInvoiceScreen(therapist: t),
    _ => null,
  };
  if (screen == null) {
    tSnack(
        context,
        sub.tier == TherapistTier.trial
            ? 'لا توجد مستحقات خلال الفترة المجانية. تصلك أول فاتورة في ${longDate(sub.invoiceIssuedAt)}.'
            : 'لا توجد فاتورة مستحقة الآن. تصدر الفاتورة القادمة في ${longDate(sub.invoiceIssuedAt)}.');
    return;
  }
  Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}

/// بطاقة الاشتراك (بتنعرض بـ "حسابي" وبشاشة الاشتراك)
class SubscriptionSummaryCard extends StatelessWidget {
  const SubscriptionSummaryCard({super.key, required this.sub, this.compact = false});
  final TherapistSubscription sub;

  /// نسخة "حسابي": العنوان "الفترة المجانية" ونص الانتهاء
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tier = sub.tier;
    final trial = tier == TherapistTier.trial;
    final (chip, chipFg, chipBg) = switch (tier) {
      TherapistTier.trial => ('مجاني', AppColors.successDark, AppColors.successLight),
      _ when sub.underReview => ('قيد المراجعة', AppColors.secondaryDark, AppColors.secondaryLight),
      TherapistTier.active => ('فعّال', AppColors.successDark, AppColors.successLight),
      TherapistTier.expired => ('متأخر', AppColors.errorDark, AppColors.errorLight),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(compact && trial ? 'الفترة المجانية' : 'اشتراك الأخصائي',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tInk)),
              ),
              TChip(chip, fg: chipFg, bg: chipBg, icon: trial ? Icons.card_giftcard_rounded : null),
            ],
          ),
          const SizedBox(height: 6),
          if (compact)
            Text(
                trial
                    ? 'أول $freeTrialMonths أشهر من انضمامك مجاناً'
                    : tier == TherapistTier.expired
                        ? 'فات موعد دفع اشتراك ${_monthYear(sub.invoiceMonth)}، وملفك مخفي من البحث مؤقتًا'
                        : '$commissionPercent من أرباحك الشهرية · الفاتورة القادمة ${longDate(sub.invoiceIssuedAt)}',
                style: const TextStyle(fontSize: 13, color: AppColors.neutralDarkActive))
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(trial ? 'مجاناً' : commissionPercent,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: tTealDark)),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(trial ? '/ أول $freeTrialMonths أشهر' : '/ من أرباحك الشهرية',
                      style: const TextStyle(fontSize: 13, color: tMuted)),
                ),
              ],
            ),
            if (trial)
              Text('بعدها $commissionPercent من أرباحك الشهرية',
                  style: const TextStyle(fontSize: 12, color: AppColors.neutralDarkActive)),
          ],
          if (trial) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(compact ? 'الشهر ${sub.trialMonth} من $freeTrialMonths' : 'الشهر الحالي',
                      style: const TextStyle(fontSize: 12, color: tInk)),
                ),
                Text(compact ? 'متبقٍّ ${sub.trialMonthsLeft} أشهر' : '${sub.trialMonth} من $freeTrialMonths',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: tTealDark)),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: sub.trialMonth / freeTrialMonths,
                minHeight: 8,
                color: tTeal,
                backgroundColor: AppColors.surface,
              ),
            ),
            if (compact) ...[
              const SizedBox(height: 10),
              Text(
                  'تنتهي الفترة المجانية في ${longDate(sub.trialEndsAt)}، وبعدها تدفع شهريًا $commissionPercent '
                  'من أرباحك عبر بوابات الدفع خارج التطبيق.',
                  style: const TextStyle(fontSize: 13, height: 1.4, color: tInk)),
            ],
          ],
        ],
      ),
    );
  }
}

Widget _kv(String k, String v, {Color color = tInk}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(k, style: const TextStyle(fontSize: 13, color: tMuted))),
          Text(v, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );

Widget _note(String text) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: tMuted),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12, height: 1.5, color: tInk))),
        ],
      ),
    );

/// الاشتراك (Therapist 25.1)
class TherapistSubscriptionScreen extends StatelessWidget {
  const TherapistSubscriptionScreen({super.key, required this.therapist});
  final Therapist therapist;

  @override
  Widget build(BuildContext context) => TPage(
        title: 'الاشتراك',
        body: ValueListenableBuilder(
          valueListenable: therapistSubscriptions,
          builder: (context, _, _) {
            final sub = subscriptionOfTherapist(therapist);
            final trial = sub.tier == TherapistTier.trial;
            return ListView(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                SubscriptionSummaryCard(sub: sub),
                const SizedBox(height: 16),
                TCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Column(
                    children: [
                      _kv('بداية الاشتراك', longDate(sub.joinedAt)),
                      _kv(trial ? 'نهاية الفترة المجانية' : 'انتهت الفترة المجانية', longDate(sub.trialEndsAt)),
                      if (!trial) _kv('آخر موعد للدفع', longDate(sub.nextDueAt)),
                      _kv('طريقة الدفع', 'بوابات دفع خارجية'),
                    ],
                  ),
                ),
                TCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('يشمل الاشتراك', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tInk)),
                      const SizedBox(height: 8),
                      for (final p in subscriptionIncludes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              const Icon(Icons.check_rounded, size: 18, color: tTeal),
                              const SizedBox(width: 8),
                              Expanded(child: Text(p, style: const TextStyle(fontSize: 14, color: tInk))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                tButton('إدارة الاشتراك والدفع', () => openSubscriptionPayment(context, therapist),
                    fg: AppColors.onPrimary),
                const SizedBox(height: 14),
                _note('الدفع يتم عبر بوابات الدفع خارج التطبيق. نرسل لك تذكيرًا قبل انتهاء الفترة المجانية بأسبوعين.'),
              ],
            );
          },
        ),
      );
}

// ===================================================================
// 25.2 فاتورة الاشتراك الشهرية
// ===================================================================

class TherapistInvoiceScreen extends StatefulWidget {
  const TherapistInvoiceScreen({super.key, required this.therapist});
  final Therapist therapist;

  @override
  State<TherapistInvoiceScreen> createState() => _TherapistInvoiceScreenState();
}

class _TherapistInvoiceScreenState extends State<TherapistInvoiceScreen> {
  String? _receipt;

  Widget _copyRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12, color: tMuted)),
                  Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                ],
              ),
            ),
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: value));
                  tSnack(context, 'تم نسخ $label');
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy_rounded, size: 16, color: tTeal),
                      SizedBox(width: 4),
                      Text('نسخ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: tTeal)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = widget.therapist;
    final sub = subscriptionOfTherapist(t);
    final inv = invoiceOf(t);
    return TPage(
      title: 'فاتورة الاشتراك',
      bottom: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: tButton(
              'أرسلت الدفعة',
              _receipt == null
                  ? null
                  : () {
                      sendSubscriptionPayment(t, _receipt!);
                      Navigator.pushReplacement(
                          context, MaterialPageRoute(builder: (_) => TherapistInvoiceReviewScreen(therapist: t)));
                    }),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          // الأدمن رفض الإيصال السابق ← السبب + إعادة الإرسال
          if (invoiceRejection.value case final note?)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(14)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.errorDark),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('لم يُقبل الإيصال السابق: $note\n${t.g('أرسل', 'أرسلي')} إيصالًا جديدًا.',
                        style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.errorDark)),
                  ),
                ],
              ),
            ),
          TCard(
            child: Column(
              children: [
                Text('اشتراك عبّر · ${_monthYear(sub.invoiceMonth)}', style: const TextStyle(fontSize: 13, color: tMuted)),
                const SizedBox(height: 4),
                Text(money(inv.due), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w600, color: tInk)),
                const SizedBox(height: 6),
                TChip('ادفع قبل ${longDate(sub.nextDueAt)}',
                    fg: tTealDark, bg: AppColors.primaryLight, icon: Icons.schedule_rounded),
                const Divider(height: 24, color: AppColors.neutralLight),
                _kv('الدفعات المؤكدة', '${inv.items.length} دفعة'),
                _kv('مجموع أرباح الشهر', money(inv.income)),
                _kv('نسبة عبّر', commissionPercent),
                const Divider(height: 16, color: AppColors.neutralLight),
                _kv('المبلغ المطلوب', money(inv.due), color: tTeal),
              ],
            ),
          ),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('الدفعات المحتسبة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                const SizedBox(height: 8),
                for (final x in inv.items.take(3))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(x.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: tInk)),
                              Text('خطة شهرية · ${_dayMonth(x.date)}', style: const TextStyle(fontSize: 12, color: tMuted)),
                            ],
                          ),
                        ),
                        Text(money(x.amount), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tInk)),
                      ],
                    ),
                  ),
                if (inv.items.isEmpty)
                  const Text('لا توجد دفعات مؤكدة في هذا الشهر.', style: TextStyle(fontSize: 13, color: tMuted)),
                if (inv.items.length > 3)
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => TPage(
                                  title: 'الدفعات المحتسبة',
                                  body: ListView(
                                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                    children: [for (final x in inv.items) TransactionRow(x)],
                                  ),
                                ))),
                    child: Text('عرض كل الدفعات (${inv.items.length})', style: const TextStyle(color: tTeal)),
                  ),
              ],
            ),
          ),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('حوّل المبلغ إلى عبّر عبر جوال باي',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      _copyRow('رقم جوال باي', abberPayee.number),
                      _copyRow('اسم صاحب الحساب', abberPayee.holder),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ReceiptUpload(
                  file: _receipt,
                  onTap: () async {
                    final p = await pickReceiptImage();
                    if (p != null && mounted) setState(() => _receipt = p);
                  },
                ),
              ],
            ),
          ),
          _note('تُحسب النسبة من الدفعات التي أكّدت استلامها خلال الشهر فقط. بعد إرسال الإيصال يراجعه فريق عبّر خلال يوم عمل.'),
        ],
      ),
    );
  }
}

// ===================================================================
// 25.3 الاشتراك متأخر · 25.4 قيد المراجعة
// ===================================================================

Widget _hero({required IconData icon, required Color color, required Color soft, required String title,
        required String text, Widget? extra}) =>
    Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          CircleAvatar(radius: 26, backgroundColor: AppColors.surface, child: Icon(icon, size: 28, color: color)),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: tInk)),
          const SizedBox(height: 6),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.5, color: tMuted)),
          ?extra,
        ],
      ),
    );

class TherapistOverdueScreen extends StatelessWidget {
  const TherapistOverdueScreen({super.key, required this.therapist});
  final Therapist therapist;

  Widget _point(bool ok, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(ok ? Icons.check_circle_outline_rounded : Icons.cancel_outlined,
                size: 20, color: ok ? AppColors.success : AppColors.error),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: tInk))),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = therapist;
    final sub = subscriptionOfTherapist(t);
    final due = sub.nextDueAt;
    return TPage(
      title: 'الاشتراك',
      bottom: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              tButton('ادفع الآن', () => Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => TherapistInvoiceScreen(therapist: t)))),
              const SizedBox(height: 12),
              AbberButton.secondary('تواصل مع الدعم',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactSupportScreen()))),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          _hero(
            icon: Icons.warning_amber_rounded,
            color: tInk,
            soft: AppColors.warningLight,
            title: 'ملفك مخفي من البحث مؤقتًا',
            text: 'لم تصل دفعة اشتراك ${arabicMonths[sub.invoiceMonth.month - 1]} (${money(invoiceOf(t).due)}). '
                '${t.g('ادفع', 'ادفعي')} المبلغ ليعود ملفك ظاهرًا للعائلات فورًا بعد التأكيد.',
          ),
          const SizedBox(height: 14),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ماذا يعني ذلك؟', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                const SizedBox(height: 6),
                _point(true, 'جلساتك الحالية مع العائلات مستمرة كالمعتاد.'),
                _point(true, 'يمكنك مراسلة العائلات وكتابة التقارير.'),
                _point(false, 'لا يظهر ملفك في البحث ولا تصلك طلبات حجز جديدة.'),
                _point(false, 'بعد 30 يومًا من التأخير يُعلّق الحساب حتى الدفع.'),
              ],
            ),
          ),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('مواعيد الاشتراك', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                const SizedBox(height: 6),
                _kv('صدرت الفاتورة', longDate(sub.invoiceIssuedAt)),
                _kv('آخر موعد للدفع', longDate(due), color: AppColors.errorDark),
                _kv('تذكير أُرسل', '${due.day - 2} و${due.day} ${arabicMonths[due.month - 1]}'),
                _kv('تعليق الحساب', longDate(due.add(suspendAfter))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TherapistInvoiceReviewScreen extends StatelessWidget {
  const TherapistInvoiceReviewScreen({super.key, required this.therapist});
  final Therapist therapist;

  @override
  Widget build(BuildContext context) {
    final sub = subscriptionOfTherapist(therapist);
    final sent = sub.invoiceSentAt ?? DateTime.now();
    final month = _monthYear(sub.invoiceMonth);
    Widget step(int i, String title, String sub, {bool done = false, bool last = false}) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: done ? AppColors.success : tTealDark,
                    child: Text('$i', style: const TextStyle(fontSize: 11, color: Colors.white)),
                  ),
                  if (!last) Expanded(child: Container(width: 2, color: AppColors.neutralLightActive)),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 15, color: tInk)),
                      Text(sub, style: const TextStyle(fontSize: 13, color: tMuted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
    return TPage(
      title: 'حالة الاشتراك',
      bottom: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: tButton('العودة إلى حسابي', () => Navigator.pop(context)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          TCard(
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.secondary,
                  child: Icon(Icons.receipt_long_outlined, color: Colors.white, size: 26),
                ),
                const SizedBox(height: 12),
                const Text('جارٍ مراجعة دفعة الاشتراك',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: tInk)),
                const SizedBox(height: 6),
                Text('أرسلنا إيصالك إلى فريق عبّر، وسنؤكّد اشتراك ${arabicMonths[sub.invoiceMonth.month - 1]} خلال يوم عمل.',
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.5, color: tMuted)),
                const SizedBox(height: 8),
                const TChip('قيد المراجعة', fg: AppColors.secondaryDark, bg: AppColors.secondaryLight, icon: Icons.lock_rounded),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.access_time, size: 15, color: tMuted),
                    const SizedBox(width: 6),
                    Text('أرسلت الدفعة اليوم الساعة ${clockOnly(sent)}', style: const TextStyle(fontSize: 13, color: tMuted)),
                  ],
                ),
              ],
            ),
          ),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ماذا بعد؟', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: tInk)),
                const SizedBox(height: 12),
                step(1, 'حوّلت المبلغ عبر جوال باي وأرفقت الإيصال.', 'اشتراك $month', done: true),
                step(2, 'يراجع فريق عبّر الإيصال.', 'عادةً خلال يوم عمل'),
                step(3, 'يصلك إشعار بتأكيد الاشتراك.', 'يبقى ملفك ظاهرًا للعائلات أثناء المراجعة', last: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
