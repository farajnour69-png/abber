import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../demo.dart' show demoMode;
import '../models/care_plan_data.dart';
import '../models/payout_methods.dart';
import 'payment_receipt_screens.dart';
import 'settings_screens.dart' show ContactSupportScreen;
import '../models/child_progress.dart' show childModeClock;
import '../models/helper_chat.dart' show clockOnly;
import '../models/notifications.dart';
import '../widgets/child_avatar.dart';
import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../theme/app_colors.dart';
import '../models/therapist_workspace.dart' show onPaymentWebhook;
import '../widgets/screen_header.dart';
import '../models/therapist.dart';
import 'care_plan_screens.dart';
import 'browse_therapists_screen.dart';
import 'child_switcher_sheet.dart';

// ===================================================================
// حجز أول جلسة مع أخصائي: الزر + شاشة حالة الطلب (موافقة ← دفع ← تأكيد)
// البيانات هلق تجريبية (منربطها بـ Firebase لاحقاً)
// ===================================================================

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDarkHover;
const _purple = AppColors.secondaryDark;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _body = AppColors.neutralDarkHover;
const _bg = AppColors.background;
const _red = AppColors.errorDark;

// ===== الحالة المشتركة =====

/// مسار طلب الحجز (حالات جدول الحجوزات بالداتا بيز بين قوسين):
/// pending (PENDING) ← accepted (APPROVED، وبتطلع الفاتورة فورًا = WAITING_PAYMENT)
/// ← paymentReview (دفع بتطبيق المحفظة/البنك وبنستنى الـ Webhook)
/// ← linked (PAID: الربط دائم). بعد كل جلسة: "تمت الجلسة" = COMPLETED.
/// إذا ما دفع خلال [paymentWindow] الحجز بينلغى لحاله والموعد بيرجع متاح.
enum LinkStatus { none, pending, declined, accepted, paymentReview, linked }

/// اسم الحالة بجدول الحجوزات (للـ Firestore)
String bookingDbStatus(LinkStatus s) => switch (s) {
      LinkStatus.none => 'CANCELLED',
      LinkStatus.pending => 'PENDING',
      LinkStatus.declined => 'DECLINED',
      LinkStatus.accepted || LinkStatus.paymentReview => 'WAITING_PAYMENT',
      LinkStatus.linked => 'PAID',
    };

/// طرق الدفع (كلها بتطبيقها الخاص، خارج عبّر)
enum PayMethod { jawwalPay, bankOfPalestine, eWallet }

String payMethodLabel(PayMethod m) => switch (m) {
      PayMethod.jawwalPay => 'جوال باي',
      PayMethod.bankOfPalestine => 'بنك فلسطين',
      PayMethod.eWallet => 'محفظة إلكترونية',
    };

/// حساب الأخصائي لطريقة الدفع اللي اختارها ولي الأمر
PayoutAccount payoutAccountFor(Therapist t, PayMethod m) {
  final p = payoutsOf(t);
  return switch (m) {
    PayMethod.jawwalPay => p.jawwal,
    PayMethod.bankOfPalestine => p.bank,
    PayMethod.eWallet => p.wallet,
  };
}

/// مهلة الدفع بعد موافقة الأخصائي (بعدها الحجز بينلغى لحاله)
const paymentWindow = Duration(hours: 24);

/// "متبقٍ 23 ساعة و58 دقيقة"
String timeLeftLabel(Duration left) {
  if (left.isNegative) return 'انتهت المهلة';
  final h = left.inHours, m = left.inMinutes % 60;
  if (h == 0) return 'متبقٍ $m دقيقة';
  return m == 0 ? 'متبقٍ $h ساعة' : 'متبقٍ $h ساعة و$m دقيقة';
}

/// مدة محادثة التعارف بعد الموافقة
const introChatWindow = Duration(minutes: 10);

/// طلب حجز أول جلسة لطفل، مع الأذونات اللي اختارها ولي الأمر وقت الطلب
class LinkRequest {
  const LinkRequest({
    required this.child,
    required this.therapist,
    required this.sentAt,
    required this.shareReports,
    required this.allowMessaging,
    this.status = LinkStatus.pending,
    this.respondedAt,
    this.firstSession,
    this.note = '',
    this.remind = true,
    this.payMethod,
    this.paidAt,
    this.singleSession = false,
    this.receipt,
    this.missingAt,
    this.id = '',
    this.inPerson = false,
    this.allowVideoNotes = false,
  });

  /// ولي الأمر سمح بملاحظات الفيديو (الطفل بيسجّل فيديو قصير للأخصائي، والأخصائي كمان).
  /// مطفية لحد ما يوافق ولي الأمر صراحة من «الخصوصية والأمان».
  final bool allowVideoNotes;

  /// أول جلسة حضورية (بعيادة الأخصائي) بدل فيديو
  final bool inPerson;

  /// معرّف الحجز بـ Firestore (bookings/{id}). فاضي = لسا ما انحفظ / ديمو
  final String id;

  /// صورة إيصال التحويل اللي رفعها ولي الأمر (مسار الملف)
  final String? receipt;

  /// الأخصائي قال «لم تصلني الدفعة» بهالوقت (null = ما في مشكلة)
  final DateTime? missingAt;

  /// ولي الأمر اختار "دفع لكل جلسة" بدل الخطة الشهرية
  final bool singleSession;

  /// مبلغ الفاتورة حسب طريقة الدفع اللي اختارها
  int get amountUsd => singleSession ? therapist.carePlan.singleSessionUsd : therapist.carePlan.priceUsd;

  /// بند الفاتورة: "خطة الرعاية الشهرية · آدم" / "جلسة واحدة · آدم"
  String get invoiceItem => singleSession ? 'جلسة واحدة · ${child.firstName}' : 'خطة الرعاية الشهرية · ${child.firstName}';

  final ChildProfile child;
  final Therapist therapist;
  final DateTime sentAt;
  final bool shareReports, allowMessaging;
  final LinkStatus status;
  final DateTime? respondedAt;

  /// موعد أول جلسة المطلوب (null = طلب قديم بدون موعد)
  final DateTime? firstSession;
  final String note;
  final bool remind;
  final PayMethod? payMethod;
  final DateTime? paidAt;

  /// رقم الفاتورة اللي بتطلع تلقائيًا مع الموافقة (تجريبي). TODO: من السيرفر
  String get invoice => '#${100 + sentAt.millisecondsSinceEpoch % 900}';

  /// آخر وقت للدفع بعد الموافقة
  DateTime? get payBy => respondedAt?.add(paymentWindow);

  LinkRequest copyWith({
    LinkStatus? status,
    DateTime? respondedAt,
    bool? shareReports,
    bool? allowMessaging,
    bool? allowVideoNotes,
    PayMethod? payMethod,
    DateTime? paidAt,
    String? receipt,
    DateTime? missingAt,
    bool clearMissing = false,
  }) =>
      LinkRequest(
        id: id,
        receipt: receipt ?? this.receipt,
        missingAt: clearMissing ? null : (missingAt ?? this.missingAt),
        child: child,
        therapist: therapist,
        sentAt: sentAt,
        shareReports: shareReports ?? this.shareReports,
        allowMessaging: allowMessaging ?? this.allowMessaging,
        allowVideoNotes: allowVideoNotes ?? this.allowVideoNotes,
        status: status ?? this.status,
        respondedAt: respondedAt ?? this.respondedAt,
        firstSession: firstSession,
        note: note,
        remind: remind,
        payMethod: payMethod ?? this.payMethod,
        paidAt: paidAt ?? this.paidAt,
        singleSession: singleSession,
        inPerson: inPerson,
      );
}

/// طلبات الربط لكل طفل (المفتاح اسم الطفل). تجريبية لحد ما نربط Firebase.
/// أي شاشة بتسمعها بتتحدّث لحالها، وطلب طفل ما بيأثر على طفل تاني.
final linkRequests = ValueNotifier<Map<String, LinkRequest>>(const {});

/// حالة طلب الحجز لطفل معيّن (الموافقة اللي فاتتها مهلة الدفع كأنها ما صارت)
LinkStatus linkStatusOf(ChildProfile child) {
  final r = linkRequests.value[child.name];
  if (r == null) return LinkStatus.none;
  final payBy = r.payBy;
  if (r.status == LinkStatus.accepted && payBy != null && DateTime.now().isAfter(payBy)) return LinkStatus.none;
  return r.status;
}

void _saveRequest(LinkRequest r) {
  final before = linkRequests.value[r.child.name];
  linkRequests.value = {...linkRequests.value, r.child.name: r};
  onLinkRequestSaved?.call(before, r);
}

/// بيوصل كل تغيير على طلب حجز لـ Firestore (بيعيّنه firestore_sync للحسابات الحقيقية).
/// [before] = الحالة قبل التغيير (null = طلب جديد)
void Function(LinkRequest? before, LinkRequest after)? onLinkRequestSaved;

/// ولي الأمر لغى الطلب / الحجز (CANCELLED)
void Function(LinkRequest r)? onLinkRequestCancelled;

/// بيبعت طلب حجز أول جلسة لطفل (بيصير Pending)
void sendLinkRequest(
  ChildProfile child,
  Therapist therapist, {
  DateTime? firstSession,
  String note = '',
  bool remind = true,
  bool shareReports = true,
  bool allowMessaging = true,
  bool singleSession = false,
  bool inPerson = false,
}) {
  // TODO: إرسال الطلب للأخصائي (Firestore)
  _saveRequest(LinkRequest(
    child: child,
    therapist: therapist,
    sentAt: DateTime.now(),
    shareReports: shareReports,
    allowMessaging: allowMessaging,
    firstSession: firstSession,
    note: note,
    remind: remind,
    singleSession: singleSession,
    inPerson: inPerson,
  ));
}

/// «أرسلت الدفعة» (Figma 18.4): ولي الأمر حوّل للأخصائي مباشرة (جوال باي / بنك /
/// محفظة) ورفع صورة الإيصال ← بانتظار تأكيد الأخصائي (18.5). الأخصائي بيأكد
/// الاستلام (Therapist 11.1) ← PAID، أو «لم تصلني الدفعة» ← 18.7.
void payForPlan(ChildProfile child, PayMethod method, {String? receipt}) {
  final r = linkRequests.value[child.name];
  if (linkStatusOf(child) != LinkStatus.accepted || r == null) return;
  _saveRequest(r.copyWith(
      status: LinkStatus.paymentReview, payMethod: method, paidAt: DateTime.now(), receipt: receipt ?? 'IMG_2041.jpg'));
  // TODO: Firestore + إشعار للأخصائي (FCM)
}

/// الأخصائي أكّد وصول المبلغ ← الحجز بيتأكد والتواصل بينفتح
void confirmPaymentReceived(String childName) => onPaymentWebhook(childName);

/// الأخصائي: «لم تصلني الدفعة» ← ولي الأمر بيشوف 18.7 وبيعيد الإيصال
void reportPaymentMissing(String childName) {
  final r = linkRequests.value[childName];
  if (r == null || r.status != LinkStatus.paymentReview) return;
  _saveRequest(r.copyWith(missingAt: DateTime.now()));
  notify(NoticeKind.plan, 'لم تؤكد ${r.therapist.name} وصول الدفعة',
      'تأكد من الرقم والمبلغ، ثم أعد إرسال الإيصال.', childName: r.child.name);
}

/// ولي الأمر أعاد إرسال الإيصال (من محادثة الدفع) ← رجع بانتظار التأكيد
void resendReceipt(String childName, String receipt) {
  final r = linkRequests.value[childName];
  if (r == null || r.status != LinkStatus.paymentReview) return;
  _saveRequest(r.copyWith(receipt: receipt, paidAt: DateTime.now(), clearMissing: true));
}

/// الدفعة وصلت: الخطة بتتفعّل وأول جلسة بتنحجز (إذا موعدها لسا ما فات)
void confirmPlanPayment(String childName) {
  final r = linkRequests.value[childName];
  if (r == null || r.status != LinkStatus.paymentReview) return;
  final child = currentChildFor(r.child);
  recordPayment(PaymentRecord(
    invoice: r.invoice,
    childName: child.name,
    therapist: r.therapist,
    amountUsd: r.amountUsd,
    method: payMethodLabel(r.payMethod ?? PayMethod.jawwalPay),
    paidAt: DateTime.now(),
  ));
  final first = r.firstSession;
  if (r.singleSession) {
    // جلسة وحدة بدون خطة: الطفل بيصير مربوط، والجلسة محجوزة بسعرها
    updateChild(child.copyWith(therapist: r.therapist.name));
    markLinked(child);
    notify(NoticeKind.plan, 'تم تأكيد الجلسة',
        'وصلت دفعتك، وأصبح ${child.firstName} مرتبطاً بـ ${r.therapist.name}.', childName: child.name);
  } else {
    activatePlan(child, r.therapist);
  }
  if (first != null && first.isAfter(childModeClock())) {
    bookSession(child, r.therapist, first,
        note: r.note, remind: r.remind, singlePaidUsd: r.singleSession ? r.amountUsd : null, inPerson: r.inPerson);
  }
}

/// حجز مدفوع من قبل (التطبيق انفتح من جديد): بنرجّع الحالة بهدوء — بلا إشعارات،
/// وبلا حجز الجلسة الأولى من جديد (الجلسات بتيجي من Firestore)، والدفعة بتنسجّل مرة وحدة.
void restorePaidLink(LinkRequest r, {DateTime? confirmedAt}) {
  final child = currentChildFor(r.child);
  linkRequests.value = {...linkRequests.value, child.name: r.copyWith(status: LinkStatus.linked)};
  if (!payments.value.any((p) => p.childName == child.name && p.invoice == r.invoice && !p.renewal)) {
    recordPayment(PaymentRecord(
      invoice: r.invoice,
      childName: child.name,
      therapist: r.therapist,
      amountUsd: r.amountUsd,
      method: payMethodLabel(r.payMethod ?? PayMethod.jawwalPay),
      paidAt: confirmedAt ?? r.paidAt ?? DateTime.now(),
    ));
  }
  if (child.therapist != r.therapist.name && demoChildren.any((c) => c.name == child.name)) {
    updateChild(child.copyWith(therapist: r.therapist.name));
  }
}

/// ولي الأمر لغى الطلب (قبل الموافقة أو قبل الدفع)
void cancelLinkRequest(ChildProfile child) {
  final r = linkRequests.value[child.name];
  forgetChildLink(child.name);
  if (r != null) onLinkRequestCancelled?.call(r);
}

/// تعديل أذونات الأخصائي لطفل (من Privacy & Security)
void updateLinkPermissions(ChildProfile child, {bool? shareReports, bool? allowMessaging, bool? allowVideoNotes}) {
  final r = linkRequests.value[child.name];
  if (r == null) return;
  _saveRequest(r.copyWith(shareReports: shareReports, allowMessaging: allowMessaging, allowVideoNotes: allowVideoNotes));
}

/// ملاحظات الفيديو مسموحة لهالطفل؟ (ولي الأمر وافق من «الخصوصية والأمان»).
/// الديمو بلا طلب ربط: مسموحة عشان تنعرض الميزة.
bool videoNotesAllowed(ChildProfile child) {
  final r = linkRequests.value[child.name];
  if (r == null) return demoMode;
  return r.allowVideoNotes;
}

/// تغيير اسم الطفل / حذفه
void moveChildLink(String from, ChildProfile to) {
  final r = linkRequests.value[from];
  if (r == null) return;
  final m = {...linkRequests.value}..remove(from);
  m[to.name] = LinkRequest(
    child: to,
    therapist: r.therapist,
    sentAt: r.sentAt,
    shareReports: r.shareReports,
    allowMessaging: r.allowMessaging,
    allowVideoNotes: r.allowVideoNotes,
    status: r.status,
    respondedAt: r.respondedAt,
    firstSession: r.firstSession,
    note: r.note,
    remind: r.remind,
    payMethod: r.payMethod,
    paidAt: r.paidAt,
    singleSession: r.singleSession,
    receipt: r.receipt,
    missingAt: r.missingAt,
    id: r.id,
    inPerson: r.inPerson,
  );
  linkRequests.value = m;
}

void forgetChildLink(String name) =>
    linkRequests.value = {...linkRequests.value}..remove(name);

/// بعد تفعيل الخطة (الدفعة وصلت): الربط صار كامل
void markLinked(ChildProfile child) => _setStatus(child, LinkStatus.linked);

/// ردّ الأخصائي على الطلب من بوابة الأخصائي (ولي الأمر بيوصله إشعار).
// TODO: Firestore (الأخصائي بيكتب الرد، وولي الأمر بيسمع عليه)
void respondToLinkRequest(String childName, {required bool accept}) {
  final r = linkRequests.value[childName];
  if (r == null || r.status != LinkStatus.pending) return;
  _setStatus(r.child, accept ? LinkStatus.accepted : LinkStatus.declined);
}

void _setStatus(ChildProfile child, LinkStatus status) {
  final r = linkRequests.value[child.name];
  if (r == null) return;
  _saveRequest(r.copyWith(status: status, respondedAt: DateTime.now()));
  if (status == LinkStatus.accepted) {
    notify(NoticeKind.link, 'وافق ${r.therapist.name} على الموعد',
        '${r.singleSession ? 'ادفع ثمن الجلسة' : 'ادفع الخطة الشهرية'} خلال 24 ساعة لتأكيد أول جلسة لـ ${child.firstName}.',
        childName: child.name);
  } else if (status == LinkStatus.declined) {
    notify(NoticeKind.link, 'لم يتم تأكيد الحجز',
        '${r.therapist.name} غير متاح في هذا الموعد. اختر موعداً آخر أو أخصائياً آخر.',
        childName: child.name);
  }
}

/// بيمنع فتح نفس الشاشة مرتين أو الرجوع مرتين لما الكبس سريع:
/// بعد أول تنقّل الشاشة الحالية ما بتعود هي اللي فوق.
bool _isTop(BuildContext context) => ModalRoute.of(context)?.isCurrent ?? true;



String _time(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'ص' : 'م'}';
}

// ===================================================================
// أجزاء مشتركة
// ===================================================================

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.body, this.bottom});
  final String title;
  final Widget body;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _bg,
        // العنوان بالنص وعلى بعد 66 من أعلى الشاشة (ScreenHeader بدل AppBar)
        body: Column(
          children: [
            ScreenHeader(
              title: title,
              titleStyle: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w700, color: _ink),
            ),
            Expanded(child: SafeArea(top: false, child: body)),
          ],
        ),
        bottomNavigationBar: bottom,
      );
}

class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Color(0x0D000000), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        child: child,
      );
}

// أزرار الديزاين سيستم (Large 56)
Widget _primary(String text, VoidCallback? onTap, {IconData? icon}) =>
    AbberButton(text, onTap: onTap, icon: icon);

Widget _secondary(String text, VoidCallback onTap) =>
    AbberButton.secondary(text, onTap: onTap);

// ===================================================================
// 3) طلب الحجز: قيد المراجعة / مرفوض / دفع الخطة / جارٍ تأكيد الدفع
// ===================================================================

class LinkRequestScreen extends StatefulWidget {
  const LinkRequestScreen({super.key, required this.child});

  /// الطفل اللي بنعرض طلبه
  final ChildProfile child;

  @override
  State<LinkRequestScreen> createState() => _LinkRequestScreenState();
}

class _LinkRequestScreenState extends State<LinkRequestScreen> {
  /// آخر طلب انعرض. لما الطلب ينلغى الشاشة بتكون عم تتسكّر، فبنضل نعرض
  /// آخر حالة بدل ما تفضى وهي طالعة.
  LinkRequest? _shown;
  PayMethod? _method;

  /// صورة الإيصال المرفوعة (null = لسا ما رفع)
  String? _receipt;

  /// الطرق اللي فعّلها الأخصائي (Therapist 26)
  PayMethod _methodFor(Therapist t) => pickPayMethod(t, _method);

  Widget _nextSteps(List<(String, String, bool)> steps, {String? warning}) => nextStepsCard(steps, warning: warning);

  String _payeeNumber(Therapist t, PayMethod? m) {
    final a = payoutAccountFor(t, m ?? PayMethod.jawwalPay);
    return a.number.isEmpty ? '' : 'الرقم ${a.number} · ';
  }

  Future<void> _pickReceipt() async {
    final path = await pickReceiptImage();
    if (path != null && mounted) setState(() => _receipt = path);
  }

  void _pop() {
    if (_isTop(context)) Navigator.pop(context);
  }

  Future<void> _cancel(LinkRequest r, {required bool paid}) async {
    if (!_isTop(context)) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(paid ? 'إلغاء الحجز؟' : 'إلغاء الطلب؟'),
        content: Text(paid
            ? 'سيُلغى حجز أول جلسة مع ${r.therapist.name} ويعود الموعد متاحاً.'
            : 'سيتم إلغاء طلبك إلى ${r.therapist.name}.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إبقاء')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(paid ? 'إلغاء الحجز' : 'إلغاء الطلب', style: const TextStyle(color: _red))),
        ],
      ),
    );
    if (ok == true && mounted) {
      // TODO: إلغاء الطلب (Firestore)
      _pop();
      cancelLinkRequest(r.child);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Map<String, LinkRequest>>(
      valueListenable: linkRequests,
      builder: (context, requests, _) {
        final current = requests[widget.child.name];
        if (current != null && current.status != LinkStatus.none) _shown = current;
        final r = _shown;
        if (r == null) return const _Page(title: 'طلب الحجز', body: SizedBox.shrink());
        final t = r.therapist;
        final c = r.child;

        // الدفعة وصلت: تم تأكيد الحجز (أول جلسة) أو تفعيل الخطة
        if (r.status == LinkStatus.linked) {
          final child = currentChildFor(c);
          final b = nextBookingOf(child);
          return b != null
              ? BookingConfirmedScreen(child: child, booking: b)
              : PlanActivatedScreen(child: child, therapist: t);
        }

        final first = r.firstSession;
        final when = first == null ? '' : '${fullDate(first)} • ${clockOnly(first)}';
        late final String title;
        late final List<Widget> content;
        late final Widget bottom;

        switch (r.status) {
          case LinkStatus.declined:
            title = 'طلب الحجز';
            content = [
              _hero(r,
                  icon: Icons.close_rounded,
                  color: AppColors.error,
                  title: 'لم يتم تأكيد الحجز',
                  text: '${t.firstName} غير متاح في هذا الموعد. اختر موعدًا آخر أو أخصائيًا آخر.',
                  time: 'رُفض اليوم الساعة ${_time(r.respondedAt ?? DateTime.now())}'),
              _therapistCard(t),
              _childCard(c),
            ];
            bottom = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _primary('اختيار موعد آخر', () {
                  if (!_isTop(context)) return;
                  cancelLinkRequest(c);
                  Navigator.pushReplacement(context,
                      MaterialPageRoute(builder: (_) => SelectDateTimeScreen(child: c, therapist: t, firstSession: true)));
                }),
                const SizedBox(height: 12),
                _secondary('ابحث عن أخصائي آخر', () {
                  if (!_isTop(context)) return;
                  cancelLinkRequest(c);
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TherapistsBrowseScreen(child: c)));
                }),
              ],
            );

          case LinkStatus.accepted when linkStatusOf(c) == LinkStatus.none:
            // فاتت مهلة الدفع: الحجز انلغى لحاله والموعد رجع متاح لغيره
            title = 'طلب الحجز';
            content = [
              _hero(r,
                  icon: Icons.timer_off_outlined,
                  color: AppColors.error,
                  title: 'انتهت مهلة الدفع',
                  text: 'أُلغي الحجز تلقائيًا لعدم الدفع خلال 24 ساعة، وعاد الموعد متاحًا. يمكنك طلب موعد جديد.',
                  time: 'وافق ${t.firstName} الساعة ${_time(r.respondedAt ?? DateTime.now())}'),
              _therapistCard(t),
            ];
            bottom = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _primary('اختيار موعد آخر', () {
                  if (!_isTop(context)) return;
                  cancelLinkRequest(c);
                  Navigator.pushReplacement(context,
                      MaterialPageRoute(builder: (_) => SelectDateTimeScreen(child: c, therapist: t, firstSession: true)));
                }),
                const SizedBox(height: 12),
                _secondary('ابحث عن أخصائي آخر', () {
                  if (!_isTop(context)) return;
                  cancelLinkRequest(c);
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TherapistsBrowseScreen(child: c)));
                }),
              ],
            );

          case LinkStatus.accepted:
            // 18.4 الخطة الشهرية / 18.4.1 جلسة واحدة: تحويل مباشر للأخصائي + الإيصال
            title = r.singleSession ? 'دفع الجلسة' : 'دفع الخطة الشهرية';
            final left = (r.payBy ?? DateTime.now().add(paymentWindow)).difference(DateTime.now());
            content = [
              _hero(r,
                  icon: Icons.account_balance_wallet_outlined,
                  color: _teal,
                  title: '${t.g('وافق', 'وافقت')} ${t.name} على الموعد',
                  text: r.singleSession
                      ? 'ادفع ثمن الجلسة لـ ${t.name} مباشرة عبر جوال باي أو البنك خلال 24 ساعة لتأكيد موعد ${c.firstName}.'
                      : 'ادفع الخطة الشهرية لـ ${t.name} مباشرة عبر جوال باي أو البنك خلال 24 ساعة لتأكيد أول جلسة لـ${c.firstName}.',
                  pill: (timeLeftLabel(left), AppColors.warningLight, AppColors.errorDark),
                  time: '${t.g('وافق', 'وافقت')} اليوم الساعة ${_time(r.respondedAt ?? DateTime.now())}'),
              _afterPaymentChat(t),
              _invoice(r),
              _nextSteps([
                ('حوّل المبلغ إلى ${t.role}.', 'خلال 24 ساعة من ${t.g('موافقته', 'موافقتها')}', false),
                ('ارفع الإيصال واضغط «أرسلت الدفعة».', 'يصل ${t.role} إشعار للتأكيد', false),
                ('${t.g('يؤكد', 'تؤكد')} ${t.role} الاستلام، فيُفتح التواصل وتبدأ أول جلسة.', when, false),
              ], warning: 'إذا انتهت المهلة دون دفع، يُلغى الحجز ويعود الموعد متاحًا.'),
            ];
            bottom = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _primary('أرسلت الدفعة', _receipt == null
                    ? null
                    : () {
                        if (!_isTop(context)) return;
                        payForPlan(c, _methodFor(t), receipt: _receipt);
                      }),
                TextButton(
                  onPressed: () => _cancel(r, paid: true),
                  child: const Text('إلغاء الحجز', style: TextStyle(color: _red, fontSize: 15)),
                ),
              ],
            );

          case LinkStatus.paymentReview when r.missingAt != null:
            // 18.7 الأخصائي قال إن المبلغ ما وصل
            title = 'حالة الدفع';
            final method = payMethodLabel(r.payMethod ?? PayMethod.jawwalPay);
            content = [
              _hero(r,
                  icon: Icons.receipt_long_outlined,
                  color: AppColors.warningDarker,
                  title: 'لم ${t.g('يؤكد', 'تؤكد')} ${t.role} وصول الدفعة',
                  text: '${t.g('أبلغ', 'أبلغت')} ${t.name} أن المبلغ لم يصل إلى ${t.g('حسابه', 'حسابها')} بعد. '
                      'تأكد من الرقم والمبلغ، ثم أعد إرسال الإيصال.',
                  pill: ('تحتاج متابعة', AppColors.warningLight, AppColors.warningDarker),
                  pillIcon: Icons.lock_rounded,
                  time: '${t.g('أبلغ', 'أبلغت')} ${t.role} اليوم الساعة ${_time(r.missingAt!)}'),
              _nextSteps([
                ('حوّلت المبلغ عبر $method وأرفقت الإيصال.', '${_payeeNumber(t, r.payMethod)}المبلغ \$${r.amountUsd}', true),
                ('أعد إرسال الإيصال عبر محادثة الدفع.', 'أو أرسل إيصالًا جديدًا إن حوّلت مرة أخرى', false),
                ('إن استمرت المشكلة، تواصل مع دعم عبّر.', 'يبقى موعدك محجوزًا 24 ساعة إضافية', false),
              ]),
            ];
            bottom = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _primary('إعادة إرسال الإيصال', () {
                  if (!_isTop(context)) return;
                  Navigator.push(context, MaterialPageRoute(builder: (_) => ReceiptChatScreen(childName: c.name)));
                }),
                const SizedBox(height: 12),
                _secondary('تواصل مع الدعم', () {
                  if (!_isTop(context)) return;
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactSupportScreen()));
                }),
              ],
            );

          case LinkStatus.paymentReview:
            // 18.5 بانتظار تأكيد الأخصائي
            title = 'حالة الدفع';
            final method = payMethodLabel(r.payMethod ?? PayMethod.jawwalPay);
            content = [
              _hero(r,
                  icon: Icons.receipt_long_outlined,
                  color: AppColors.secondary,
                  title: 'بانتظار تأكيد ${t.role}',
                  text: 'أرسلنا إيصالك إلى ${t.name}. بمجرد أن ${t.g('يؤكد', 'تؤكد')} استلام الدفعة يتأكد حجزك ويُفتح التواصل.',
                  pill: ('بانتظار التأكيد', AppColors.secondaryLight, AppColors.secondaryDark),
                  pillIcon: Icons.lock_rounded,
                  time: 'أرسلت الدفعة اليوم الساعة ${_time(r.paidAt ?? DateTime.now())}'),
              _nextSteps([
                ('حوّلت المبلغ عبر $method وأرفقت الإيصال.', 'فاتورة رقم ${r.invoice}', true),
                ('${t.g('يؤكد', 'تؤكد')} ${t.name} الاستلام.', 'عادةً خلال ساعات قليلة', false),
                ('يُفتح التواصل وتبدأ أول جلسة في موعدها.', when, false),
              ]),
            ];
            bottom = _primary('العودة إلى الرئيسية', _pop);

          default: // pending
            title = 'طلب الحجز';
            content = [
              _hero(r,
                  icon: Icons.hourglass_empty_rounded,
                  color: AppColors.warning,
                  title: 'طلب الحجز قيد المراجعة',
                  text: 'يراجع ${t.firstName} طلب حجز أول جلسة لـ ${c.firstName}، وسنُعلمك عندما يؤكد الموعد.',
                  time: 'أُرسل اليوم الساعة ${_time(r.sentAt)}'),
              _therapistCard(t),
              _childCard(c),
              _permissionsCard(r),
              _nextSteps([
                ('يراجع ${t.firstName} طلبك.', 'عادةً يرد خلال 24 إلى 48 ساعة', false),
                ('${r.singleSession ? 'ادفع ثمن الجلسة' : 'ادفع الخطة الشهرية'} خلال ${paymentWindow.inMinutes} دقيقة من الموافقة.',
                    'عبر جوال باي أو البنك أو المحفظة، ويتأكد الدفع تلقائيًا', false),
                ('تبدأ أول جلسة في موعدها.', when, false),
              ]),
            ];
            bottom = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _primary('العودة إلى الرئيسية', _pop),
                TextButton(
                  onPressed: () => _cancel(r, paid: false),
                  child: const Text('إلغاء الطلب', style: TextStyle(color: _red, fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ],
            );
        }

        return _Page(
          title: title,
          bottom: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 10),
            child: SafeArea(top: false, child: bottom),
          ),
          body: ListView.separated(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 20),
            itemCount: content.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (_, i) => content[i],
          ),
        );
      },
    );
  }

  // ===== البطاقة العلوية (الأيقونة والحالة) =====
  Widget _hero(LinkRequest r,
      {required IconData icon,
      required Color color,
      required String title,
      required String text,
      required String time,
      (String, Color, Color)? pill,
      IconData pillIcon = Icons.access_time}) {
    return GestureDetector(
      // DEMO ONLY: ما في أخصائي حقيقي يرد لسا، فالضغط المطوّل على هالبطاقة
      // بيعمل دوره: قيد المراجعة ← وافق ← مرفوض، وبعد الدفع ← وصل الـ Webhook.
      // لازم ينشال لما نربط Firebase (الحالة بتيجي من رد الأخصائي).
      onLongPress: () => r.status == LinkStatus.paymentReview
          ? onPaymentWebhook(r.child.name)
          : _setStatus(
              r.child,
              switch (r.status) {
                LinkStatus.pending => LinkStatus.accepted,
                LinkStatus.accepted => LinkStatus.declined,
                _ => LinkStatus.pending,
              },
            ),
      child: _WhiteCard(
        padding: EdgeInsets.zero,
        child: Stack(
          children: [
            PositionedDirectional(
              end: -30,
              top: -40,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
              child: Column(
                children: [
                  CircleAvatar(radius: 26, backgroundColor: color, child: Icon(icon, size: 26, color: Colors.white)),
                  const SizedBox(height: 12),
                  Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.45, color: _body)),
                  if (pill != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: pill.$2, borderRadius: BorderRadius.circular(99)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(pillIcon, size: 14, color: pill.$3),
                          const SizedBox(width: 6),
                          Text(pill.$1, style: TextStyle(fontSize: 11, color: pill.$3)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  _timeRow(Icons.access_time, time),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeRow(IconData icon, String text) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 15, color: _grey),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 13, color: _grey)),
        ],
      );

  Widget _therapistCard(Therapist t) => _WhiteCard(
        child: Row(
          children: [
            TherapistAvatar(therapist: t, radius: 26, badge: true),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(t.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.verified, size: AppSpacing.icon, color: _tealDark),
                    ],
                  ),
                  Text(t.specialty, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: _tealDark)),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: _grey),
                      const SizedBox(width: 2),
                      Flexible(child: Text(t.clinic, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _childCard(ChildProfile c) => _WhiteCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('الطفل', style: TextStyle(fontSize: 12, color: _body)),
            const SizedBox(height: 8),
            Row(
              children: [
                ChildAvatar(radius: 24, name: c.name, photo: c.photo),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                      Text('${c.age} سنوات • ${c.program.isEmpty ? liuShort : c.program}',
                          overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.sentiment_satisfied_alt, color: AppColors.secondary),
              ],
            ),
          ],
        ),
      );

  /// الأذونات زي ما اختارها ولي الأمر وقت الطلب (المطفية رمادية بـ ✕)
  Widget _permissionsCard(LinkRequest r) {
    Widget item(String text, bool on) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: on ? AppColors.secondaryLight : AppColors.neutralLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: on ? _ink : _grey))),
              Icon(on ? Icons.check : Icons.close, size: 18, color: on ? _purple : _grey),
              if (!on) const Text(' مغلق', style: TextStyle(fontSize: 12, color: _grey)),
            ],
          ),
        );

    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('أذونات المشاركة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          item('مشاركة تقارير التقدّم', r.shareReports),
          item('مراسلة آمنة · ستكرزات تحت 10 سنين وكتابة من 10', r.allowMessaging),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 15, color: _body),
              SizedBox(width: 6),
              Expanded(child: Text('يمكنك تعديل هذه الأذونات من إعدادات الطفل.', style: TextStyle(fontSize: 12, color: _body))),
            ],
          ),
        ],
      ),
    );
  }

  /// «التواصل مع د. ملك بعد الدفع» (بدل محادثة التعارف)
  Widget _afterPaymentChat(Therapist t) => _WhiteCard(
        child: Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primaryLight,
              child: Icon(Icons.chat_bubble_outline, size: 22, color: _tealDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('التواصل مع ${t.name} بعد الدفع', style: const TextStyle(fontSize: 15, color: _ink)),
                  const SizedBox(height: 2),
                  const Text('تُفتح الرسائل والجلسات بينكما فور تأكيد الدفع.',
                      style: TextStyle(fontSize: 13, color: _body)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _invoice(LinkRequest r) => PayeeTransferCard(
        therapist: r.therapist,
        invoice: r.invoice,
        item: r.invoiceItem,
        amountUsd: r.amountUsd,
        method: _methodFor(r.therapist),
        onMethod: (m) => setState(() => _method = m),
        receipt: _receipt,
        onPickReceipt: _pickReceipt,
      );
}

/// طرق الدفع اللي جهّزها الأخصائي (إذا ما جهّز إشي: الكل)
List<PayMethod> payMethodsOf(Therapist t) {
  final p = payoutsOf(t);
  final list = [
    if (p.jawwal.ready) PayMethod.jawwalPay,
    if (p.bank.ready) PayMethod.bankOfPalestine,
    if (p.wallet.ready) PayMethod.eWallet,
  ];
  return list.isEmpty ? PayMethod.values : list;
}

/// الطريقة المختارة إذا الأخصائي بيستقبل عليها، وإلا أول طريقة عنده
PayMethod pickPayMethod(Therapist t, PayMethod? chosen) {
  final all = payMethodsOf(t);
  return chosen != null && all.contains(chosen) ? chosen : all.first;
}

/// الفاتورة + بيانات التحويل للأخصائي (مع نسخ) + رفع الإيصال (18.4 و 11.4)
class PayeeTransferCard extends StatelessWidget {
  const PayeeTransferCard({
    super.key,
    required this.therapist,
    required this.invoice,
    required this.item,
    required this.amountUsd,
    required this.method,
    required this.onMethod,
    required this.receipt,
    required this.onPickReceipt,
  });

  final Therapist therapist;
  final String invoice, item;
  final int amountUsd;
  final PayMethod method;
  final ValueChanged<PayMethod> onMethod;
  final String? receipt;
  final VoidCallback onPickReceipt;

  @override
  Widget build(BuildContext context) {
    final t = therapist;
    final acc = payoutAccountFor(t, method);
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Text(k, style: const TextStyle(fontSize: 13, color: _body)),
              const SizedBox(width: 12),
              Expanded(child: Text(v, textAlign: TextAlign.end, style: const TextStyle(fontSize: 15, color: _ink))),
            ],
          ),
        );
    Widget detail(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 12, color: AppColors.neutralDark)),
                    Text(value,
                        textDirection: RegExp(r'[A-Za-z0-9]').hasMatch(value) && !RegExp(r'[؀-ۿ]').hasMatch(value)
                            ? TextDirection.ltr
                            : null,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _ink)),
                  ],
                ),
              ),
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: value.replaceAll(' ', '')));
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(SnackBar(content: Text('تم نسخ $label')));
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy_rounded, size: 16, color: _teal),
                        SizedBox(width: 4),
                        Text('نسخ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _teal)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
    final numberLabel = switch (method) {
      PayMethod.jawwalPay => 'رقم جوال باي',
      PayMethod.bankOfPalestine => 'رقم الحساب (IBAN)',
      PayMethod.eWallet => 'رقم المحفظة',
    };
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('الفاتورة', style: TextStyle(fontSize: 16, color: _ink)),
          const SizedBox(height: 8),
          row('رقم الفاتورة', invoice.replaceAll('#', '')),
          row('البند', item),
          row('المبلغ', '\$$amountUsd'),
          const Divider(height: 24, color: AppColors.neutralLight),
          Text('حوّل المبلغ إلى ${t.name} عبر', style: const TextStyle(fontSize: 15, color: _ink)),
          const SizedBox(height: 12),
          for (final m in payMethodsOf(t))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: payMethodTile(m, method == m, () => onMethod(m),
                  label: m == PayMethod.bankOfPalestine && payoutAccountFor(t, m).provider.isNotEmpty
                      ? payoutAccountFor(t, m).provider
                      : null),
            ),
          Container(
            key: const ValueKey('payee-details'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                if (method == PayMethod.bankOfPalestine && acc.provider.isNotEmpty) detail('البنك', acc.provider),
                if (method == PayMethod.eWallet && acc.provider.isNotEmpty) detail('المحفظة', acc.provider),
                detail(numberLabel, acc.number),
                detail('اسم صاحب الحساب', acc.holder),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ReceiptUpload(file: receipt, onTap: onPickReceipt),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(8)),
            child: Text(
                'حوّل المبلغ من تطبيق جوال باي أو البنك، ثم ارجع وارفع صورة الإيصال. تظهر هذه البيانات لك فقط بعد قبول ${t.role} للحجز.',
                style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.primaryDarkHover)),
          ),
        ],
      ),
    );
  }
}

// ===================================================================
// 4) تجديد الخطة الشهرية — نفس مسار أول دفعة:
//    ولي الأمر بيحوّل للأخصائي مباشرة ويرفع الإيصال (11.4) ← بانتظار تأكيد
//    الأخصائي (11.5) ← الأخصائي بيأكد الاستلام (الخطة بتتجدد شهر) أو
//    «لم تصلني الدفعة» ← ولي الأمر بيعيد الإيصال.
// ===================================================================

/// دفعة تجديد بانتظار تأكيد الأخصائي
class RenewalPayment {
  const RenewalPayment({required this.method, required this.at, this.receipt, this.missingAt});

  final PayMethod method;

  /// وقت إرسال الدفعة (أو آخر إيصال)
  final DateTime at;

  /// صورة الإيصال (ملف على الجوال أو "fs:" على Firestore)
  final String? receipt;

  /// الأخصائي قال «لم تصلني الدفعة» (null = ما في مشكلة)
  final DateTime? missingAt;

  /// رقم فاتورة التجديد
  String get invoice => '#${100 + at.millisecondsSinceEpoch % 900}';
}

/// دفعات تجديد بانتظار التأكيد (اسم الطفل ← الدفعة)
final renewalPayments = ValueNotifier<Map<String, RenewalPayment>>(const {});

/// بيوصل دفعة التجديد (إرسال / إعادة إيصال / «لم تصلني») لـ Firestore — بيعيّنه firestore_sync
void Function(String childName, RenewalPayment r)? onRenewalSaved;

/// الأخصائي أكّد استلام دفعة التجديد — بيعيّنه firestore_sync
void Function(String childName, RenewalPayment paid)? onRenewalConfirmed;

void _saveRenewal(String childName, RenewalPayment r) {
  renewalPayments.value = {...renewalPayments.value, childName: r};
  onRenewalSaved?.call(childName, r);
}

/// «أرسلت الدفعة» للتجديد (11.4) ← بانتظار تأكيد الأخصائي (11.5)
void payRenewal(ChildProfile child, PayMethod method, {String? receipt}) {
  _saveRenewal(child.name, RenewalPayment(method: method, at: DateTime.now(), receipt: receipt ?? 'IMG_2041.jpg'));
}

/// الأخصائي: «لم تصلني دفعة التجديد»
void reportRenewalMissing(String childName) {
  final p = renewalPayments.value[childName];
  if (p == null) return;
  _saveRenewal(childName, RenewalPayment(method: p.method, at: p.at, receipt: p.receipt, missingAt: DateTime.now()));
}

/// ولي الأمر أعاد إرسال إيصال التجديد ← رجع بانتظار التأكيد
void resendRenewalReceipt(String childName, String receipt) {
  final p = renewalPayments.value[childName];
  if (p == null) return;
  _saveRenewal(childName, RenewalPayment(method: p.method, at: DateTime.now(), receipt: receipt));
}

/// دفعة تجديد جاية من Firestore (null = ما في دفعة معلّقة). ما بترجع تنكتب.
void applyRemoteRenewal(String childName, RenewalPayment? r) {
  final m = {...renewalPayments.value};
  if (r == null) {
    m.remove(childName);
  } else {
    m[childName] = r;
  }
  renewalPayments.value = m;
}

/// الأخصائي أكّد استلام دفعة التجديد ← الخطة بتتجدّد شهر
void confirmRenewalPayment(String childName) {
  final paid = renewalPayments.value[childName];
  if (paid == null) return;
  renewalPayments.value = {...renewalPayments.value}..remove(childName);
  for (final c in demoChildren) {
    if (c.name != childName) continue;
    final t = subscriptions.value[childName]?.therapist;
    if (t == null) continue;
    recordPayment(PaymentRecord(
      invoice: paid.invoice,
      childName: childName,
      therapist: t,
      amountUsd: t.carePlan.priceUsd,
      method: payMethodLabel(paid.method),
      paidAt: DateTime.now(),
      renewal: true,
    ));
    renewPlan(c);
  }
  onRenewalConfirmed?.call(childName, paid);
}

/// "ستنتقل إلى تطبيق X لإتمام الدفع..."
Widget payRedirectNote(PayMethod m, String after) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
      child: Text('ستنتقل إلى تطبيق ${payMethodLabel(m)} لإتمام الدفع، $after',
          style: const TextStyle(fontSize: 12, height: 1.4, color: _tealDark)),
    );

class PlanRenewalScreen extends StatefulWidget {
  const PlanRenewalScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  State<PlanRenewalScreen> createState() => _PlanRenewalScreenState();
}

class _PlanRenewalScreenState extends State<PlanRenewalScreen> {
  PayMethod? _method;
  String? _receipt;

  /// نهاية الخطة لما انفتحت الشاشة (لما تتغيّر = الدفعة وصلت وتجدّدت)
  late final DateTime? _endsAtOpen = subscriptions.value[widget.child.name]?.ends;

  /// رقم فاتورة التجديد قبل الإرسال
  late final String _invoice = '#${100 + DateTime.now().millisecondsSinceEpoch % 900}';

  Future<void> _pickReceipt() async {
    final path = await pickReceiptImage();
    if (path != null && mounted) setState(() => _receipt = path);
  }

  Future<void> _resend() async {
    final path = await pickReceiptImage();
    if (path != null && mounted) resendRenewalReceipt(widget.child.name, path);
  }

  /// DEMO ONLY: ما في أخصائي حقيقي بالديمو، فالضغط المطوّل بيأكد الدفعة بداله
  Widget _demoConfirm(Widget child) => demoMode
      ? GestureDetector(onLongPress: () => onPaymentWebhook(widget.child.name), child: child)
      : child;

  Widget _bottom(List<Widget> children) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 10),
        child: SafeArea(top: false, child: Column(mainAxisSize: MainAxisSize.min, children: children)),
      );

  Widget _list(List<Widget> children) => ListView.separated(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 20),
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, i) => children[i],
      );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([renewalPayments, subscriptions]),
      builder: (context, _) {
        final c = widget.child;
        final sub = subscriptions.value[c.name];
        final paid = renewalPayments.value[c.name];
        if (sub == null) return const _Page(title: 'تجديد الخطة الشهرية', body: SizedBox.shrink());
        final t = sub.therapist;
        final renewedAhead = paid == null && sub.ends != _endsAtOpen;
        final from = sub.isActive ? sub.ends : DateTime.now();
        final next = DateTime(from.year, from.month + 1, from.day);
        final sessions = t.carePlan.sessionsPerMonth == 2 ? 'جلستان جديدتان' : '${t.carePlan.sessionsPerMonth} جلسات جديدة';
        final renewStep = ('تتجدد الخطة لشهر جديد.', '$sessions حتى ${dayMonth(next)}', false);
        if (renewedAhead) {
          // الدفعة وصلت والخطة تجدّدت
          return _Page(
            title: 'تجديد الخطة الشهرية',
            bottom: _bottom([_primary('العودة إلى الرئيسية', () => Navigator.pop(context))]),
            body: _list([
              statusHero(
                  icon: Icons.check_rounded,
                  color: AppColors.success,
                  title: 'تم تجديد الخطة',
                  text: 'خطة ${c.firstName} مع ${t.name} فعّالة حتى ${longDate(sub.ends)}.'),
            ]),
          );
        }
        if (paid != null && paid.missingAt != null) {
          // الأخصائي قال إن دفعة التجديد ما وصلت
          final method = payMethodLabel(paid.method);
          final acc = payoutAccountFor(t, paid.method);
          return _Page(
            title: 'حالة الدفع',
            bottom: _bottom([
              _primary('إعادة إرسال الإيصال', _resend),
              const SizedBox(height: 12),
              _secondary('تواصل مع الدعم',
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactSupportScreen()))),
            ]),
            body: _list([
              statusHero(
                  icon: Icons.receipt_long_outlined,
                  color: AppColors.warningDarker,
                  title: 'لم ${t.g('يؤكد', 'تؤكد')} ${t.role} وصول دفعة التجديد',
                  text: '${t.g('أبلغ', 'أبلغت')} ${t.name} أن المبلغ لم يصل إلى ${t.g('حسابه', 'حسابها')} بعد. '
                      'تأكد من الرقم والمبلغ، ثم أعد إرسال الإيصال.',
                  pill: ('تحتاج متابعة', AppColors.warningLight, AppColors.warningDarker),
                  pillIcon: Icons.lock_rounded,
                  time: '${t.g('أبلغ', 'أبلغت')} ${t.role} الساعة ${_time(paid.missingAt!)}'),
              nextStepsCard([
                ('حوّلت المبلغ عبر $method وأرفقت الإيصال.',
                    '${acc.number.isEmpty ? '' : 'الرقم ${acc.number} · '}المبلغ ${t.carePlan.price}', true),
                ('أعد إرسال الإيصال.', 'أو أرسل إيصالًا جديدًا إن حوّلت مرة أخرى', false),
                ('إن استمرت المشكلة، تواصل مع دعم عبّر.', '', false),
              ]),
            ]),
          );
        }
        if (paid != null) {
          // 11.5 بانتظار تأكيد الأخصائي
          final method = payMethodLabel(paid.method);
          return _Page(
            title: 'حالة الدفع',
            bottom: _bottom([_primary('العودة إلى الرئيسية', () => Navigator.pop(context))]),
            body: _list([
              _demoConfirm(statusHero(
                  icon: Icons.receipt_long_outlined,
                  color: AppColors.secondary,
                  title: 'بانتظار تأكيد ${t.role}',
                  text: 'أرسلنا إيصالك إلى ${t.name}. بمجرد أن ${t.g('يؤكد', 'تؤكد')} استلام الدفعة تتجدد خطة ${c.firstName}.',
                  pill: ('بانتظار التأكيد', AppColors.secondaryLight, AppColors.secondaryDark),
                  pillIcon: Icons.lock_rounded,
                  time: 'أرسلت الدفعة الساعة ${_time(paid.at)}')),
              nextStepsCard([
                ('حوّلت المبلغ عبر $method وأرفقت الإيصال.', 'فاتورة رقم ${paid.invoice.replaceAll('#', '')}', true),
                ('${t.g('يؤكد', 'تؤكد')} ${t.name} الاستلام.', 'عادةً خلال ساعات قليلة', false),
                renewStep,
              ]),
            ]),
          );
        }
        // 11.4 حان موعد التجديد: تحويل مباشر للأخصائي + الإيصال
        final active = sub.isActive;
        final days = sub.ends.difference(childModeClock()).inHours / 24;
        final left = days.ceil().clamp(0, 99);
        final method = pickPayMethod(t, _method);
        return _Page(
          title: 'تجديد الخطة الشهرية',
          bottom: _bottom([
            _primary('أرسلت الدفعة', _receipt == null ? null : () => payRenewal(c, method, receipt: _receipt)),
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context)
                  ..clearSnackBars()
                  ..showSnackBar(const SnackBar(content: Text('سنذكّرك غدًا بتجديد الخطة')));
                Navigator.pop(context);
              },
              child: const Text('ذكّرني لاحقًا', style: TextStyle(color: _red, fontSize: 15)),
            ),
          ]),
          body: _list([
            statusHero(
                icon: Icons.autorenew_rounded,
                color: _teal,
                title: 'حان موعد تجديد خطة ${c.firstName}',
                text: active
                    ? 'تنتهي خطة ${c.firstName} الحالية في ${dayMonth(sub.ends)}. حوّل المبلغ قبل هذا الموعد لتستمر جلساته.'
                    : 'انتهت خطة ${c.firstName} مع ${t.name}. جدّدها لتعود الجلسات والمتابعة.',
                pill: active ? ('متبقٍ ${daysLabel(left)}', AppColors.errorLight, AppColors.errorDark) : null,
                pillIcon: Icons.timer_outlined,
                time: active ? 'الخطة الحالية حتى ${dayMonth(sub.ends)}' : 'انتهت في ${dayMonth(sub.ends)}'),
            PayeeTransferCard(
              therapist: t,
              invoice: _invoice,
              item: 'تجديد الخطة الشهرية · ${c.firstName}',
              amountUsd: t.carePlan.priceUsd,
              method: method,
              onMethod: (m) => setState(() => _method = m),
              receipt: _receipt,
              onPickReceipt: _pickReceipt,
            ),
            nextStepsCard([
              ('حوّل المبلغ إلى ${t.role}.', active ? 'قبل ${dayMonth(sub.ends)}' : 'لتعود الجلسات', false),
              ('ارفع الإيصال واضغط «أرسلت الدفعة».', 'يصل ${t.role} إشعار للتأكيد', false),
              ('${t.g('يؤكد', 'تؤكد')} ${t.role} الاستلام، فتتجدد الخطة لشهر جديد.', '$sessions حتى ${dayMonth(next)}', false),
            ], warning: 'إذا انتهت الخطة دون تجديد، يتوقف حجز الجلسات الجديدة حتى تأكيد الدفعة.'),
          ]),
        );
      },
    );
  }
}

/// "6 تشرين الثاني"
String dayMonth(DateTime d) => '${d.day} ${arabicMonths[d.month - 1]}';

/// "3 أيام" / "يوم واحد" / "يومين"
String daysLabel(int n) => switch (n) {
      0 || 1 => 'يوم واحد',
      2 => 'يومان',
      <= 10 => '$n أيام',
      _ => '$n يومًا',
    };

/// بطاقة الحالة فوق (أيقونة، عنوان، شرح، شارة، وقت)
Widget statusHero({
  required IconData icon,
  required Color color,
  required String title,
  required String text,
  (String, Color, Color)? pill,
  IconData pillIcon = Icons.access_time,
  String? time,
}) =>
    _WhiteCard(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          PositionedDirectional(
            end: -30,
            top: -40,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
            child: Column(
              children: [
                CircleAvatar(radius: 26, backgroundColor: color, child: Icon(icon, size: 26, color: Colors.white)),
                const SizedBox(height: 12),
                Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.45, color: _body)),
                if (pill != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: pill.$2, borderRadius: BorderRadius.circular(99)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(pillIcon, size: 14, color: pill.$3),
                        const SizedBox(width: 6),
                        Text(pill.$1, style: TextStyle(fontSize: 11, color: pill.$3)),
                      ],
                    ),
                  ),
                ],
                if (time != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.access_time, size: 15, color: _grey),
                      const SizedBox(width: 6),
                      Flexible(child: Text(time, style: const TextStyle(fontSize: 13, color: _grey))),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

/// "ماذا بعد؟" — (العنوان، التفاصيل، تمّت)
Widget nextStepsCard(List<(String, String, bool)> steps, {String? warning}) => _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ماذا بعد؟', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          for (var i = 0; i < steps.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: steps[i].$3 ? AppColors.success : _tealDark,
                        child: Text('${i + 1}', style: const TextStyle(fontSize: 11, color: Colors.white)),
                      ),
                      if (i != steps.length - 1)
                        Expanded(child: Container(width: 2, color: AppColors.neutralLightActive)),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(steps[i].$1, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                          if (steps[i].$2.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(steps[i].$2, style: const TextStyle(fontSize: 13, color: _body)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (warning != null) Text(warning, style: const TextStyle(fontSize: 12, color: AppColors.errorDark)),
        ],
      ),
    );

/// خيار طريقة دفع (راديو)
Widget payMethodTile(PayMethod m, bool on, VoidCallback onTap, {String? label}) => Semantics(
      selected: on,
      button: true,
      child: Material(
        color: on ? AppColors.primaryLight : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: on ? _teal : AppColors.neutralLightActive, width: on ? 1.5 : 1),
            ),
            child: Row(
              children: [
                Expanded(
                    child: Text(label ?? payMethodLabel(m),
                        style: TextStyle(fontSize: 14, fontWeight: on ? FontWeight.w600 : FontWeight.w400))),
                Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, color: on ? _tealDark : AppColors.neutral),
              ],
            ),
          ),
        ),
      ),
    );
