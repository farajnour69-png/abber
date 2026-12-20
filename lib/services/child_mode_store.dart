import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../screens/child_mode_setup_screens.dart' show ChildModeSetupMap, childModeSetup, faceLoginAnyChild;
import '../screens/child_switcher_sheet.dart' show demoChildren;

// ===================================================================
// «الأطفال اللي جهّزنالهم وضع الطفل» على الجهاز (shared_preferences)
//   المفتاح: child_mode_setup_{uid}  ←  {childId: الوجه مسجّل؟}
// - مربوط بـ uid ولي الأمر، فحساب تاني على نفس الجوال ما بيشوف قائمته.
// - بالمعرّف (مش الاسم)، فتغيير اسم الطفل ما بيضيّعه.
// - بصمة الوجه بتنعمل مرة وحدة: الخروج ما بيمسح القائمة (بترجع لما يدخل نفس
//   الحساب، فالطفل بيدخل بوجهه عطول). بتنمسح بس مع حذف الحساب، والطفل اللي
//   بينحذف بينشال منها.
// الديمو والاختبارات: بالذاكرة بس.
// ===================================================================

String _key(String uid) => 'child_mode_setup_$uid';

/// «الدخول بالوجه لأي طفل من العائلة» لنفس الحساب
String _anyKey(String uid) => 'child_mode_face_any_$uid';

String? _uid;
bool _scheduled = false;

/// بعد ما تتحمّل أطفال الحساب: بنقرأ القائمة وبنبلّش نحفظ كل تغيير
Future<void> startChildModeStore(String uid) async {
  _uid = uid;
  try {
    final prefs = await SharedPreferences.getInstance();
    if (_uid != uid) return;
    final raw = prefs.getString(_key(uid));
    final byId = raw == null ? const <String, dynamic>{} : (jsonDecode(raw) as Map).cast<String, dynamic>();
    childModeSetup.replaceSilently({
      for (final c in demoChildren)
        if (c.id.isNotEmpty && byId[c.id] is bool) c.name: byId[c.id] as bool,
    });
    faceLoginAnyChild = prefs.getBool(_anyKey(uid)) ?? true;
  } catch (_) {
    // ما في تخزين: بنضل بالذاكرة
  }
  if (_uid == uid) ChildModeSetupMap.onChildModeSetupChanged = _schedule;
}

/// الحفظ بعد ما يخلص التغيير الحالي (مثلاً تغيير الاسم: الطفل بالقائمة بيتحدّث بعدها)
void _schedule() {
  if (_scheduled) return;
  _scheduled = true;
  scheduleMicrotask(() {
    _scheduled = false;
    _save();
  });
}

Future<void> _save() async {
  final uid = _uid;
  if (uid == null) return;
  // الاسم ← المعرّف. طفل انحذف (مش بالقائمة) بينشال لحاله
  final byId = <String, bool>{
    for (final c in demoChildren)
      if (c.id.isNotEmpty && childModeSetup[c.name] != null) c.id: childModeSetup[c.name]!,
  };
  try {
    final prefs = await SharedPreferences.getInstance();
    if (byId.isEmpty) {
      await prefs.remove(_key(uid));
    } else {
      await prefs.setString(_key(uid), jsonEncode(byId));
    }
    await prefs.setBool(_anyKey(uid), faceLoginAnyChild);
  } catch (_) {
    // ما في تخزين
  }
}

/// تبديل الحساب / الخروج: بنوقف الحفظ (القائمة المحفوظة بتضل على الجهاز للحساب)
void stopChildModeStore() {
  _uid = null;
  ChildModeSetupMap.onChildModeSetupChanged = null;
}

/// حذف الحساب: بنمسح قائمته من الجهاز
Future<void> clearChildModeStore() async {
  final uid = _uid;
  stopChildModeStore();
  if (uid == null) return;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(uid));
    await prefs.remove(_anyKey(uid));
  } catch (_) {
    // ما في تخزين
  }
  faceLoginAnyChild = true;
}
