import 'package:flutter/foundation.dart';

import 'therapist.dart';

// ===================================================================
// طرق استلام الدفع للأخصائي (Figma: Therapist 07.1 بالتسجيل، و 26 من حسابي)
// ولي الأمر بيحوّل للأخصائي مباشرة (جوال باي / بنك / محفظة) وبيرفع الإيصال،
// والأخصائي بيأكد الاستلام. البيانات بتظهر لولي الأمر بس بعد قبول الحجز.
// TODO: Firestore — therapists/{uid}/private/payout (مش بالملف العام)
// ===================================================================

/// طريقة استلام وحدة (رقم/حساب + اسم صاحب الحساب)
class PayoutAccount {
  const PayoutAccount({this.on = false, this.provider = '', this.number = '', this.holder = ''});

  final bool on;

  /// اسم البنك أو المحفظة (فاضي لجوال باي)
  final String provider;

  /// رقم المحفظة / IBAN
  final String number;
  final String holder;

  /// مفعّلة وبياناتها كاملة
  bool get ready => on && number.trim().isNotEmpty && holder.trim().isNotEmpty;

  PayoutAccount copyWith({bool? on, String? provider, String? number, String? holder}) => PayoutAccount(
        on: on ?? this.on,
        provider: provider ?? this.provider,
        number: number ?? this.number,
        holder: holder ?? this.holder,
      );
}

class PayoutMethods {
  const PayoutMethods({
    this.jawwal = const PayoutAccount(),
    this.bank = const PayoutAccount(),
    this.wallet = const PayoutAccount(),
  });

  final PayoutAccount jawwal, bank, wallet;

  /// في طريقة وحدة على الأقل جاهزة (شرط قبول أي حجز)
  bool get hasAny => jawwal.ready || bank.ready || wallet.ready;

  PayoutMethods copyWith({PayoutAccount? jawwal, PayoutAccount? bank, PayoutAccount? wallet}) =>
      PayoutMethods(jawwal: jawwal ?? this.jawwal, bank: bank ?? this.bank, wallet: wallet ?? this.wallet);
}

/// طرق الاستلام لكل أخصائي (بالإيميل)
final therapistPayouts = ValueNotifier<Map<String, PayoutMethods>>(_demo());

Map<String, PayoutMethods> _demo() => {
      for (final t in demoTherapists)
        t.email: PayoutMethods(
          jawwal: PayoutAccount(on: true, number: '0599 123 456', holder: _plainName(t.name)),
          bank: PayoutAccount(
              on: true, provider: 'بنك فلسطين', number: 'PS92 PALS 0000 0000 0400 1234 5678', holder: _plainName(t.name)),
        ),
    };

String _plainName(String name) => name.replaceFirst('د. ', '');

PayoutMethods payoutsOf(Therapist t) => therapistPayouts.value[t.email] ?? const PayoutMethods();

void savePayouts(Therapist t, PayoutMethods m) {
  therapistPayouts.value = {...therapistPayouts.value, t.email: m};
  onPayoutsSaved?.call(t, m);
}

/// بيحفظ طرق الاستلام على Firestore (بيعيّنه firestore_sync للحسابات الحقيقية)
void Function(Therapist, PayoutMethods)? onPayoutsSaved;

Map<String, dynamic> payoutAccountToMap(PayoutAccount a) =>
    {'on': a.on, 'provider': a.provider, 'number': a.number, 'holder': a.holder};

PayoutAccount payoutAccountFromMap(Object? v) {
  final m = v is Map ? v.cast<String, dynamic>() : const <String, dynamic>{};
  return PayoutAccount(
    on: m['on'] as bool? ?? false,
    provider: m['provider'] as String? ?? '',
    number: m['number'] as String? ?? '',
    holder: m['holder'] as String? ?? '',
  );
}

Map<String, dynamic> payoutsToMap(PayoutMethods m) =>
    {'jawwal': payoutAccountToMap(m.jawwal), 'bank': payoutAccountToMap(m.bank), 'wallet': payoutAccountToMap(m.wallet)};

PayoutMethods payoutsFromMap(Map<String, dynamic>? d) => d == null
    ? const PayoutMethods()
    : PayoutMethods(
        jawwal: payoutAccountFromMap(d['jawwal']),
        bank: payoutAccountFromMap(d['bank']),
        wallet: payoutAccountFromMap(d['wallet']),
      );

/// طرق الاستلام اللي وصلت مع الحجز (ولي الأمر بيشوفها بعد القبول)
void applyRemotePayouts(Therapist t, PayoutMethods m) =>
    therapistPayouts.value = {...therapistPayouts.value, t.email: m};

void resetPayouts() => therapistPayouts.value = _demo();
