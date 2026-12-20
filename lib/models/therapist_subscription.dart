import 'package:flutter/foundation.dart';

import 'child_progress.dart' show childModeClock;
import 'therapist.dart';

// ===================================================================
// اشتراك الأخصائي (Figma: Therapist 25 · 25.1 · 25.2 · 25.3 · 25.4)
// - أول 6 شهور من الانضمام: مجاني.
// - بعدها: فاتورة شهرية = 15% من الدفعات اللي أكّد الأخصائي استلامها خلال الشهر.
//   بتصدر أول الشهر، وآخر موعد للدفع يوم 7. الأخصائي بيحوّل لعبّر (جوال باي)
//   وبيرفع الإيصال ← فريق عبّر بيراجعه خلال يوم عمل.
// - إذا فات موعد الدفع: ملفه بيختفي من البحث وما بتوصله طلبات جديدة، بس
//   جلساته الحالية بتكمّل. بعد 30 يوم تأخير الحساب بيتعلّق لحد الدفع.
// TODO: Firestore (therapist_invoices) + مراجعة الإيصال من لوحة الإدارة
// ===================================================================

/// مدة الفترة المجانية من تاريخ الانضمام (من إعدادات المنصّة config/app، وهاي القيمة الافتراضية)
int freeTrialMonths = 6;

/// نسبة عبّر من أرباح الأخصائي الشهرية بعد الفترة المجانية (من config/app)
double platformCommission = 0.15;

/// حدود سعر الجلسة اللي بيحددها الأخصائي (من config/app)
int sessionPriceMinUsd = 15, sessionPriceMaxUsd = 40;

/// إعدادات المنصّة وصلت من Firestore (لوحة الإدارة)
void applyPlatformConfig({
  required double commission,
  required int trialMonths,
  required int priceMin,
  required int priceMax,
}) {
  platformCommission = commission.clamp(0.0, 0.5);
  freeTrialMonths = trialMonths.clamp(0, 24);
  sessionPriceMinUsd = priceMin;
  sessionPriceMaxUsd = priceMax < priceMin ? priceMin : priceMax;
  therapistSubscriptions.value = {...therapistSubscriptions.value}; // تحديث الشاشات
}

void resetPlatformConfig() {
  platformCommission = 0.15;
  freeTrialMonths = 6;
  sessionPriceMinUsd = 15;
  sessionPriceMaxUsd = 40;
}

/// "15%"
String get commissionPercent => '${(platformCommission * 100).round()}%';

/// آخر يوم بالشهر لدفع فاتورة الشهر الماضي
const invoiceDueDay = 7;

/// بعد هالمدة من التأخير الحساب بيتعلّق
const suspendAfter = Duration(days: 30);

/// نبّه الأخصائي قبل نهاية الفترة المجانية بهالمدة
const trialReminderWindow = Duration(days: 14);

/// حساب عبّر لاستلام نسبة الاشتراك (Figma 25.2)
const abberPayee = (number: '0599565836', holder: 'شركة عبّر للتقنية');

enum TherapistTier { trial, active, expired }

String tierLabel(TherapistTier t) => switch (t) {
      TherapistTier.trial => 'الفترة المجانية',
      TherapistTier.active => 'الاشتراك فعّال',
      TherapistTier.expired => 'الاشتراك متأخر',
    };

/// اللي بيشمله الاشتراك (نفس القائمة بشاشة الاشتراك)
const subscriptionIncludes = [
  'استقبال طلبات الحجز من الأهالي',
  'جلسات فيديو ومراسلة آمنة مع الأهالي',
  'ملف مهني يظهر للأهالي في البحث',
];

/// سطر العمولة بشاشات الاشتراك والأرباح
String get commissionNote => 'مجانًا خلال الفترة المجانية، وبعدها $commissionPercent من أرباحك الشهرية.';

class TherapistSubscription {
  const TherapistSubscription({required this.joinedAt, this.paidUntil, this.invoiceSentAt, this.invoiceReceipt});

  final DateTime joinedAt;

  /// موعد الفاتورة الجاية بعد آخر فاتورة مدفوعة (null = ما دفع ولا فاتورة لسا)
  final DateTime? paidUntil;

  /// أرسل إيصال الفاتورة الحالية وهو قيد مراجعة فريق عبّر
  final DateTime? invoiceSentAt;
  final String? invoiceReceipt;

  DateTime get trialEndsAt => DateTime(joinedAt.year, joinedAt.month + freeTrialMonths, joinedAt.day);

  /// آخر موعد لدفع الفاتورة المفتوحة
  DateTime get nextDueAt => paidUntil ?? DateTime(trialEndsAt.year, trialEndsAt.month + 1, invoiceDueDay);

  /// شهر الفاتورة المفتوحة (الشهر اللي قبل موعدها)
  DateTime get invoiceMonth => DateTime(nextDueAt.year, nextDueAt.month - 1);

  /// تاريخ صدور الفاتورة (أول الشهر)
  DateTime get invoiceIssuedAt => DateTime(nextDueAt.year, nextDueAt.month, 1);

  bool get underReview => invoiceSentAt != null;

  TherapistTier tierAt(DateTime now) {
    if (now.isBefore(trialEndsAt)) return TherapistTier.trial;
    final due = DateTime(nextDueAt.year, nextDueAt.month, nextDueAt.day + 1);
    if (now.isBefore(due) || underReview) return TherapistTier.active;
    return TherapistTier.expired;
  }

  TherapistTier get tier => tierAt(childModeClock());

  /// الفاتورة صدرت ولسا ما انبعت إيصالها
  bool get invoiceOpen => tier != TherapistTier.trial && !underReview && !childModeClock().isBefore(invoiceIssuedAt);

  /// متأخر 30 يوم ← الحساب معلّق
  bool get suspended => tier == TherapistTier.expired && childModeClock().isAfter(nextDueAt.add(suspendAfter));

  /// نسبة عبّر هلأ: صفر بالفترة المجانية، وبعدها 15%
  double get commission => tier == TherapistTier.trial ? 0 : platformCommission;

  /// بيستقبل طلبات حجز ويظهر بالبحث؟
  bool get canTakeNewChildren => tier != TherapistTier.expired;

  /// الشهر الحالي من الفترة المجانية (1..6)
  int get trialMonth {
    final now = childModeClock();
    final m = (now.year - joinedAt.year) * 12 + now.month - joinedAt.month + (now.day >= joinedAt.day ? 1 : 0);
    return m.clamp(1, freeTrialMonths);
  }

  /// الشهور الباقية من الفترة المجانية
  int get trialMonthsLeft => (freeTrialMonths - trialMonth).clamp(0, freeTrialMonths);

  /// أيام الفترة المجانية الباقية (0 إذا خلصت)
  int get trialDaysLeft {
    final left = trialEndsAt.difference(childModeClock());
    return left.isNegative ? 0 : (left.inHours / 24).ceil();
  }

  /// الفترة المجانية قرّبت تخلص (آخر أسبوعين)
  bool get trialEndingSoon =>
      tier == TherapistTier.trial && trialEndsAt.difference(childModeClock()) <= trialReminderWindow && paidUntil == null;

  TherapistSubscription copyWith({DateTime? paidUntil, DateTime? invoiceSentAt, String? invoiceReceipt, bool clearSent = false}) =>
      TherapistSubscription(
        joinedAt: joinedAt,
        paidUntil: paidUntil ?? this.paidUntil,
        invoiceSentAt: clearSent ? null : (invoiceSentAt ?? this.invoiceSentAt),
        invoiceReceipt: clearSent ? null : (invoiceReceipt ?? this.invoiceReceipt),
      );
}

/// اشتراكات الأخصائيين (بالإيميل)
final therapistSubscriptions = ValueNotifier<Map<String, TherapistSubscription>>(_demo());

Map<String, TherapistSubscription> _demo() {
  // الديمو (زي التصميم): د. ملك انضمت من شهر وشوي ← الشهر 2 من 6
  final now = childModeClock();
  return {
    for (final t in demoTherapists) t.email: TherapistSubscription(joinedAt: DateTime(now.year, now.month - 1, now.day - 1)),
  };
}

TherapistSubscription subscriptionOfTherapist(Therapist t) =>
    therapistSubscriptions.value[t.email] ?? TherapistSubscription(joinedAt: childModeClock());

void _save(Therapist t, TherapistSubscription s) =>
    therapistSubscriptions.value = {...therapistSubscriptions.value, t.email: s};

/// نسبة عبّر من أرباح الأخصائي هلأ
double commissionFor(Therapist t) => subscriptionOfTherapist(t).commission;

/// «أرسلت الدفعة» من فاتورة الاشتراك (25.2) ← قيد المراجعة (25.4)
void sendSubscriptionPayment(Therapist t, String receipt) {
  final sub = subscriptionOfTherapist(t).copyWith(invoiceSentAt: childModeClock(), invoiceReceipt: receipt);
  _save(t, sub);
  onSubscriptionPaymentSent?.call(t, sub, receipt);
}

/// بيوصل الفاتورة والإيصال لـ Firestore (therapist_invoices) — بيعيّنه firestore_sync
void Function(Therapist t, TherapistSubscription sub, String receipt)? onSubscriptionPaymentSent;

/// الأدمن رفض إيصال الفاتورة المفتوحة: ملاحظته (null = ما في رفض)
final invoiceRejection = ValueNotifier<String?>(null);

/// اشتراك الأخصائي جاي من Firestore: تاريخ الانضمام ولوين مدفوع (therapist_billing)،
/// وحالة فاتورة الشهر المفتوحة (therapist_invoices): قيد المراجعة أو لا.
void applyRemoteBilling(Therapist t,
    {required DateTime joinedAt, DateTime? paidUntil, DateTime? sentAt, String? receipt}) {
  _save(
      t,
      TherapistSubscription(
        joinedAt: joinedAt,
        paidUntil: paidUntil,
        invoiceSentAt: sentAt,
        invoiceReceipt: sentAt == null ? null : receipt,
      ));
}

/// فريق عبّر أكّد وصول دفعة الاشتراك ← الفاتورة الجاية الشهر الجاي.
/// إذا لسا بالفترة المجانية، أول فاتورة بتضل بعد ما تخلص (ما بيضيع منها شي).
void onTherapistSubscriptionWebhook(Therapist t, {int months = 1}) {
  final sub = subscriptionOfTherapist(t);
  final due = sub.nextDueAt;
  _save(t, sub.copyWith(paidUntil: DateTime(due.year, due.month + months, invoiceDueDay), clearSent: true));
}

void resetTherapistSubscriptions() {
  resetPlatformConfig();
  invoiceRejection.value = null;
  therapistSubscriptions.value = _demo();
}
