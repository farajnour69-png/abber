import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/admin_data.dart';
import '../admin_table.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

// ===================================================================
// فواتير اشتراك الأخصائيين (therapist_invoices) + Admin 08.1 مراجعة الإيصال
// (جزء من Admin 08 الاشتراكات؛ باقي الشاشة بالمرحلة الجاية)
// ===================================================================

/// "2027-06" ← "حزيران 2027" (نفس أسماء الشهور بتطبيق الأخصائي)
const _levantMonths = [
  'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
  'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول',
];

String invoiceMonthLabel(String key) {
  final p = key.split('-');
  if (p.length != 2) return key;
  final m = int.tryParse(p[1]) ?? 1;
  return '${_levantMonths[(m - 1).clamp(0, 11)]} ${p[0]}';
}

/// موعد الفاتورة الجاية بعد قبول فاتورة الشهر [key]: يوم 7 من الشهر اللي بعد موعدها
DateTime nextDueAfter(String key) {
  final p = key.split('-');
  final y = int.parse(p[0]), m = int.parse(p[1]);
  return DateTime(y, m + 2, 7);
}

String _money(double v) => '\$${v.toStringAsFixed(2)}';

String _payMethod(String m) => switch (m) {
      'jawwalPay' => 'جوال باي',
      'bankOfPalestine' => 'بنك فلسطين',
      'eWallet' => 'محفظة إلكترونية',
      _ => m,
    };

(String, Color, Color) invoiceStatusLook(InvoiceStatus s) => switch (s) {
      InvoiceStatus.underReview => ('قيد المراجعة', AdminColors.warningSoft, AdminColors.statusWarning),
      InvoiceStatus.approved => ('مدفوع', AdminColors.successSoft, AdminColors.successStrong),
      InvoiceStatus.rejected => ('مرفوض', AdminColors.errorSoft, AdminColors.error),
    };

class AdminInvoicesScreen extends StatefulWidget {
  const AdminInvoicesScreen({super.key, required this.adminName});
  final String adminName;

  @override
  State<AdminInvoicesScreen> createState() => _AdminInvoicesScreenState();
}

class _AdminInvoicesScreenState extends State<AdminInvoicesScreen> {
  InvoiceStatus? _filter = InvoiceStatus.underReview;
  String _search = '';

  static const _columns = <AdminColumn>[
    (title: 'المشترك', width: null),
    (title: 'الشهر', width: 150),
    (title: 'الدفعات', width: 100),
    (title: 'المبلغ', width: 120),
    (title: 'التاريخ', width: 130),
    (title: 'الحالة', width: 120),
    (title: '', width: 40),
  ];

  @override
  Widget build(BuildContext context) => StreamBuilder<List<TherapistInvoice>>(
        stream: BillingData.watchAllInvoices(),
        builder: (context, snap) {
          final all = snap.data ?? const <TherapistInvoice>[];
          final waiting = all.where((i) => i.status == InvoiceStatus.underReview).length;
          final shown = [
            for (final i in all)
              if ((_filter == null || i.status == _filter) && (_search.isEmpty || i.therapistName.contains(_search))) i,
          ];
          return ListView(
            padding: const EdgeInsets.all(32),
            children: [
              AdminHeader(
                title: 'الاشتراكات',
                subtitle: waiting == 0 ? 'ما في إيصالات بانتظار المراجعة' : '$waiting إيصالات اشتراك بانتظار المراجعة',
                adminName: widget.adminName,
                onSearch: (v) => setState(() => _search = v.trim()),
              ),
              const SizedBox(height: 24),
              AdminToolbar(
                onExport: shown.isEmpty
                    ? null
                    : () => adminExportCsv(
                          'فواتير_الاشتراك',
                          ['الأخصائي', 'الشهر', 'الدفعات', 'أرباح الشهر', 'المبلغ المطلوب', 'طريقة الدفع', 'التاريخ', 'الحالة'],
                          [
                            for (final i in shown)
                              [
                                i.therapistName,
                                invoiceMonthLabel(i.month),
                                '${i.paymentsCount}',
                                _money(i.paymentsTotalUsd),
                                _money(i.amountUsd),
                                _payMethod(i.payMethod),
                                adminDate(i.sentAt),
                                invoiceStatusLook(i.status).$1,
                              ],
                          ],
                        ),
                filters: [
                  AdminFilterChip(
                      label: 'الكل', count: all.length, selected: _filter == null, onTap: () => setState(() => _filter = null)),
                  for (final s in InvoiceStatus.values)
                    AdminFilterChip(
                      label: invoiceStatusLook(s).$1,
                      count: all.where((i) => i.status == s).length,
                      selected: _filter == s,
                      onTap: () => setState(() => _filter = s),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              if (snap.hasError)
                AdminPanel(child: Text('تعذّر التحميل: ${snap.error}', style: AdminText.body14))
              else if (!snap.hasData)
                const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()))
              else
                AdminTable(
                  columns: _columns,
                  total: all.length,
                  empty: 'ما في فواتير هون.',
                  onRowTap: (i) => _open(shown[i]),
                  rows: [
                    for (final i in shown)
                      [
                        AdminPersonCell(name: i.therapistName, sub: 'اشتراك الأخصائي'),
                        adminCellText(invoiceMonthLabel(i.month)),
                        adminCellText('${i.paymentsCount} دفعة'),
                        adminCellText(_money(i.amountUsd), strong: true),
                        adminCellText(adminDate(i.sentAt), color: AdminColors.textSecondary),
                        () {
                          final (t, bg, fg) = invoiceStatusLook(i.status);
                          return AdminChip(t, bg: bg, fg: fg);
                        }(),
                        adminMoreButton(() => _open(i)),
                      ],
                  ],
                ),
            ],
          );
        },
      );

  Future<void> _open(TherapistInvoice i) => showAdminModal<void>(
        context,
        title: 'مراجعة إيصال اشتراك',
        subtitle: '${i.therapistName} · اشتراك ${invoiceMonthLabel(i.month)}',
        body: (ctx) => _InvoiceReview(invoice: i),
      );
}

/// Admin 08.1: تفاصيل الفاتورة، الإيصال، وتأكيد الاستلام / رفض الإيصال
class _InvoiceReview extends StatefulWidget {
  const _InvoiceReview({required this.invoice});
  final TherapistInvoice invoice;

  @override
  State<_InvoiceReview> createState() => _InvoiceReviewState();
}

class _InvoiceReviewState extends State<_InvoiceReview> {
  bool _busy = false;

  Future<void> _review(bool approve) async {
    final i = widget.invoice;
    var note = '';
    if (!approve) {
      final n = await askAdminNote(context,
          title: 'سبب رفض الإيصال', hint: 'مثلاً: المبلغ بالإيصال أقل من المطلوب (بيوصل للأخصائي)');
      if (n == null) return;
      note = n;
    }
    setState(() => _busy = true);
    try {
      await BillingData.reviewInvoice(
        i,
        approve: approve,
        note: note,
        adminUid: FirebaseAuth.instance.currentUser!.uid,
        nextDueAt: approve ? nextDueAfter(i.month) : null,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذّر الحفظ: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.invoice;
    final pct = i.paymentsTotalUsd <= 0 ? 0 : (i.amountUsd / i.paymentsTotalUsd * 100).round();
    final sent = i.sentAt;
    final today = DateTime.now();
    final sentLabel = sent == null
        ? '—'
        : '${sent.year == today.year && sent.month == today.month && sent.day == today.day ? 'اليوم' : adminDate(sent)}'
            ' · ${sent.hour > 12 ? sent.hour - 12 : (sent.hour == 0 ? 12 : sent.hour)}:'
            '${sent.minute.toString().padLeft(2, '0')} ${sent.hour < 12 ? 'ص' : 'م'}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminDetails([
          ('الدفعات المؤكدة', '${i.paymentsCount} دفعة', null),
          ('أرباح الشهر', _money(i.paymentsTotalUsd), null),
          ('النسبة', '$pct%', null),
          ('المبلغ المطلوب', _money(i.amountUsd), AdminColors.primary),
          ('طريقة الدفع', _payMethod(i.payMethod), null),
          ('أُرسل', sentLabel, null),
          if (i.status != InvoiceStatus.underReview)
            ('الحالة', invoiceStatusLook(i.status).$1, invoiceStatusLook(i.status).$3),
          if (i.note.isNotEmpty) ('ملاحظة', i.note, null),
        ]),
        const SizedBox(height: 16),
        AdminFileTile(name: 'إيصال الدفع', kind: 'صورة إيصال · قارني المبلغ بالمطلوب', path: i.receiptPath),
        const SizedBox(height: 16),
        if (i.status == InvoiceStatus.underReview)
          AdminModalActions(
            busy: _busy,
            primary: 'تأكيد الاستلام',
            onPrimary: () => _review(true),
            secondary: 'رفض الإيصال',
            onSecondary: () => _review(false),
          ),
      ],
    );
  }
}
