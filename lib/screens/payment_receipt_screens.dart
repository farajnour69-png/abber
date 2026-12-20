import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb, Uint8List;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../demo.dart' show demoGuardianName;
import '../models/care_plan_data.dart' show subscriptions;
import '../models/helper_chat.dart' show clockOnly;
import '../services/firestore_sync.dart' show isRemoteReceipt, receiptBytes;
import '../theme/app_colors.dart';
import '../widgets/screen_header.dart';
import 'link_therapist_screens.dart';
import 'therapist/therapist_widgets.dart';
import 'care_plan_screens.dart' show TherapistAvatar;

// ===================================================================
// الدفع المباشر للأخصائي: رفع الإيصال، محادثة الإيصال (21 / 21.1)،
// وتأكيد الاستلام من الأخصائي (Therapist 11.1)
// ===================================================================

/// اختيار صورة الإيصال من المعرض (بالاختبارات: اسم ملف تجريبي)
Future<String?> pickReceiptImage() async {
  // بالاختبارات ما في معرض صور (والقناة ما بترد)
  if (Platform.environment.containsKey('FLUTTER_TEST')) return 'IMG_2041.jpg';
  try {
    // مصغّرة (الإيصال بينحفظ جوّا Firestore على الخطة المجانية، حد المستند 1MB)
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 1000, maxHeight: 1400);
    return x?.path;
  } catch (_) {
    return kDebugMode ? 'IMG_2041.jpg' : null;
  }
}

String _fileName(String path) => path.split(RegExp(r'[\\/]')).last;

/// صورة الإيصال (أو أيقونة واسم الملف إذا مش ملف حقيقي)
class ReceiptImage extends StatelessWidget {
  const ReceiptImage(this.path, {super.key, this.height = 110, this.bg = AppColors.surface});
  final String path;
  final double height;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    // مرفوعة على Firestore (من الجوال التاني)
    if (isRemoteReceipt(path)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: height,
          width: double.infinity,
          color: bg,
          child: FutureBuilder<Uint8List>(
            future: receiptBytes(path),
            builder: (context, s) => s.hasData
                ? Image.memory(s.data!, fit: BoxFit.cover)
                : Center(
                    child: s.hasError
                        ? const Icon(Icons.broken_image_outlined, color: AppColors.neutralDark)
                        : const CircularProgressIndicator(strokeWidth: 2.5),
                  ),
          ),
        ),
      );
    }
    final f = File(path);
    final real = !kIsWeb && path.contains(RegExp(r'[\\/]')) && f.existsSync();
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: height,
        width: double.infinity,
        color: bg,
        child: real
            ? Image.file(f, fit: BoxFit.cover)
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.image_outlined, size: 30, color: AppColors.neutralDark),
                  const SizedBox(height: 8),
                  Text(_fileName(path), style: const TextStyle(fontSize: 12, color: AppColors.neutralDark)),
                ],
              ),
      ),
    );
  }
}

/// «ارفع صورة إيصال التحويل» (إطار متقطع)
class ReceiptUpload extends StatelessWidget {
  const ReceiptUpload({super.key, required this.file, required this.onTap});
  final String? file;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'ارفع صورة إيصال التحويل',
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: const ValueKey('receipt-upload'),
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: CustomPaint(
              painter: _DashedBorder(color: AppColors.primary, radius: 16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                      child: Icon(file == null ? Icons.upload_rounded : Icons.check_rounded,
                          size: 20, color: AppColors.primaryDark),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(file == null ? 'ارفع صورة إيصال التحويل' : 'تم إرفاق الإيصال',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark)),
                          Text(file == null ? 'صورة أو لقطة شاشة · PNG أو JPG' : '${_fileName(file!)} · اضغط للتغيير',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: AppColors.neutralDark)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _DashedBorder extends CustomPainter {
  _DashedBorder({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(0.75));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}

// ===================================================================
// 21 / 21.1 محادثة إيصال الدفع: صور التحويل فقط، بدون كتابة
// ===================================================================

class ReceiptChatScreen extends StatelessWidget {
  const ReceiptChatScreen({super.key, required this.childName, this.therapistSide = false});
  final String childName;

  /// من تطبيق الأخصائي (21.1): رسائله تيل على اليسار
  final bool therapistSide;

  Widget _bubble({required bool mine, required Widget child, required DateTime at}) => Align(
        alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 270),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            decoration: BoxDecoration(
              color: mine ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 2, offset: Offset(0, 1))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle.merge(
                  style: TextStyle(
                      fontSize: 15, height: 1.5, fontWeight: FontWeight.w600, color: mine ? Colors.white : AppColors.textDark),
                  child: child,
                ),
                const SizedBox(height: 4),
                Text(clockOnly(at),
                    style: TextStyle(fontSize: 10, color: mine ? Colors.white70 : AppColors.neutralDark)),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Map<String, LinkRequest>>(
      valueListenable: linkRequests,
      builder: (context, requests, _) {
        final r = requests[childName];
        if (r == null) {
          return const Scaffold(body: Column(children: [ScreenHeader(title: 'إيصال الدفع')]));
        }
        final t = r.therapist;
        final guardian = demoGuardianName;
        final guardianFirst = guardian.split(' ').first;
        final method = payMethodLabel(r.payMethod ?? PayMethod.jawwalPay);
        final now = DateTime.now();
        final mineIsTherapist = therapistSide;
        final linked = r.status == LinkStatus.linked;
        final messages = <Widget>[
          _bubble(
            mine: mineIsTherapist,
            at: r.respondedAt ?? now,
            child: Text('أهلًا $guardianFirst، قبلتُ الحجز. حوّلي المبلغ على $method، ثم أرسلي صورة الإيصال هنا.'),
          ),
          if (r.receipt != null)
            _bubble(
              mine: !mineIsTherapist,
              at: r.paidAt ?? now,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ReceiptImage(r.receipt!, height: 100),
                  const SizedBox(height: 8),
                  Text('صورة إيصال التحويل · \$${r.amountUsd}'),
                ],
              ),
            ),
          if (r.missingAt != null)
            _bubble(
              mine: mineIsTherapist,
              at: r.missingAt!,
              child: const Text('لم يصلني المبلغ بعد. تأكّدي من الرقم والمبلغ، ثم أعيدي إرسال الإيصال.'),
            ),
          if (linked)
            _bubble(
              mine: mineIsTherapist,
              at: now,
              child: const Text('وصلت الدفعة، شكرًا! تم تأكيد الحجز، ونلتقي في أول جلسة.'),
            ),
          if (!linked)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Container(
                width: 240,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.neutralLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.neutralLightActive),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                          therapistSide
                              ? 'تُفتح الرسائل الكاملة مع وليّة الأمر بعد تأكيدك للدفعة.'
                              : 'تُفتح الرسائل الكاملة مع ${t.role} بعد تأكيد الدفعة.',
                          style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.neutralDark)),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.block_rounded, size: 22, color: AppColors.neutralDark),
                  ],
                ),
              ),
            ),
        ];

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              const ScreenHeader(
                title: 'إيصال الدفع',
                titleStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textDark),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  children: [
                    // الطرف التاني
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                      child: Row(
                        children: [
                          therapistSide
                              ? CircleAvatar(
                                  radius: 22,
                                  backgroundColor: AppColors.primaryLight,
                                  child: Text(guardian.characters.first,
                                      style: const TextStyle(fontSize: 18, color: AppColors.primaryDark)))
                              : TherapistAvatar(therapist: t, radius: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(therapistSide ? guardian : t.name,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                                Text(therapistSide ? 'وليّة أمر ${r.child.name}' : t.specialty,
                                    style: const TextStyle(fontSize: 12, color: AppColors.neutralDark)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(12)),
                      child: const Row(
                        children: [
                          Icon(Icons.schedule_rounded, size: 22, color: AppColors.errorDark),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text('لإرسال صورة التحويل فقط · لا يمكن كتابة رسائل',
                                style: TextStyle(fontSize: 12, color: AppColors.errorDark)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(8)),
                        child: const Text('اليوم', style: TextStyle(fontSize: 11, color: AppColors.neutralDark)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...messages,
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.neutralDark),
                        const SizedBox(width: 6),
                        Text(
                            therapistSide
                                ? 'للحفاظ على خصوصية العائلة، يتم التواصل داخل عبّر فقط.'
                                : 'للحفاظ على خصوصيتكم، يتم التواصل داخل عبّر فقط.',
                            style: const TextStyle(fontSize: 11, color: AppColors.neutralDark)),
                      ],
                    ),
                  ],
                ),
              ),
              if (!linked)
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    color: AppColors.surface,
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 44,
                            alignment: AlignmentDirectional.centerStart,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(22)),
                            child: const Text('أرفق صورة إيصال التحويل',
                                style: TextStyle(fontSize: 13, color: AppColors.neutralDark)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Material(
                          color: AppColors.primary,
                          shape: const CircleBorder(),
                          child: IconButton(
                            key: const ValueKey('receipt-attach'),
                            tooltip: 'أرفق صورة',
                            icon: const Icon(Icons.attach_file_rounded, color: Colors.white),
                            onPressed: therapistSide
                                ? null
                                : () async {
                                    final path = await pickReceiptImage();
                                    if (path == null) return;
                                    if (r.status == LinkStatus.accepted) {
                                      payForPlan(r.child, r.payMethod ?? PayMethod.jawwalPay, receipt: path);
                                    } else {
                                      resendReceipt(childName, path);
                                    }
                                  },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ===================================================================
// Therapist 11.1 تأكيد الدفعة
// ===================================================================

class TherapistConfirmPaymentScreen extends StatelessWidget {
  const TherapistConfirmPaymentScreen({super.key, required this.childName, this.renewal = false});
  final String childName;

  /// دفعة تجديد الخطة الشهرية (مش أول دفعة)
  final bool renewal;

  @override
  Widget build(BuildContext context) {
    final r = linkRequests.value[childName];
    final rp = renewal ? renewalPayments.value[childName] : null;
    final t = r?.therapist ?? subscriptions.value[childName]?.therapist;
    if (t == null || (renewal ? rp == null : r == null)) {
      return const TPage(title: 'تأكيد الدفعة', body: SizedBox.shrink());
    }
    final firstName = childName.split(' ').first;
    final method = rp?.method ?? r?.payMethod ?? PayMethod.jawwalPay;
    final acc = payoutAccountFor(t, method);
    final paid = rp?.at ?? r?.paidAt ?? DateTime.now();
    final amount = rp != null ? t.carePlan.priceUsd : r!.amountUsd;
    final item = rp != null ? 'تجديد الخطة الشهرية · $firstName' : r!.invoiceItem;
    final receipt = rp != null ? rp.receipt : r!.receipt;
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Text(k, style: const TextStyle(fontSize: 13, color: tMuted)),
              const Spacer(),
              Text(v, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tInk)),
            ],
          ),
        );
    return TPage(
      title: 'تأكيد الدفعة',
      bottom: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              tButton('تأكيد استلام الدفعة', () {
                confirmPaymentReceived(childName);
                Navigator.pop(context);
                tSnack(
                    context,
                    renewal
                        ? 'تم تأكيد الاستلام، وتجدّدت خطة $firstName لشهر جديد.'
                        : 'تم تأكيد استلام الدفعة، وأصبح $firstName من أطفالك.');
              }),
              const SizedBox(height: 12),
              // Figma Therapist 11.1: Secondary Large 56
              AbberButton.secondary('لم تصلني الدفعة', onTap: () {
                renewal ? reportRenewalMissing(childName) : reportPaymentMissing(childName);
                Navigator.pop(context);
                tSnack(context, 'أبلغنا وليّ الأمر بأن الدفعة لم تصل.');
              }),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          TCard(
            child: Column(
              children: [
                Text('$demoGuardianName أرسلت دفعة', style: const TextStyle(fontSize: 13, color: tMuted)),
                const SizedBox(height: 6),
                Text('\$$amount', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w600, color: tInk)),
                Text(item, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tTeal)),
                const Divider(height: 24, color: AppColors.neutralLight),
                row('طريقة الدفع', payMethodLabel(method)),
                row('أرسلت', 'اليوم · ${clockOnly(paid)}'),
                row('إلى', acc.holder),
                if (acc.number.isNotEmpty)
                  row(method == PayMethod.bankOfPalestine ? 'رقم الحساب' : 'رقم المحفظة', acc.number),
              ],
            ),
          ),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('إيصال التحويل',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                    ),
                    if (receipt != null)
                      TextButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => Dialog(
                            insetPadding: const EdgeInsets.all(16),
                            child: ReceiptImage(receipt, height: 480),
                          ),
                        ),
                        child: const Text('عرض كامل', style: TextStyle(fontSize: 12, color: tTeal)),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                receipt == null
                    ? const Text('لم يُرفق إيصال بعد.', style: TextStyle(fontSize: 13, color: tMuted))
                    : ReceiptImage(receipt, height: 120, bg: AppColors.primaryLight),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, size: 16, color: tInk),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${t.g('تأكّد', 'تأكّدي')} من وصول المبلغ إلى حسابك قبل التأكيد. بعد التأكيد يُفتح التواصل مع وليّة الأمر ويتأكّد الحجز.',
                    style: const TextStyle(fontSize: 12, height: 1.5, color: tInk),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
