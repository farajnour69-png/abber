import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// ===================================================================
// الرمز السري لولي الأمر (للخروج من وضع الطفل)
//
// - الرقم نفسه ما بينحفظ أبدًا: بنحفظ SHA-256(salt + الرمز) بالتخزين الآمن
//   على الجهاز (Keychain / Keystore). الـ salt عشوائي لكل جهاز.
// - رمز واحد لكل حساب (بينعمل مع أول طفل، وكل الأطفال بعده بيستعملوه).
//   محفوظ باسم الحساب (uid): الخروج ما بيمسحه (بيرجع لما يدخل نفس الحساب)،
//   وحساب تاني على نفس الجوال ما بيشوفه ولا بيمسحه. بينمسح بس مع حذف الحساب.
// - نسي الرمز ← بيدخل كلمة سر حسابه (reauthenticate) وبيعمل رمز جديد.
// - محاولات غلط ورا بعض ← وقف مؤقت بيطول مع التكرار (وبيضل بعد إعادة التشغيل).
// ===================================================================

const _kSalt = 'guardian_pin_salt';

// مفاتيح كل حساب: guardian_pin_hash_{uid} ...
String _kHash(String uid) => 'guardian_pin_hash_$uid';
String _kFails(String uid) => 'guardian_pin_fails_$uid';
String _kLockedUntil(String uid) => 'guardian_pin_locked_until_$uid';

// المفاتيح القديمة (رمز واحد للجهاز مع صاحبه): بننقلها لمفاتيح الحساب أول مرة
const _kLegacyHash = 'guardian_pin_hash';
const _kLegacyOwner = 'guardian_pin_owner';
const _kLegacyFails = 'guardian_pin_fails';
const _kLegacyLockedUntil = 'guardian_pin_locked_until';

/// بعد كم محاولة غلط ورا بعض بيبلّش الوقف
const pinMaxAttempts = 5;

/// أول وقف، وبيتضاعف مع كل غلطة بعده (لحد [pinMaxLock])
const pinFirstLock = Duration(seconds: 30);
const pinMaxLock = Duration(minutes: 15);

enum PinCheck { ok, wrong, locked }

const _storage = FlutterSecureStorage();

String? _hash;
String? _salt;
int _fails = 0;
DateTime? _lockedUntil;

/// في رمز للحساب على هالجهاز؟
bool get hasGuardianPin => _hash != null;

/// كم باقي على الوقف (صفر = مش موقوف)
Duration get pinLockRemaining {
  final until = _lockedUntil;
  if (until == null) return Duration.zero;
  final left = until.difference(DateTime.now());
  return left.isNegative ? Duration.zero : left;
}

String _digest(String salt, String pin) => sha256.convert(utf8.encode('$salt:$pin')).toString();

String _newSalt() {
  final r = Random.secure();
  return base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
}

/// الكتابة بالتخزين الآمن بالخلفية (بالاختبارات ما في تخزين: بنضل بالذاكرة)
void _write(String key, String? value) {
  final f = value == null ? _storage.delete(key: key) : _storage.write(key: key, value: value);
  f.catchError((_) {});
}

/// الحساب الداخل (uid): الرمز بينحفظ وبينقرأ باسمه. null = بالذاكرة بس (ديمو)
String? _owner;

/// لما يدخل حساب حقيقي: بنقرأ رمزه (إذا عمله قبل، حتى لو طلع ورجع) وحالة الوقف
Future<void> loadGuardianPin(String uid) async {
  _owner = uid;
  try {
    final all = await _storage.readAll();
    if (_owner != uid) return; // الحساب تغيّر بالنص
    _salt = all[_kSalt];
    var hash = all[_kHash(uid)];
    var fails = all[_kFails(uid)];
    var until = all[_kLockedUntil(uid)];
    // رمز محفوظ بالطريقة القديمة لنفس الحساب ← بننقله لمفاتيحه
    if (hash == null && all[_kLegacyOwner] == uid && all[_kLegacyHash] != null) {
      hash = all[_kLegacyHash];
      fails = all[_kLegacyFails];
      until = all[_kLegacyLockedUntil];
      _write(_kHash(uid), hash);
      _write(_kFails(uid), fails);
      _write(_kLockedUntil(uid), until);
      for (final k in [_kLegacyHash, _kLegacyOwner, _kLegacyFails, _kLegacyLockedUntil]) {
        _write(k, null);
      }
    }
    _hash = hash;
    _fails = int.tryParse(fails ?? '') ?? 0;
    final u = int.tryParse(until ?? '');
    _lockedUntil = u == null ? null : DateTime.fromMillisecondsSinceEpoch(u);
  } catch (_) {
    // ما في تخزين آمن (اختبارات): بنبلّش بلا رمز
  }
}

/// بيزيد كل ما انعمل رمز جديد (عشان الشاشة تعرف إنه انغيّر من «نسيت الرمز»)
int pinChangeCount = 0;

/// رمز جديد (إنشاء / تغيير / بعد ما نسيه). [persist] = false للحساب التجريبي.
void setGuardianPin(String pin, {bool persist = true}) {
  pinChangeCount++;
  final salt = _salt ??= _newSalt();
  _hash = _digest(salt, pin);
  _fails = 0;
  _lockedUntil = null;
  final uid = _owner;
  if (!persist || uid == null) return;
  _write(_kSalt, salt);
  _write(_kHash(uid), _hash);
  _write(_kFails(uid), null);
  _write(_kLockedUntil(uid), null);
}

/// التحقق من الرمز (مع الوقف بعد المحاولات الغلط)
PinCheck checkGuardianPin(String pin) {
  if (pinLockRemaining > Duration.zero) return PinCheck.locked;
  final salt = _salt, hash = _hash;
  if (salt != null && hash != null && _digest(salt, pin) == hash) {
    if (_fails != 0 || _lockedUntil != null) {
      _fails = 0;
      _lockedUntil = null;
      if (_owner case final uid?) {
        _write(_kFails(uid), null);
        _write(_kLockedUntil(uid), null);
      }
    }
    return PinCheck.ok;
  }
  _fails++;
  if (_owner case final uid?) _write(_kFails(uid), '$_fails');
  if (_fails >= pinMaxAttempts) {
    // 30 ثانية، وبعدها كل غلطة بتضاعف المدة (60، 120…) لحد 15 دقيقة
    final extra = _fails - pinMaxAttempts;
    final secs = pinFirstLock.inSeconds * (1 << (extra > 10 ? 10 : extra));
    final lock = Duration(seconds: secs > pinMaxLock.inSeconds ? pinMaxLock.inSeconds : secs);
    _lockedUntil = DateTime.now().add(lock);
    if (_owner case final uid?) _write(_kLockedUntil(uid), '${_lockedUntil!.millisecondsSinceEpoch}');
    return PinCheck.locked;
  }
  return PinCheck.wrong;
}

/// كم محاولة باقية قبل الوقف
int get pinAttemptsLeft => (pinMaxAttempts - _fails).clamp(0, pinMaxAttempts);

/// الخروج من الحساب / تبديله: بالذاكرة بس. المحفوظ على الجهاز بيضل للحساب،
/// وبيرجع بـ [loadGuardianPin] لما يدخل نفس الحساب (ما بينطلب رمز جديد).
void forgetGuardianPinInMemory() {
  _hash = null;
  _fails = 0;
  _lockedUntil = null;
  _owner = null;
}

/// حذف الحساب: بنمسح رمزه وحالة الوقف من الجهاز (الـ salt بيضل للجهاز)
void clearGuardianPin() {
  final uid = _owner;
  _hash = null;
  _fails = 0;
  _lockedUntil = null;
  if (uid == null) return;
  _write(_kHash(uid), null);
  _write(_kFails(uid), null);
  _write(_kLockedUntil(uid), null);
}
