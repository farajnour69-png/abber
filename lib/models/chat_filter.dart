// فلتر محادثة التعارف (10 دقائق بعد موافقة الأخصائي): ممنوع إرسال أرقام،
// عشان التواصل والدفع يضلّوا داخل عبّر.
// TODO: نفس الفحص على السيرفر (Cloud Function) لأن التطبيق لحاله ممكن يتجاوز.

/// بيحوّل الأرقام العربية (٠-٩) والفارسية (۰-۹) لأرقام عادية
String normalizeDigits(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      b.writeCharCode(0x30 + r - 0x0660);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      b.writeCharCode(0x30 + r - 0x06F0);
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

/// 5 أرقام أو أكثر متتالية، حتى لو بينها مسافات أو شرطات أو نقاط
/// (مثل "0599 123 456" أو "٠٥٩٩-١٢٣" أو "+970.59...").
final _numberLike = RegExp(r'\d(?:[\s\-\.\(\)\+_/]*\d){4,}');

bool containsPhoneNumber(String text) => _numberLike.hasMatch(normalizeDigits(text));
