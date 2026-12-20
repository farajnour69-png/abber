import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/admin_data.dart' show imageBytes;
import 'admin_export.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';

// ===================================================================
// الجداول والفلاتر والنوافذ بلوحة الإدارة (Admin 02–09):
// Toolbar (تصدير Excel + فلاتر بعدّاد)، Table (رأس + سطور + عدد)، Modal
// ===================================================================

/// فلتر بعدّاد ("الكل 5"، "بانتظار المراجعة 3")
class AdminFilterChip extends StatelessWidget {
  const AdminFilterChip({super.key, required this.label, required this.count, required this.selected, required this.onTap});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AdminColors.primary : AdminColors.surface,
        shape: StadiumBorder(side: BorderSide(color: selected ? AdminColors.primary : AdminColors.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: AdminText.label13.copyWith(color: selected ? AdminColors.onBrand : AdminColors.textSecondary)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: selected ? AdminColors.onBrand : AdminColors.muted,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('$count',
                      style: AdminText.caption11Bold
                          .copyWith(color: selected ? AdminColors.primary : AdminColors.textSecondary)),
                ),
              ],
            ),
          ),
        ),
      );
}

/// شريط الفلاتر و«تصدير Excel»
class AdminToolbar extends StatelessWidget {
  const AdminToolbar({super.key, required this.filters, this.onExport});
  final List<Widget> filters;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Wrap(spacing: 8, runSpacing: 8, children: filters)),
          if (onExport != null)
            Material(
              color: Colors.transparent,
              shape: const StadiumBorder(side: BorderSide(color: AdminColors.borderDefault)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onExport,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AdminIcon('download', size: 16),
                      const SizedBox(width: 8),
                      Text('تصدير Excel', style: AdminText.label13.copyWith(color: AdminColors.textSecondary)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
}

/// عمود بالجدول: العنوان والعرض (null = بياخد الباقي)
typedef AdminColumn = ({String title, double? width});

/// الجدول: رأس، سطور (كل سطر قائمة خلايا بنفس ترتيب الأعمدة)، وعدد بالآخر
class AdminTable extends StatelessWidget {
  const AdminTable({
    super.key,
    required this.columns,
    required this.rows,
    this.onRowTap,
    this.empty = 'ما في بيانات.',
    this.total,
  });

  final List<AdminColumn> columns;
  final List<List<Widget>> rows;
  final ValueChanged<int>? onRowTap;
  final String empty;

  /// إجمالي قبل الفلترة (للنص "عرض 1–5 من 5")
  final int? total;

  Widget _cell(AdminColumn c, Widget child) => c.width == null
      ? Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: child))
      : SizedBox(width: c.width, child: Align(alignment: AlignmentDirectional.centerStart, child: child));

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: AdminColors.surface,
          borderRadius: BorderRadius.circular(AdminRadius.xl),
          boxShadow: adminShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AdminColors.border))),
              child: Row(
                children: [
                  for (final c in columns) _cell(c, Text(c.title, style: AdminText.label12.copyWith(color: AdminColors.textMuted))),
                ],
              ),
            ),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(child: Text(empty, style: AdminText.body14)),
              ),
            for (var i = 0; i < rows.length; i++)
              InkWell(
                onTap: onRowTap == null ? null : () => onRowTap!(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AdminColors.border))),
                  child: Row(
                    children: [
                      for (var j = 0; j < columns.length; j++) _cell(columns[j], rows[i][j]),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(
                rows.isEmpty ? 'عرض 0 من ${total ?? 0}' : 'عرض 1–${rows.length} من ${total ?? rows.length}',
                style: AdminText.body13.copyWith(color: AdminColors.textMuted),
              ),
            ),
          ],
        ),
      );
}

/// خلية الشخص: الحرف الأول، الاسم، وسطر تحته (إيميل / ولي الأمر)
class AdminPersonCell extends StatelessWidget {
  const AdminPersonCell({super.key, required this.name, required this.sub});
  final String name, sub;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AdminColors.primarySoft,
            child: Text(name.trim().isEmpty ? '؟' : name.replaceAll(RegExp(r'^(د\.|أ\.)\s*'), '').characters.first,
                style: AdminText.label14.copyWith(color: AdminColors.primaryStrong)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AdminText.label14, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(sub,
                    style: AdminText.body12.copyWith(color: AdminColors.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      );
}

/// نص عادي بخلية الجدول
Widget adminCellText(String text, {bool strong = false, Color? color}) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: strong
          ? AdminText.label14
          : AdminText.body13.copyWith(color: color ?? AdminColors.text),
    );

/// زر "..." بآخر السطر
Widget adminMoreButton(VoidCallback onTap) => IconButton(
      onPressed: onTap,
      tooltip: 'التفاصيل',
      icon: const AdminIcon('more'),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
    );

// ===== النوافذ =====

/// نافذة (Modal): العنوان والوصف وزر الإغلاق، والمحتوى، والأزرار
Future<T?> showAdminModal<T>(
  BuildContext context, {
  required String title,
  required String subtitle,
  required Widget Function(BuildContext) body,
  double width = 560,
}) =>
    showDialog<T>(
      context: context,
      barrierColor: const Color(0x99000000),
      builder: (ctx) => Dialog(
        backgroundColor: AdminColors.surface,
        insetPadding: const EdgeInsets.all(32),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AdminRadius.xxxl)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, maxHeight: MediaQuery.sizeOf(ctx).height - 64),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: AdminText.title20),
                          const SizedBox(height: 2),
                          Text(subtitle, style: AdminText.body14.copyWith(color: AdminColors.textMuted)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      tooltip: 'إغلاق',
                      icon: const AdminIcon('x'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                body(ctx),
              ],
            ),
          ),
        ),
      ),
    );

/// صندوق التفاصيل (سطور: العنوان ← القيمة)
class AdminDetails extends StatelessWidget {
  const AdminDetails(this.rows, {super.key});

  /// (العنوان، القيمة، لون القيمة)
  final List<(String, String, Color?)> rows;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AdminColors.subtle, borderRadius: BorderRadius.circular(AdminRadius.lg)),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rows[i].$1, style: AdminText.body14.copyWith(color: AdminColors.textMuted)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(rows[i].$2,
                        textAlign: TextAlign.end,
                        style: AdminText.label14.copyWith(color: rows[i].$3 ?? AdminColors.text)),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
}

/// زرّين بآخر النافذة (رئيسي + ثانوي)
class AdminModalActions extends StatelessWidget {
  const AdminModalActions({
    super.key,
    required this.primary,
    required this.onPrimary,
    this.secondary,
    this.onSecondary,
    this.busy = false,
  });
  final String primary;
  final VoidCallback? onPrimary;
  final String? secondary;
  final VoidCallback? onSecondary;
  final bool busy;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: busy ? null : onPrimary,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  disabledBackgroundColor: AdminColors.primary.withValues(alpha: 0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AdminRadius.lg)),
                ),
                child: Text(primary, style: AdminText.label16.copyWith(color: AdminColors.primaryDarker)),
              ),
            ),
          ),
          if (secondary != null) ...[
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: busy ? null : onSecondary,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AdminColors.surface,
                    side: const BorderSide(color: AdminColors.primaryDark),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AdminRadius.lg)),
                  ),
                  child: Text(secondary!, style: AdminText.label16.copyWith(color: AdminColors.primaryDark)),
                ),
              ),
            ),
          ],
        ],
      );
}

/// ملف صورة (إيصال / وثيقة محفوظة "fs:" بـ Firestore): الاسم و«فتح»
class AdminFileTile extends StatelessWidget {
  const AdminFileTile({super.key, required this.name, required this.kind, required this.path});
  final String name, kind;

  /// مرجع الصورة "fs:..." بـ Firestore
  final String path;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AdminColors.borderDefault),
          borderRadius: BorderRadius.circular(AdminRadius.lg),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AdminColors.subtle, borderRadius: BorderRadius.circular(AdminRadius.md)),
              child: const AdminIcon('image'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AdminText.label14, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(kind, style: AdminText.body12.copyWith(color: AdminColors.textMuted)),
                ],
              ),
            ),
            TextButton(
              onPressed: path.isEmpty ? null : () => showAdminImage(context, title: name, path: path),
              child: Text('فتح', style: AdminText.label13.copyWith(color: AdminColors.primary)),
            ),
          ],
        ),
      );
}

/// عرض صورة محفوظة بـ Firestore ("fs:...") بنافذة
Future<void> showAdminImage(BuildContext context, {required String title, required String path}) => showDialog<void>(
      context: context,
      barrierColor: const Color(0xCC000000),
      builder: (ctx) => Dialog(
        backgroundColor: AdminColors.surface,
        insetPadding: const EdgeInsets.all(32),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: AdminText.label14)),
                  IconButton(onPressed: () => Navigator.pop(ctx), icon: const AdminIcon('x')),
                ],
              ),
              Flexible(
                child: FutureBuilder<Uint8List>(
                  future: imageBytes(path),
                  builder: (_, s) => s.hasData
                      ? InteractiveViewer(child: Image.memory(s.data!, fit: BoxFit.contain))
                      : s.hasError
                          ? Padding(
                              padding: const EdgeInsets.all(32),
                              child: Text('تعذّر تحميل الصورة.', style: AdminText.body14),
                            )
                          : const Padding(
                              padding: EdgeInsets.all(48),
                              child: CircularProgressIndicator(color: AdminColors.primary),
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

/// ملاحظة (سبب الرفض…) قبل تنفيذ الإجراء. null = ألغى
Future<String?> askAdminNote(BuildContext context, {required String title, required String hint, bool required = true}) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AdminColors.surface,
      title: Text(title, style: AdminText.title18),
      content: SizedBox(
        width: 420,
        child: TextField(
          controller: c,
          maxLines: 3,
          maxLength: 300,
          autofocus: true,
          style: AdminText.body14.copyWith(color: AdminColors.text),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AdminText.body14.copyWith(color: AdminColors.textMuted),
            filled: true,
            fillColor: AdminColors.subtle,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(AdminRadius.md), borderSide: BorderSide.none),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () {
            final t = c.text.trim();
            if (required && t.isEmpty) return;
            Navigator.pop(ctx, t);
          },
          style: FilledButton.styleFrom(backgroundColor: AdminColors.primary),
          child: const Text('تأكيد'),
        ),
      ],
    ),
  );
}

/// "15 نوفمبر 2026"
String adminDate(DateTime? d) => d == null ? '—' : '${d.day} ${adminMonths[d.month - 1]} ${d.year}';

/// تصدير الجدول لملف CSV بيفتحه Excel (UTF-8 مع BOM عشان العربي)
void adminExportCsv(String fileName, List<String> header, List<List<String>> rows) {
  String esc(String v) => '"${v.replaceAll('"', '""')}"';
  final csv = [
    header.map(esc).join(','),
    for (final r in rows) r.map(esc).join(','),
  ].join('\r\n');
  downloadTextFile('$fileName.csv', '﻿$csv', mime: 'text/csv;charset=utf-8');
}
