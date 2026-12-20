import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/admin_data.dart';
import '../admin_table.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

// ===================================================================
// Admin 07 · طلبات حماية الطفل (protection_requests)
// حسّاسة: ولي الأمر ما بيوصله إشي. الأدمن بيقرر (موافقة / رفض / إغلاق).
// ===================================================================

/// اللي بيطلبه الأخصائي (نفس الترتيب بالتطبيق)
const _asks = ['جلسة فيديو خاصة دون حضور ولي الأمر', 'الاطلاع على سجل مشاعر الطفل', 'مراسلة الطفل مباشرة'];

(String, Color, Color) protectionStatusLook(ProtectionRequestData r) => switch (r.status) {
      ProtectionState.review when r.urgent => ('عاجل', AdminColors.errorSoft, AdminColors.error),
      ProtectionState.review => ('قيد المراجعة', AdminColors.warningSoft, AdminColors.statusWarning),
      ProtectionState.approved => ('موافق عليه', AdminColors.successSoft, AdminColors.successStrong),
      ProtectionState.rejected => ('مرفوض', AdminColors.muted, AdminColors.textSecondary),
      ProtectionState.cancelled => ('ألغاه الأخصائي', AdminColors.muted, AdminColors.textSecondary),
      ProtectionState.closed => ('مغلق', AdminColors.muted, AdminColors.textSecondary),
    };

/// الطفل وولي الأمر من الحجز (مش من الطلب: الأخصائي ما بيكتبهم)
typedef _BookingInfo = ({int? age, String guardian});

final _bookingInfo = <String, Future<_BookingInfo>>{};

Future<_BookingInfo> _infoOf(String bookingId) => _bookingInfo.putIfAbsent(bookingId, () async {
      if (bookingId.isEmpty) return (age: null, guardian: '');
      final d = (await FirebaseFirestore.instance.collection('bookings').doc(bookingId).get()).data();
      final child = (d?['child'] as Map?)?.cast<String, dynamic>();
      return (age: (child?['age'] as num?)?.toInt(), guardian: d?['guardianName'] as String? ?? '');
    });

enum _Filter { all, urgent, review, closed }

class AdminProtectionScreen extends StatefulWidget {
  const AdminProtectionScreen({super.key, required this.adminName});
  final String adminName;

  @override
  State<AdminProtectionScreen> createState() => _AdminProtectionScreenState();
}

class _AdminProtectionScreenState extends State<AdminProtectionScreen> {
  _Filter _filter = _Filter.all;
  String _search = '';

  static const _columns = <AdminColumn>[
    (title: 'الطفل', width: null),
    (title: 'العمر', width: 90),
    (title: 'مقدّم الطلب', width: 180),
    (title: 'النوع', width: 120),
    (title: 'تاريخ الطلب', width: 130),
    (title: 'الحالة', width: 120),
    (title: '', width: 40),
  ];

  bool _inFilter(ProtectionRequestData r, _Filter f) => switch (f) {
        _Filter.all => true,
        _Filter.urgent => r.urgent && r.status == ProtectionState.review,
        _Filter.review => r.status == ProtectionState.review,
        _Filter.closed => r.status != ProtectionState.review,
      };

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ProtectionRequestData>>(
        stream: ProtectionData.watchAll(),
        builder: (context, snap) {
          final all = snap.data ?? const <ProtectionRequestData>[];
          final urgent = all.where((r) => _inFilter(r, _Filter.urgent)).length;
          final shown = [
            for (final r in all)
              if (_inFilter(r, _filter) &&
                  (_search.isEmpty || r.childName.contains(_search) || r.therapistName.contains(_search)))
                r,
          ];
          return ListView(
            padding: const EdgeInsets.all(32),
            children: [
              AdminHeader(
                title: 'طلبات حماية الطفل',
                subtitle: urgent == 0
                    ? 'ما في طلبات عاجلة'
                    : urgent == 1
                        ? 'طلب واحد عاجل بحاجة لمراجعة'
                        : '$urgent طلبات عاجلة بحاجة لمراجعة',
                adminName: widget.adminName,
                onSearch: (v) => setState(() => _search = v.trim()),
              ),
              const SizedBox(height: 24),
              AdminToolbar(
                onExport: shown.isEmpty
                    ? null
                    : () => adminExportCsv(
                          'طلبات_حماية_الطفل',
                          ['الطفل', 'مقدّم الطلب', 'الأسباب', 'عاجل', 'التاريخ', 'الحالة'],
                          [
                            for (final r in shown)
                              [
                                r.childName,
                                r.therapistName,
                                r.reasons.join('، '),
                                r.urgent ? 'نعم' : 'لا',
                                adminDate(r.sentAt),
                                protectionStatusLook(r).$1,
                              ],
                          ],
                        ),
                filters: [
                  for (final (f, label) in const [
                    (_Filter.all, 'الكل'),
                    (_Filter.urgent, 'عاجل'),
                    (_Filter.review, 'قيد المراجعة'),
                    (_Filter.closed, 'مغلق'),
                  ])
                    AdminFilterChip(
                      label: label,
                      count: all.where((r) => _inFilter(r, f)).length,
                      selected: _filter == f,
                      onTap: () => setState(() => _filter = f),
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
                  empty: 'ما في طلبات حماية.',
                  onRowTap: (i) => _open(shown[i]),
                  rows: [
                    for (final r in shown)
                      [
                        FutureBuilder<_BookingInfo>(
                          future: _infoOf(r.bookingId),
                          builder: (_, s) => AdminPersonCell(
                            name: r.childName,
                            sub: s.data?.guardian.isNotEmpty == true ? 'ولي الأمر: ${s.data!.guardian}' : '',
                          ),
                        ),
                        FutureBuilder<_BookingInfo>(
                          future: _infoOf(r.bookingId),
                          builder: (_, s) => adminCellText(s.data?.age == null ? '—' : '${s.data!.age}', strong: true),
                        ),
                        adminCellText(r.therapistName),
                        adminCellText(r.reasons.isEmpty ? '—' : r.reasons.first),
                        adminCellText(adminDate(r.sentAt), color: AdminColors.textSecondary),
                        () {
                          final (t, bg, fg) = protectionStatusLook(r);
                          return AdminChip(t, bg: bg, fg: fg);
                        }(),
                        adminMoreButton(() => _open(r)),
                      ],
                  ],
                ),
            ],
          );
        },
      );

  Future<void> _open(ProtectionRequestData r) => showAdminModal<void>(
        context,
        title: 'طلب حماية · ${r.childName}',
        subtitle: 'من ${r.therapistName} · ${adminDate(r.sentAt)}',
        body: (ctx) => _ProtectionDetails(r: r),
      );
}

class _ProtectionDetails extends StatefulWidget {
  const _ProtectionDetails({required this.r});
  final ProtectionRequestData r;

  @override
  State<_ProtectionDetails> createState() => _ProtectionDetailsState();
}

class _ProtectionDetailsState extends State<_ProtectionDetails> {
  bool _busy = false;

  Future<void> _set(ProtectionState s, {String? noteTitle}) async {
    var note = '';
    if (noteTitle != null) {
      final n = await askAdminNote(context, title: noteTitle, hint: 'ملاحظة داخلية للإدارة', required: false);
      if (n == null) return;
      note = n;
    }
    setState(() => _busy = true);
    try {
      await ProtectionData.setStatus(widget.r.id, s, note: note, adminUid: FirebaseAuth.instance.currentUser!.uid);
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
    final r = widget.r;
    final (statusText, _, statusColor) = protectionStatusLook(r);
    final s = r.slot;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminDetails([
          ('الحالة', statusText, statusColor),
          ('الأولوية', r.urgent ? 'عاجل (خلال ساعتين)' : 'عادي (خلال 24 ساعة)', r.urgent ? AdminColors.error : null),
          ('الأسباب', r.reasons.join('، '), null),
          ('المطلوب', [for (final i in r.asks) if (i >= 0 && i < _asks.length) _asks[i]].join('، '), null),
          if (s != null)
            ('الموعد المقترح', '${adminDate(s)} · ${s.hour.toString().padLeft(2, '0')}:${s.minute.toString().padLeft(2, '0')}', null),
          if (r.note.isNotEmpty) ('ملاحظة الإدارة', r.note, null),
        ]),
        if (r.details.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('تفاصيل من الأخصائي', style: AdminText.label14),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: AdminColors.borderDefault),
              borderRadius: BorderRadius.circular(AdminRadius.lg),
            ),
            child: Text(r.details, style: AdminText.body14.copyWith(color: AdminColors.text)),
          ),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AdminColors.errorSoft, borderRadius: BorderRadius.circular(AdminRadius.md)),
          child: Text('طلب حسّاس: ولي الأمر ما بيوصله أي إشعار. الموافقة بتوصل للأخصائي بالتطبيق.',
              style: AdminText.body12.copyWith(color: AdminColors.errorStrong)),
        ),
        const SizedBox(height: 16),
        if (r.status == ProtectionState.review)
          AdminModalActions(
            busy: _busy,
            primary: 'الموافقة على الطلب',
            onPrimary: () => _set(ProtectionState.approved),
            secondary: 'رفض الطلب',
            onSecondary: () => _set(ProtectionState.rejected, noteTitle: 'سبب الرفض'),
          )
        else if (r.status == ProtectionState.approved)
          AdminModalActions(
            busy: _busy,
            primary: 'إغلاق الطلب (خلصت المتابعة)',
            onPrimary: () => _set(ProtectionState.closed, noteTitle: 'ملاحظة الإغلاق'),
          ),
      ],
    );
  }
}
