import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/child_progress.dart';
import '../screens/child_switcher_sheet.dart';

// ===================================================================
// المرحلة 1: تقدّم الطفل وتسجيل المشاعر على Firestore
//   users/{uid}/children/{childId}/data/progress
// (النقاط، الحروف، المراجعات، الأوسمة، الأيام النشطة، وتسجيلات المشاعر)
//
// - بعد تحميل الأطفال: بنقرأ تقدّم كل طفل (أو بيبلّش من الصفر).
// - كل تغيير (progressChanged) ← بعد ثانيتين بنكتب بس الأطفال اللي تغيّروا.
// - Firestore بيحفظ نسخة على الجهاز: بدون إنترنت بيشتغل وبيتزامن لما يرجع.
// الحسابات التجريبية والاختبارات ما بتمر من هون.
// ===================================================================

ProgressSync? progressSync;

class ProgressSync {
  ProgressSync._(this.uid);

  final String uid;
  Timer? _debounce;

  /// آخر نسخة انكتبت لكل طفل (بالمعرّف) — عشان ما نكتب إشي ما تغيّر
  final _written = <String, String>{};
  bool _loading = false;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String childId) =>
      _db.collection('users').doc(uid).collection('children').doc(childId).collection('data').doc('progress');

  static Future<void> start(String uid) async {
    stop();
    final s = ProgressSync._(uid);
    progressSync = s;
    await s._load();
    progressChanged.addListener(s._onChanged);
  }

  static void stop() {
    final s = progressSync;
    if (s == null) return;
    progressChanged.removeListener(s._onChanged);
    s._debounce?.cancel();
    progressSync = null;
  }

  Future<void> _load() async {
    _loading = true;
    try {
      for (final c in List.of(demoChildren)) {
        if (c.id.isEmpty) continue;
        try {
          final snap = await _doc(c.id).get();
          final d = snap.data();
          if (d == null) continue;
          final p = progressFromMap(c.name, d);
          _written[c.id] = jsonEncode(progressToMap(p));
          putProgress(c.name, p);
        } on FirebaseException {
          // بدون إنترنت ولا نسخة محفوظة: بيبلّش من الصفر وبيتزامن بعدين
        }
      }
    } finally {
      _loading = false;
    }
  }

  void _onChanged() {
    if (_loading) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), _flush);
  }

  /// بيكتب تقدّم الأطفال اللي تغيّروا
  Future<void> _flush() async {
    final byName = {for (final c in demoChildren) c.name: c};
    for (final MapEntry(key: name, value: p) in loadedProgress.entries) {
      final child = byName[name];
      if (child == null || child.id.isEmpty) continue;
      final map = progressToMap(p);
      final json = jsonEncode(map);
      if (_written[child.id] == json) continue;
      _written[child.id] = json;
      try {
        await _doc(child.id).set({...map, 'updatedAt': FieldValue.serverTimestamp()});
      } on FirebaseException {
        _written.remove(child.id); // نعيد المحاولة بالتغيير الجاي
      }
    }
  }
}
