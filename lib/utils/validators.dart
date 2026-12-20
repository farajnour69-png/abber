final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// فحص بسيط لشكل الإيميل (name@domain.tld)
bool isValidEmail(String value) => _emailPattern.hasMatch(value.trim());
