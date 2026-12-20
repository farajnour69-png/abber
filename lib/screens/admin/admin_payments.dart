// الأزرار (bottom) بعد المحتوى بالكود زي ما بتظهر بالشاشة
// ignore_for_file: sort_child_properties_last
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/admin_data.dart';
import '../../services/admin_directory.dart';
import '../../theme/app_colors.dart';
import 'admin_shell.dart';
import 'admin_ui.dart';

// ===================================================================
// الأدمن 04 – المدفوعات، و04.1 – مراجعة إيصال اشتراك
// الأهالي بيدفعوا للأخصائي مباشرة، والأخصائي بيدفع لعَبِّر نسبة من أرباحه
// الشهرية بعد الفترة المجانية.
// ===================================================================

enum _Who { guardian, therapist }

enum _PayState { paid, review, waiting, failed }

class _Tx {
  const _Tx({required this.who, required this.name, required this.detail, required this.amount, required this.state, this.at, this.invoice});
  final _Who who;
  final String name, detail;

  /// null = لسا ما في مبلغ («—»)
  final num? amount;
  final _PayState state;
  final DateTime? at;
  final TherapistInvoice? invoice;
}

/// "2026-10" ← "أكتوبر 2026"
String invoiceMonthLabel(String key) {
  final p = key.split('-');
  if (p.length != 2) return key;
  final m = int.tryParse(p[1]) ?? 1;
  return '${aMonths[(m - 1).clamp(0, 11)]} ${p[0]}';
}

/// موعد الفاتورة الجاية بعد قبول فاتورة شهر (نفس لوحة الويب: يوم 7 بعد شهرين)
DateTime nextDueAfter(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]) + 2, 7);
}

class AdminPaymentsTab extends StatefulWidget {
  const AdminPaymentsTab({super.key, required this.ctx});
  final AdminContext ctx;
  @override
  State<AdminPaymentsTab> createState() => _AdminPaymentsTabState();
}

class _AdminPaymentsTabState extends State<AdminPaymentsTab> {
  int _filter = 0;
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  AdminContext get ctx => widget.ctx;

  bool _inMonth(DateTime? d) => d != null && d.year == _month.year && d.month == _month.month;

  List<_Tx> _transactions(AdminDirectory dir) {
    final key = monthKey(_month);
    final txs = <_Tx>[];
    // دفعات الأهالي اللي أكّدها الأخصائي
    for (final p in dir.payments) {
      final at = p.confirmedAt ?? p.paidAt;
      if (!_inMonth(at)) continue;
      final b = dir.booking(p.bookingId);
      txs.add(_Tx(
        who: _Who.guardian,
        name: b?.guardianName.isNotEmpty == true ? b!.guardianName : 'ولي أمر',
        detail: 'ولي أمر · ${switch (p.kind) {
          PaymentKind.plan => 'خطة شهرية',
          PaymentKind.renewal => 'تجديد الخطة',
          PaymentKind.single => 'جلسة واحدة',
        }} · ${at!.day} ${aMonths[at.month - 1]}',
        amount: p.amountUsd,
        state: _PayState.paid,
        at: at,
      ));
    }
    // دفعات لسا ما أكدها الأخصائي، أو «لم تصلني الدفعة»
    for (final b in dir.bookings) {
      if (b.state != BookingState.waitingConfirm || !_inMonth(b.paidAt)) continue;
      txs.add(_Tx(
        who: _Who.guardian,
        name: b.guardianName.isEmpty ? 'ولي أمر' : b.guardianName,
        detail: 'ولي أمر · ${b.singleSession ? 'جلسة واحدة' : 'خطة شهرية'} · ${b.paidAt!.day} ${aMonths[b.paidAt!.month - 1]}',
        amount: b.amountUsd,
        state: b.missingAt != null ? _PayState.failed : _PayState.review,
        at: b.paidAt,
      ));
    }
    // اشتراكات الأخصائيين (فواتير الشهر)
    final invoiced = <String>{};
    for (final i in dir.invoices) {
      if (i.month != key && !_inMonth(i.sentAt)) continue;
      invoiced.add(i.therapistUid);
      txs.add(_Tx(
        who: _Who.therapist,
        name: i.therapistName,
        detail: 'أخصائي · اشتراك ${(dir.config.commission * 100).round()}% · ${invoiceMonthLabel(i.month)}',
        amount: i.amountUsd,
        state: switch (i.status) {
          InvoiceStatus.underReview => _PayState.review,
          InvoiceStatus.approved => _PayState.paid,
          InvoiceStatus.rejected => _PayState.failed,
        },
        at: i.sentAt,
        invoice: i,
      ));
    }
    // أخصائي خلصت فترته وما بعت إيصال هالشهر
    final now = DateTime.now();
    if (_month.year == now.year && _month.month == now.month) {
      for (final t in dir.therapists) {
        if (invoiced.contains(t.uid) || dir.subOf(t.uid) != TherapistSub.expired) continue;
        txs.add(_Tx(
          who: _Who.therapist,
          name: t.name,
          detail: 'أخصائي · اشتراك ${(dir.config.commission * 100).round()}% · بانتظار الإيصال',
          amount: null,
          state: _PayState.waiting,
        ));
      }
    }
    txs.sort((a, b) => (b.at ?? DateTime(9999)).compareTo(a.at ?? DateTime(9999)));
    return txs;
  }

  void _export(List<_Tx> txs) {
    final rows = [
      'الاسم,النوع,التفاصيل,المبلغ,الحالة',
      for (final t in txs)
        [
          t.name,
          t.who == _Who.guardian ? 'ولي أمر' : 'أخصائي',
          t.detail.replaceAll(',', '،'),
          t.amount == null ? '' : '${t.amount}',
          _stateLabel(t.state),
        ].join(','),
    ];
    Clipboard.setData(ClipboardData(text: rows.join('\n')));
    aSnack(context, 'انتسخت المعاملات (CSV) — الصقيها بأي جدول');
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        const ATabTitle('المدفوعات'),
        Expanded(
          child: AdminBody(
            ctx: ctx,
            builder: (dir) {
              final txs = _transactions(dir);
              final guardians = txs.where((t) => t.who == _Who.guardian).toList();
              final therapists = txs.where((t) => t.who == _Who.therapist).toList();
              final failed = txs.where((t) => t.state == _PayState.failed).toList();
              final shown = [txs, guardians, therapists, failed][_filter.clamp(0, 3)];
              final guardianTotal = guardians.where((t) => t.state == _PayState.paid).fold<num>(0, (a, t) => a + (t.amount ?? 0));
              final therapistTotal = therapists.where((t) => t.state == _PayState.paid).fold<num>(0, (a, t) => a + (t.amount ?? 0));
              final plans = dir.bookings.where((b) => b.state == BookingState.paid && !b.singleSession).length;
              final trials = dir.therapists
                  .where((t) => dir.subOf(t.uid) == TherapistSub.trial || dir.subOf(t.uid) == TherapistSub.endingSoon)
                  .length;
              return [
                Row(children: [
                  const Expanded(child: Text('اشتراكات الأخصائيين ودفعات الأهالي', style: aSmall)),
                  _MonthPicker(month: _month, onChanged: (m) => setState(() => _month = m)),
                ]),
                ANote('الأهالي بيدفعوا للأخصائي مباشرة، وبعد الفترة المجانية الأخصائي بيدفع لعَبِّر '
                    '${(dir.config.commission * 100).round()}% من أرباحه الشهرية.'),
                APair(
                  AStat(icon: Icons.payments_outlined, value: aMoney(guardianTotal), label: 'دفعات الأهالي',
                      tint: AppColors.primaryLight, fg: aTeal),
                  AStat(icon: Icons.event_note_outlined, value: '$plans', label: 'خطط شهرية فعّالة',
                      tint: AppColors.secondaryLight, fg: AppColors.secondary),
                ),
                APair(
                  AStat(icon: Icons.account_balance_wallet_outlined, value: aMoney(therapistTotal), label: 'اشتراكات الأخصائيين',
                      tint: AppColors.warningLight, fg: AppColors.warningDarker),
                  AStat(icon: Icons.hourglass_empty_rounded, value: '$trials', label: 'بالفترة المجانية',
                      tint: AppColors.primaryLight, fg: aTeal),
                ),
                AFilters(
                  filters: [
                    (label: 'الكل', count: txs.length, dot: null),
                    (label: 'أولياء الأمور', count: guardians.length, dot: aTeal),
                    (label: 'الأخصائيين', count: therapists.length, dot: AppColors.secondary),
                    (label: 'فشل الدفع', count: failed.length, dot: AppColors.error),
                  ],
                  index: _filter,
                  onChanged: (i) => setState(() => _filter = i),
                ),
                ACard(
                  child: Column(children: [
                    ASectionHeader('المعاملات',
                        trailing: TextButton.icon(
                          onPressed: shown.isEmpty ? null : () => _export(shown),
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: const Text('تصدير'),
                        )),
                    if (shown.isEmpty) const AStateView.empty('ما في معاملات بهالشهر'),
                    ADivided([
                      for (final t in shown)
                        ARow(
                          leading: ALetter(t.name, size: 40),
                          title: t.name,
                          subtitle: t.detail,
                          onTap: t.invoice == null
                              ? null
                              : () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) => AdminInvoiceScreen(ctx: ctx, invoice: t.invoice!))),
                          trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text(t.amount == null ? '—' : aMoney(t.amount!),
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                            APill(_stateLabel(t.state), tone: _stateTone(t.state)),
                          ]),
                        ),
                    ]),
                  ]),
                ),
              ];
            },
          ),
        ),
      ]);
}

String _stateLabel(_PayState s) => switch (s) {
      _PayState.paid => 'مدفوع',
      _PayState.review => 'قيد المراجعة',
      _PayState.waiting => 'بانتظار الدفع',
      _PayState.failed => 'فشل الدفع',
    };

ATone _stateTone(_PayState s) => switch (s) {
      _PayState.paid => ATone.success,
      _PayState.review => ATone.warning,
      _PayState.waiting => ATone.warning,
      _PayState.failed => ATone.error,
    };

class _MonthPicker extends StatelessWidget {
  const _MonthPicker({required this.month, required this.onChanged});
  final DateTime month;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final months = [for (var i = 0; i < 12; i++) DateTime(now.year, now.month - i)];
    return PopupMenuButton<DateTime>(
      tooltip: 'اختيار الشهر',
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final m in months) PopupMenuItem(value: m, child: Text('${aMonths[m.month - 1]} ${m.year}')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: aBorder),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('${aMonths[month.month - 1]} ${month.year}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
        ]),
      ),
    );
  }
}

// ===================================================================
// 04.1 مراجعة إيصال اشتراك
// ===================================================================

class AdminInvoiceScreen extends StatefulWidget {
  const AdminInvoiceScreen({super.key, required this.ctx, required this.invoice});
  final AdminContext ctx;
  final TherapistInvoice invoice;
  @override
  State<AdminInvoiceScreen> createState() => _AdminInvoiceScreenState();
}

class _AdminInvoiceScreenState extends State<AdminInvoiceScreen> {
  bool _busy = false;
  late final Future<Uint8List> _receipt = imageBytes(widget.invoice.receiptPath);

  TherapistInvoice get i => widget.invoice;

  Future<void> _review(bool approve, {String note = ''}) async {
    setState(() => _busy = true);
    try {
      await BillingData.reviewInvoice(i,
          approve: approve, note: note, adminUid: widget.ctx.uid, nextDueAt: approve ? nextDueAfter(i.month) : null);
      await widget.ctx.reload();
      if (!mounted) return;
      aSnack(context, approve ? 'تم تأكيد الاستلام' : 'انرفض الإيصال');
      Navigator.pop(context);
    } catch (_) {
      if (mounted) aSnack(context, 'ما زبط. تأكد من الاتصال وحاول مرة تانية.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openFull(Uint8List bytes) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: const Text('الإيصال')),
            body: Center(child: InteractiveViewer(child: Image.memory(bytes))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final dir = widget.ctx.dir;
    final commission = dir?.config.commission ?? 0.15;
    final expected = i.paymentsTotalUsd * commission;
    final matches = (expected - i.amountUsd).abs() < 0.01;
    final specialty = dir?.therapistInfo[i.therapistUid]?.specialty ?? 'أخصائي';
    return APage(
      title: 'مراجعة إيصال اشتراك',
      children: [
        ACard(
          child: Row(children: [
            ALetter(i.therapistName, size: 56),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(i.therapistName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                Text('$specialty · اشتراك ${invoiceMonthLabel(i.month)}', style: aSmall),
                const SizedBox(height: 4),
                APill(switch (i.status) {
                  InvoiceStatus.underReview => 'قيد المراجعة',
                  InvoiceStatus.approved => 'تم التأكيد',
                  InvoiceStatus.rejected => 'مرفوض',
                }, tone: switch (i.status) {
                  InvoiceStatus.underReview => ATone.warning,
                  InvoiceStatus.approved => ATone.success,
                  InvoiceStatus.rejected => ATone.error,
                }),
              ]),
            ),
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const ASectionHeader('تفاصيل المبلغ', icon: Icons.attach_money_rounded),
            const SizedBox(height: 4),
            AInfoRow('الدفعات المؤكدة', '${i.paymentsCount} ${i.paymentsCount == 1 ? 'دفعة' : 'دفعة'}'),
            AInfoRow('أرباح الشهر', '\$${i.paymentsTotalUsd.toStringAsFixed(2)}'),
            AInfoRow('نسبة عَبِّر', '${(commission * 100).round()}%'),
            const Divider(color: aBorder),
            AInfoRow('المبلغ المطلوب', '\$${expected.toStringAsFixed(2)}', valueColor: aTealDark),
            AInfoRow(
              'المبلغ في الإيصال',
              '',
              trailing: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Icon(matches ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
                    size: 16, color: matches ? AppColors.successDark : AppColors.error),
                const SizedBox(width: 4),
                Text('\$${i.amountUsd.toStringAsFixed(2)} · ${matches ? 'مطابق' : 'مش مطابق'}',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700, color: matches ? AppColors.successDark : AppColors.error)),
              ]),
            ),
            AInfoRow('طريقة الدفع', i.payMethod.isEmpty ? '—' : i.payMethod),
            AInfoRow('أُرسل', aWhen(i.sentAt)),
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('صورة الإيصال', style: aTitle),
            const SizedBox(height: 12),
            FutureBuilder<Uint8List>(
              future: _receipt,
              builder: (_, snap) => Column(children: [
                Container(
                  height: 220,
                  width: double.infinity,
                  decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(12)),
                  clipBehavior: Clip.antiAlias,
                  child: snap.hasData
                      ? GestureDetector(onTap: () => _openFull(snap.data!), child: Image.memory(snap.data!, fit: BoxFit.contain))
                      : snap.hasError
                          ? const Center(child: Text('ما قدرنا نفتح الإيصال', style: aSmall))
                          : const Center(child: CircularProgressIndicator(color: aTeal)),
                ),
                if (snap.hasData)
                  ARow(
                    leading: const ATile(Icons.image_outlined, tint: AppColors.primaryLight, fg: aTeal, size: 36),
                    title: 'الإيصال',
                    subtitle: '${(snap.data!.length / 1024 / 1024).toStringAsFixed(1)} MB',
                    trailing: TextButton(onPressed: () => _openFull(snap.data!), child: const Text('فتح الإيصال')),
                  ),
              ]),
            ),
          ]),
        ),
        if (i.note.isNotEmpty) ANote('ملاحظة: ${i.note}', tone: ATone.warning),
      ],
      // تأكيد/رفض إيصالات الاشتراك لمدير النظام بس
      bottom: i.status != InvoiceStatus.underReview || !widget.ctx.isOwner
          ? null
          : Column(children: [
              APrimaryButton('تأكيد الاستلام', busy: _busy, onPressed: () => _review(true)),
              const SizedBox(height: 16),
              ADangerText('رفض الإيصال', onPressed: _busy
                  ? null
                  : () async {
                      final note = await aAskNote(context,
                          title: 'سبب رفض الإيصال', hint: 'مثلاً: المبلغ مش مطابق', confirm: 'رفض الإيصال', danger: true);
                      if (note != null) await _review(false, note: note);
                    }),
            ]),
    );
  }
}
