import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/admin_data.dart';
import '../admin_table.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

// ===================================================================
// Admin 06 · طلبات الانضمام (therapist_applications)
// الجدول + الفلاتر + نافذة الطلب (البيانات، الوثائق، وتغيير الحالة)
// ===================================================================

/// الوثائق المطلوبة بطلب الانضمام (الهوية، الشهادة، الرخصة)
const _requiredDocs = 3;

(String, Color, Color) applicationStatusLook(ApplicationStatus s) => switch (s) {
      ApplicationStatus.received => ('بانتظار المراجعة', AdminColors.warningSoft, AdminColors.statusWarning),
      ApplicationStatus.missingDocuments => ('ناقص وثائق', AdminColors.muted, AdminColors.textSecondary),
      ApplicationStatus.documentsReviewed => ('الوثائق سليمة', AdminColors.primarySoft, AdminColors.primaryStrong),
      ApplicationStatus.interview => ('مقابلة', AdminColors.secondarySoft, AdminColors.secondary),
      ApplicationStatus.approved => ('مقبول', AdminColors.successSoft, AdminColors.successStrong),
      ApplicationStatus.rejected => ('مرفوض', AdminColors.errorSoft, AdminColors.error),
    };

class AdminApplicationsScreen extends StatefulWidget {
  const AdminApplicationsScreen({super.key, required this.adminName});
  final String adminName;

  @override
  State<AdminApplicationsScreen> createState() => _AdminApplicationsScreenState();
}

class _AdminApplicationsScreenState extends State<AdminApplicationsScreen> {
  /// null = الكل
  ApplicationStatus? _filter;
  String _search = '';

  static const _columns = <AdminColumn>[
    (title: 'المتقدّم', width: null),
    (title: 'الخبرة', width: 90),
    (title: 'التخصص', width: 180),
    (title: 'الوثائق', width: 120),
    (title: 'تاريخ الطلب', width: 130),
    (title: 'الحالة', width: 120),
    (title: '', width: 40),
  ];

  bool _matches(TherapistApplicationData a) {
    if (_search.isEmpty) return true;
    final q = _search.toLowerCase();
    return a.name.toLowerCase().contains(q) || a.email.toLowerCase().contains(q) || a.title.contains(q);
  }

  void _export(List<TherapistApplicationData> list) => adminExportCsv(
        'طلبات_الانضمام',
        ['الاسم', 'الإيميل', 'الهاتف', 'البلد', 'المدينة', 'التخصص', 'الخبرة', 'الترخيص', 'الوثائق', 'التاريخ', 'الحالة'],
        [
          for (final a in list)
            [
              a.name,
              a.email,
              a.phone,
              a.country,
              a.city,
              a.title,
              a.years,
              a.licenseNo,
              '${a.documents.length}',
              adminDate(a.sentAt),
              applicationStatusLook(a.status).$1,
            ],
        ],
      );

  @override
  Widget build(BuildContext context) => StreamBuilder<List<TherapistApplicationData>>(
        stream: ApplicationsData.watchAll(),
        builder: (context, snap) {
          final all = snap.data ?? const <TherapistApplicationData>[];
          final waiting = all.where((a) => a.status == ApplicationStatus.received).length;
          int count(ApplicationStatus s) => all.where((a) => a.status == s).length;
          final shown = [
            for (final a in all)
              if ((_filter == null || a.status == _filter) && _matches(a)) a,
          ];
          return ListView(
            padding: const EdgeInsets.all(32),
            children: [
              AdminHeader(
                title: 'طلبات الانضمام',
                subtitle: waiting == 0 ? 'ما في طلبات بانتظار المراجعة' : '$waiting طلبات بانتظار المراجعة',
                adminName: widget.adminName,
                onSearch: (v) => setState(() => _search = v.trim()),
              ),
              const SizedBox(height: 24),
              AdminToolbar(
                onExport: shown.isEmpty ? null : () => _export(shown),
                filters: [
                  AdminFilterChip(
                      label: 'الكل', count: all.length, selected: _filter == null, onTap: () => setState(() => _filter = null)),
                  for (final s in const [
                    ApplicationStatus.received,
                    ApplicationStatus.missingDocuments,
                    ApplicationStatus.interview,
                    ApplicationStatus.approved,
                    ApplicationStatus.rejected,
                  ])
                    AdminFilterChip(
                      label: applicationStatusLook(s).$1,
                      count: count(s),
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
                  empty: 'ما في طلبات.',
                  onRowTap: (i) => _open(shown[i]),
                  rows: [
                    for (final a in shown)
                      [
                        AdminPersonCell(name: a.name, sub: a.email),
                        adminCellText(a.years, strong: true),
                        adminCellText(a.title),
                        adminCellText('${a.documents.length} من $_requiredDocs'),
                        adminCellText(adminDate(a.sentAt), color: AdminColors.textSecondary),
                        () {
                          final (t, bg, fg) = applicationStatusLook(a.status);
                          return AdminChip(t, bg: bg, fg: fg);
                        }(),
                        adminMoreButton(() => _open(a)),
                      ],
                  ],
                ),
            ],
          );
        },
      );

  Future<void> _open(TherapistApplicationData a) => showAdminModal<void>(
        context,
        title: a.name,
        subtitle: '${a.title} · ${adminDate(a.sentAt)}',
        body: (ctx) => _ApplicationDetails(a: a),
      );
}

class _ApplicationDetails extends StatefulWidget {
  const _ApplicationDetails({required this.a});
  final TherapistApplicationData a;

  @override
  State<_ApplicationDetails> createState() => _ApplicationDetailsState();
}

class _ApplicationDetailsState extends State<_ApplicationDetails> {
  bool _busy = false;

  Future<void> _set(ApplicationStatus s, {bool needsNote = false, String noteTitle = ''}) async {
    var note = '';
    if (needsNote) {
      final n = await askAdminNote(context, title: noteTitle, hint: 'اكتبي السبب (بيوصل للمتقدّم بالإيميل منك)');
      if (n == null) return;
      note = n;
    }
    setState(() => _busy = true);
    try {
      await ApplicationsData.setStatus(widget.a.uid, s, note: note, adminUid: FirebaseAuth.instance.currentUser!.uid);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذّر الحفظ: $e')));
      }
    }
  }

  Widget _small(String text, VoidCallback onTap) => OutlinedButton(
        onPressed: _busy ? null : onTap,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AdminColors.borderDefault),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AdminRadius.md)),
        ),
        child: Text(text, style: AdminText.label13.copyWith(color: AdminColors.textSecondary)),
      );

  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final (statusText, _, statusColor) = applicationStatusLook(a.status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminDetails([
          ('الحالة', statusText, statusColor),
          ('الإيميل', a.email, null),
          ('الهاتف', a.phone, null),
          ('البلد والمدينة', '${a.country} · ${a.city}', null),
          ('الخبرة', a.years, null),
          ('مجالات التخصص', a.specialties.join('، '), null),
          ('لغة الإشارة', a.signLevel, null),
          ('رقم الترخيص', '${a.licenseNo} · ${a.issuer}', null),
          if (a.note.isNotEmpty) ('ملاحظة سابقة', a.note, null),
        ]),
        const SizedBox(height: 16),
        Text('الوثائق (${a.documents.length} من $_requiredDocs)', style: AdminText.label14),
        const SizedBox(height: 8),
        if (a.documents.isEmpty) Text('ما في وثائق مرفوعة.', style: AdminText.body13),
        for (final d in a.documents) ...[
          AdminFileTile(name: d.label, kind: d.file, path: d.path),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _small('ناقص وثائق', () => _set(ApplicationStatus.missingDocuments, needsNote: true, noteTitle: 'شو الوثائق الناقصة؟')),
            _small('الوثائق سليمة', () => _set(ApplicationStatus.documentsReviewed)),
            _small('تحديد مقابلة', () => _set(ApplicationStatus.interview)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AdminColors.primarySoft, borderRadius: BorderRadius.circular(AdminRadius.md)),
          child: Text(
            'بعد القبول: اعملي حساب الأخصائي من Firebase Console (Authentication) بنفس إيميله، '
            'وملف users/{uid} بـ role: "therapist" و mustChangePassword: true، وابعتيله كلمة سر مؤقتة.',
            style: AdminText.body12.copyWith(color: AdminColors.primaryStrong),
          ),
        ),
        const SizedBox(height: 16),
        AdminModalActions(
          busy: _busy,
          primary: 'قبول الطلب',
          onPrimary: () => _set(ApplicationStatus.approved),
          secondary: 'رفض الطلب',
          onSecondary: () => _set(ApplicationStatus.rejected, needsNote: true, noteTitle: 'سبب الرفض'),
        ),
      ],
    );
  }
}
