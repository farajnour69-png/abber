import 'package:flutter/material.dart';

import '../../models/payout_methods.dart';
import '../../models/therapist.dart';
import '../../theme/app_colors.dart';
import 'therapist_widgets.dart';

/// طرق استلام الدفع (Figma: Therapist 26 من حسابي، و 07.1 بخطوات التسجيل)
/// [onboarding] = خطوة بالتسجيل: الملاحظة والزر «متابعة» بدل «حفظ»، والشاشة بترجع true.
class PayoutMethodsScreen extends StatefulWidget {
  const PayoutMethodsScreen({super.key, required this.therapist, this.onboarding = false});
  final Therapist therapist;
  final bool onboarding;

  @override
  State<PayoutMethodsScreen> createState() => _PayoutMethodsScreenState();
}

class _PayoutMethodsScreenState extends State<PayoutMethodsScreen> {
  late PayoutMethods _m = payoutsOf(widget.therapist);
  late final _jNum = TextEditingController(text: _m.jawwal.number);
  late final _jName = TextEditingController(text: _m.jawwal.holder);
  late final _bBank = TextEditingController(text: _m.bank.provider);
  late final _bIban = TextEditingController(text: _m.bank.number);
  late final _bName = TextEditingController(text: _m.bank.holder);
  late final _wProv = TextEditingController(text: _m.wallet.provider);
  late final _wNum = TextEditingController(text: _m.wallet.number);
  late final _wName = TextEditingController(text: _m.wallet.holder);

  @override
  void dispose() {
    for (final c in [_jNum, _jName, _bBank, _bIban, _bName, _wProv, _wNum, _wName]) {
      c.dispose();
    }
    super.dispose();
  }

  PayoutMethods get _current => PayoutMethods(
        jawwal: _m.jawwal.copyWith(number: _jNum.text, holder: _jName.text),
        bank: _m.bank.copyWith(provider: _bBank.text, number: _bIban.text, holder: _bName.text),
        wallet: _m.wallet.copyWith(provider: _wProv.text, number: _wNum.text, holder: _wName.text),
      );

  void _save() {
    final m = _current;
    if (!m.hasAny) {
      tSnack(context, 'فعّل طريقة واحدة على الأقل وأكمل بياناتها.');
      return;
    }
    savePayouts(widget.therapist, m);
    if (widget.onboarding) {
      Navigator.pop(context, true);
    } else {
      tSnack(context, 'تم حفظ طرق استلام الدفع');
      Navigator.maybePop(context);
    }
  }

  Widget _field(String label, TextEditingController c, {TextInputType? type, TextDirection? dir}) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: tMuted)),
            const SizedBox(height: 6),
            TextField(
              controller: c,
              keyboardType: type,
              textDirection: dir,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 15, color: tInk),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.surface,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.neutralLightActive)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: tTeal, width: 1.5)),
              ),
            ),
          ],
        ),
      );

  Widget _method({
    required Key key,
    required IconData icon,
    required String title,
    required String sub,
    required bool on,
    required ValueChanged<bool> onChanged,
    required List<Widget> fields,
  }) =>
      Container(
        key: key,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.neutralLight),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, size: 22, color: tTeal),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                      Text(sub, style: const TextStyle(fontSize: 12, color: tMuted)),
                    ],
                  ),
                ),
                Switch(
                  value: on,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.secondaryDark,
                  onChanged: onChanged,
                ),
              ],
            ),
            if (on) ...fields,
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ltr = TextDirection.ltr;
    return TPage(
      title: 'طرق استلام الدفع',
      bottom: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: tButton(widget.onboarding ? 'متابعة' : 'حفظ', _current.hasAny ? _save : null),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, size: 16, color: tInk),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.onboarding
                        ? 'أضف طريقة واحدة على الأقل لاستلام دفعات الأهالي. هذه الخطوة مطلوبة قبل قبول أي حجز، ولا تظهر البيانات إلا للعائلات التي قبلت حجزها.'
                        : 'يرى وليّ الأمر هذه البيانات فقط بعد قبولك للحجز، ليحوّل لك المبلغ مباشرة. التطبيق لا يستلم أي مبالغ.',
                    style: const TextStyle(fontSize: 12, height: 1.5, color: tInk),
                  ),
                ),
              ],
            ),
          ),
          _method(
            key: const ValueKey('payout-jawwal'),
            icon: Icons.phone_outlined,
            title: 'جوال باي',
            sub: 'رقم المحفظة والاسم المسجّل',
            on: _m.jawwal.on,
            onChanged: (v) => setState(() => _m = _m.copyWith(jawwal: _m.jawwal.copyWith(on: v))),
            fields: [
              _field('رقم محفظة جوال باي', _jNum, type: TextInputType.phone, dir: ltr),
              _field('اسم صاحب الحساب', _jName),
            ],
          ),
          _method(
            key: const ValueKey('payout-bank'),
            icon: Icons.credit_card_rounded,
            title: 'حساب بنكي',
            sub: 'واسم صاحب الحساب IBAN',
            on: _m.bank.on,
            onChanged: (v) => setState(() => _m = _m.copyWith(bank: _m.bank.copyWith(on: v))),
            fields: [
              _field('اسم البنك', _bBank),
              _field('رقم الحساب (IBAN)', _bIban, dir: ltr),
              _field('اسم صاحب الحساب', _bName),
            ],
          ),
          _method(
            key: const ValueKey('payout-wallet'),
            icon: Icons.account_balance_wallet_outlined,
            title: 'محفظة إلكترونية أخرى',
            sub: 'مثل PalPay',
            on: _m.wallet.on,
            onChanged: (v) => setState(() => _m = _m.copyWith(wallet: _m.wallet.copyWith(on: v))),
            fields: [
              _field('اسم المحفظة', _wProv),
              _field('رقم المحفظة', _wNum, type: TextInputType.phone, dir: ltr),
              _field('اسم صاحب الحساب', _wName),
            ],
          ),
        ],
      ),
    );
  }
}
