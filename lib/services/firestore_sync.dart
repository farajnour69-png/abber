import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../models/child_progress.dart' show progressFromMap;
import '../models/payout_methods.dart';
import '../models/therapist.dart';
import '../models/therapist_workspace.dart';
import '../screens/child_switcher_sheet.dart';
import '../screens/link_therapist_screens.dart';
import '../screens/therapist/therapist_earnings.dart' show therapistLedger;
import '../models/notifications.dart' show NoticeKind, notify;
import '../models/care_plan_data.dart'
    show PaymentRecord, applyRemotePayments, applyRemotePlan, bookSession, setPlanEnds;
import '../models/therapist_subscription.dart'
    show
        TherapistSubscription,
        applyPlatformConfig,
        applyRemoteBilling,
        invoiceRejection,
        onSubscriptionPaymentSent,
        resetPlatformConfig;
import '../screens/therapist/therapist_subscription_screen.dart' show invoiceOf;
import '../models/protection_request.dart';
import '../screens/session_screens.dart' show onSessionRated;
import 'admin_data.dart';
import 'photo_storage.dart';
import 'children_store.dart' show reportSyncError;
import '../screens/care_plan_screens.dart' show currentChildFor;
import 'auth_service.dart';
import 'care_sync.dart';
import 'inbox.dart';
import 'video_notes.dart' show setVideoNoteAccess;
import '../models/helper_chat.dart' show onTherapistActivitiesChanged, applyRemoteTherapistActivities;

// ===================================================================
// مزامنة الحجز والدفع بين جوال ولي الأمر وجوال الأخصائي (Firestore + Storage)
//
// therapists/{uid}                 الملف العام (بيقرأه أي حساب داخل، بيكتبه صاحبه)
// therapists/{uid}/private/payout  طرق الاستلام (صاحبه بس)
// bookings/{guardianUid_childId}   الحجز المشترك بين الطرفين
//   PENDING ← APPROVED (مع payee) / DECLINED ← WAITING_CONFIRM (إيصال) ← PAID
//   CANCELLED (ولي الأمر لغى)
// bookings/{id}/receipts/{rid}     صور الإيصالات مصغّرة (الطرفين بس)
// الخطة المجانية (Spark): بلا Storage ولا Cloud Functions.
//
// الحسابات التجريبية والاختبارات ما بتمر من هون أبدًا.
// ===================================================================

FirebaseFirestore get _db => FirebaseFirestore.instance;

const _status = {
  LinkStatus.pending: 'PENDING',
  LinkStatus.declined: 'DECLINED',
  LinkStatus.accepted: 'APPROVED',
  LinkStatus.paymentReview: 'WAITING_CONFIRM',
  LinkStatus.linked: 'PAID',
};

LinkStatus? _statusFrom(String? s) => switch (s) {
      'PENDING' => LinkStatus.pending,
      'DECLINED' => LinkStatus.declined,
      'APPROVED' => LinkStatus.accepted,
      'WAITING_CONFIRM' => LinkStatus.paymentReview,
      'PAID' => LinkStatus.linked,
      _ => null,
    };

PayMethod? _methodFrom(String? s) => PayMethod.values.where((m) => m.name == s).firstOrNull;

Timestamp? _ts(DateTime? d) => d == null ? null : Timestamp.fromDate(d);
DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;

/// الجلسة الحالية (ولي أمر أو أخصائي). null = ديمو / مش داخل
BookingSync? bookingSync;

class BookingSync {
  BookingSync._(this.uid, {required this.isTherapist, this.therapist, this.guardianName = ''});

  final String uid;
  final bool isTherapist;
  final Therapist? therapist;
  final String guardianName;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  /// عم نطبّق تغيير جاي من السيرفر (ما بنرجّع نكتبه)
  bool _applying = false;

  CollectionReference<Map<String, dynamic>> get _bookings => _db.collection('bookings');

  String bookingIdFor(LinkRequest r) => r.id.isNotEmpty ? r.id : '${uid}_${r.child.id}';

  // ===== البداية والنهاية =====

  /// ولي الأمر: بيسمع على حجوزات أطفاله، وبيحمّل الأخصائيين المنشورين
  static Future<void> startGuardian(String uid, {String? guardianName}) async {
    await stopSync();
    try {
      guardianName ??= AuthService.current.currentUser?.name;
    } catch (_) {
      // ما في خدمة دخول مجهّزة
    }
    final s = BookingSync._(uid, isTherapist: false, guardianName: guardianName ?? '');
    bookingSync = s;
    s._hook();
    s._watchConfig();
    CareSync.start(isTherapist: false);
    await loadPublishedTherapists();
    s._listen(s._bookings.where('guardianUid', isEqualTo: uid));
    // الإشعارات الواصلة بتنضاف كمان لشاشة إشعارات ولي الأمر
    onInboxNotice = (type, title, body) => notify(
        switch (type) {
          NoticeType.report => NoticeKind.report,
          NoticeType.session => NoticeKind.session,
          NoticeType.paymentConfirmed || NoticeType.paymentMissing => NoticeKind.plan,
          _ => NoticeKind.link,
        },
        title,
        body);
    Inbox.start(uid).ignore();
  }

  /// الأخصائي: بيسمع على الحجوزات اللي إله، وبيحمّل طرق استلامه
  static Future<void> startTherapist(Therapist t) async {
    if (t.uid.isEmpty) return;
    await stopSync();
    final s = BookingSync._(t.uid, isTherapist: true, therapist: t);
    bookingSync = s;
    // الحساب الحقيقي ببلّش بلا أطفال/دفعات تجريبية
    therapistChildren.value = const [];
    attentionFlags.value = const [];
    therapistLedger.value = const [];
    s._hook();
    CareSync.start(isTherapist: true);
    therapistPublisher = (x) => x.uid.isEmpty ? null : publishTherapist(x).ignore();
    onPayoutsSaved = (x, m) => x.uid.isEmpty
        ? null
        : _db.collection('therapists').doc(x.uid).collection('private').doc('payout').set(payoutsToMap(m)).ignore();
    final private = _db.collection('therapists').doc(t.uid).collection('private');
    try {
      final p = await private.doc('payout').get();
      if (p.exists) applyRemotePayouts(t, payoutsFromMap(p.data()));
      // التنبيهات اللي راجعها (بتضل مراجَعة لو فتح التطبيق من جديد)
      final f = await private.doc('flags').get();
      reviewedFlagKeys.addAll([for (final k in (f.data()?['reviewed'] as List? ?? const [])) '$k']);
      // مساحة العمل: أهداف الجلسات، ملاحظاته الخاصة، لوحة الإشارات
      applyWorkspace((await private.doc('workspace').get()).data());
    } on FirebaseException {
      // بدون إنترنت: بيبلّش فاضي (بلا أهداف تجريبية)
      applyWorkspace(null);
    }
    Timer? saveWorkspace;
    onWorkspaceChanged = () {
      saveWorkspace?.cancel();
      saveWorkspace = Timer(const Duration(seconds: 2), () {
        if (bookingSync != s) return;
        private.doc('workspace').set(workspaceToMap()).catchError((_) {});
      });
    };
    onFlagReviewed = (key) =>
        private.doc('flags').set({'reviewed': FieldValue.arrayUnion([key])}, SetOptions(merge: true)).ignore();
    s._listen(s._bookings.where('therapistUid', isEqualTo: t.uid));
    s._watchConfig();
    s._startBilling(t).ignore();
    s._startProtection(t);
    // إشعارات الأخصائي (شاشته بتنبني من الحجوزات نفسها، فهون بس إشعار على الجوال)
    onInboxNotice = null;
    Inbox.start(t.uid).ignore();
  }

  static Future<void> stopSync() async {
    await bookingSync?._sub?.cancel();
    final s = bookingSync;
    if (s != null) {
      for (final x in [...s._progressSubs.values, ...s._paymentSubs.values]) {
        await x.cancel();
      }
      s._progressSubs.clear();
      s._paymentSubs.clear();
      for (final x in s._billingSubs) {
        await x.cancel();
      }
      s._billingSubs.clear();
    }
    onSubscriptionPaymentSent = null;
    resetPlatformConfig();
    onProtectionSent = null;
    onProtectionCancelled = null;
    if (bookingSync != null) {
      Inbox.stop();
      cancelInboxWorker().ignore();
    }
    bookingSync = null;
    onInboxNotice = null;
    CareSync.stop();
    onLinkRequestSaved = null;
    onLinkRequestCancelled = null;
    onRenewalSaved = null;
    onRenewalConfirmed = null;
    onSessionRated = null;
    onTherapistNoteSent = null;
    onTherapistActivitiesChanged = null;
    onFlagReviewed = null;
    onWorkspaceChanged = null;
    reviewedFlagKeys.clear();
    therapistPublisher = null;
    onPayoutsSaved = null;
  }

  void _hook() {
    onLinkRequestSaved = (before, after) {
      if (!_applying) _push(before, after).ignore();
    };
    onLinkRequestCancelled = (r) {
      if (_applying || isTherapist) return;
      _bookings.doc(bookingIdFor(r)).set({'status': 'CANCELLED'}, SetOptions(merge: true)).ignore();
    };
    onRenewalSaved = (name, p) {
      if (!_applying) _pushRenewal(name, p).ignore();
    };
    onRenewalConfirmed = (name, paid) {
      if (!_applying) _pushRenewalConfirmed(name, paid).ignore();
    };
    // ملاحظة سريعة من الأخصائي لولي الأمر (Therapist 13.1)
    onTherapistNoteSent = (name, note) {
      if (!isTherapist || _applying) return;
      final link = linkRequests.value[name];
      if (link == null) return;
      final ref = _bookings.doc(bookingIdFor(link));
      () async {
        try {
          await ref.set({
            'therapistNote': {'text': note.text, 'at': FieldValue.serverTimestamp()},
          }, SetOptions(merge: true));
          await Inbox.send(
            toUid: ref.id.split('_').first,
            bookingId: ref.id,
            type: NoticeType.message,
            title: 'ملاحظة من ${note.therapist}',
            body: note.text,
          );
        } on FirebaseException {
          // بيتزامن لما يرجع الاتصال
        }
      }();
    };
    // أنشطة خاصة بيفتحها الأخصائي للطفل (لوّن الأشكال…)
    onTherapistActivitiesChanged = (name, ids) {
      if (!isTherapist || _applying) return;
      final link = linkRequests.value[name];
      if (link == null) return;
      _bookings
          .doc(bookingIdFor(link))
          .set({'therapistActivities': ids.toList()..sort()}, SetOptions(merge: true))
          .catchError((Object e) => debugPrint('[activities] push failed: $e'))
          .ignore();
    };
    // تقييم الجلسة ← تقييم العائلة للأخصائي (واحد لكل حجز، بيتعدّل)
    onSessionRated = (b, stars) {
      if (isTherapist) return;
      final link = linkRequests.value[b.childName];
      if (link == null || b.therapist.uid.isEmpty) return;
      ReviewsData.submit(
        therapistUid: b.therapist.uid,
        bookingId: bookingIdFor(link),
        by: uid,
        stars: stars,
        name: shortReviewerName(guardianName),
      ).catchError((_) {});
    };
  }

  // ===== من السيرفر للتطبيق =====

  void _listen(Query<Map<String, dynamic>> q) {
    _sub = q.snapshots().listen((snap) {
      for (final ch in snap.docChanges) {
        final d = ch.doc.data();
        if (d == null) continue;
        _apply(ch.doc.id, d);
      }
    }, onError: (_) {});
  }

  void _apply(String id, Map<String, dynamic> d) {
    final status = _statusFrom(d['status'] as String?);
    final childMap = (d['child'] as Map?)?.cast<String, dynamic>() ?? const {};
    final childId = childMap['id'] as String? ?? '';
    // ولي الأمر: الطفل من أطفاله (بنفس المعرّف)، الأخصائي: من نسخة الحجز
    final child = isTherapist
        ? ChildProfile.fromMap(childId, childMap)
        : demoChildren.where((c) => c.id == childId).firstOrNull ?? ChildProfile.fromMap(childId, childMap);
    final local = linkRequests.value[child.name];
    if (status == null) {
      // CANCELLED
      if (local != null) {
        _applying = true;
        try {
          forgetChildLink(child.name);
        } finally {
          _applying = false;
        }
      }
      return;
    }
    final tMap = (d['therapist'] as Map?)?.cast<String, dynamic>() ?? const {};
    final tUid = d['therapistUid'] as String? ?? '';
    final t = therapist ??
        demoTherapists.where((x) => x.uid == tUid).firstOrNull ??
        Therapist.fromPublicMap(tUid, tMap);
    final payee = (d['payee'] as Map?)?.cast<String, dynamic>();
    if (!isTherapist && payee != null) applyRemotePayouts(t, payoutsFromMap(payee));

    final remote = LinkRequest(
      id: id,
      child: child,
      therapist: t,
      sentAt: _date(d['sentAt']) ?? DateTime.now(),
      shareReports: d['shareReports'] as bool? ?? true,
      allowMessaging: d['allowMessaging'] as bool? ?? true,
      allowVideoNotes: d['allowVideoNotes'] as bool? ?? false,
      // PAID بنطبّقه بخطوة التأكيد تحت (تفعيل الخطة والجلسة الأولى)
      status: status == LinkStatus.linked ? LinkStatus.paymentReview : status,
      respondedAt: _date(d['respondedAt']),
      firstSession: _date(d['firstSession']),
      note: d['note'] as String? ?? '',
      remind: d['remind'] as bool? ?? true,
      payMethod: _methodFrom(d['payMethod'] as String?),
      paidAt: _date(d['paidAt']),
      singleSession: d['singleSession'] as bool? ?? false,
      inPerson: d['firstMode'] == 'inPerson',
      receipt: d['receiptPath'] as String?,
      missingAt: _date(d['missingAt']),
    );

    // مدفوع: الشات والجلسات والتقارير بينفتحوا (المرحلة 2)
    if (status == LinkStatus.linked) {
      CareSync.current?.watch(id, child, t, shareReports: d['shareReports'] as bool? ?? true);
    }
    // ملاحظة الأخصائي لولي الأمر
    final note = (d['therapistNote'] as Map?)?.cast<String, dynamic>();
    if (note != null && note['text'] is String) {
      applyRemoteTherapistNote(
          child.name, (text: note['text'] as String, therapist: t.name, at: _date(note['at']) ?? DateTime.now()));
    }
    // الأنشطة الخاصة اللي فتحها الأخصائي (بتظهر للطفل بـ«هيا نلعب»)
    final acts = d['therapistActivities'];
    applyRemoteTherapistActivities(child.name, {if (status == LinkStatus.linked && acts is List) ...acts.whereType<String>()});
    // سجل المدفوعات للطرفين (بعد ما يتأكد الدفع)
    if (status == LinkStatus.linked) _watchPayments(id, child.name, t);
    // الأخصائي: تقدّم الطفل ومشاعره الحقيقية (بس إذا ولي الأمر سامح بمشاركة التقارير)
    if (isTherapist) {
      _watchProgress(id, child.name, d['guardianUid'] as String? ?? '', childId,
          girl: child.gender == 'بنت', on: status == LinkStatus.linked && (d['shareReports'] as bool? ?? true));
    }
    if (status == LinkStatus.linked && local?.status == LinkStatus.linked) {
      // الأذونات ممكن تتغيّر بعد الربط (ولي الأمر من «الخصوصية والأمان») ← بتوصل للطرف التاني
      if (local!.shareReports != remote.shareReports ||
          local.allowMessaging != remote.allowMessaging ||
          local.allowVideoNotes != remote.allowVideoNotes) {
        _applying = true;
        try {
          linkRequests.value = {
            ...linkRequests.value,
            child.name: local.copyWith(
                shareReports: remote.shareReports,
                allowMessaging: remote.allowMessaging,
                allowVideoNotes: remote.allowVideoNotes),
          };
        } finally {
          _applying = false;
        }
      }
      _applyRenewal(child.name, d); // الحجز مطبّق، بس التجديد ممكن يتغيّر
      return;
    }

    _applying = true;
    try {
      linkRequests.value = {...linkRequests.value, child.name: remote};
      if (isTherapist && status != LinkStatus.pending && status != LinkStatus.declined) {
        _ensureTherapistChild(remote, d['guardianName'] as String? ?? '');
      }
      if (status == LinkStatus.linked) {
        final confirmed = _date(d['confirmedAt']);
        if (local?.status == LinkStatus.paymentReview) {
          // الأخصائي أكّد هلأ (كنا بانتظاره) ← نفس مسار التأكيد على الجهاز (الخطة، أول جلسة، الدفعة)
          confirmPaymentReceived(child.name);
        } else {
          // مدفوع من قبل (فتح التطبيق من جديد): بلا إشعارات ولا حجز الجلسة الأولى مرة تانية
          restorePaidLink(remote, confirmedAt: confirmed);
          if (!isTherapist) _bookFirstIfMissing(id, remote).ignore();
          if (isTherapist) {
            final ends = confirmed == null ? null : DateTime(confirmed.year, confirmed.month + 1, confirmed.day);
            if (ends != null) _setTherapistPlanUntil(child.name, ends);
          }
        }
        // الخطة بتبلّش من يوم التأكيد (مش من يوم فتح التطبيق)
        if (confirmed != null && !(d['singleSession'] as bool? ?? false)) applyRemotePlan(child.name, t, confirmed);
      }
    } finally {
      _applying = false;
    }
    if (status == LinkStatus.linked) _applyRenewal(child.name, d);
  }

  /// إعدادات المنصّة من لوحة الإدارة (config/app): النسبة، الفترة المجانية، حدود الأسعار
  void _watchConfig() {
    _billingSubs.add(ConfigData.watch().listen(
      (c) => applyPlatformConfig(
        commission: c.commission,
        trialMonths: c.freeTrialMonths,
        priceMin: c.sessionPriceMinUsd,
        priceMax: c.sessionPriceMaxUsd,
      ),
      onError: (_) {},
    ));
  }

  // ===== اشتراك الأخصائي وفواتيره (therapist_billing + therapist_invoices) =====

  TherapistBilling? _billing;
  List<TherapistInvoice> _invoices = const [];
  final _billingSubs = <StreamSubscription<Object?>>[];

  Future<void> _startBilling(Therapist t) async {
    onSubscriptionPaymentSent = (x, sub, receipt) => _sendInvoice(x, sub, receipt).ignore();
    try {
      _billing = await BillingData.ensureBilling(t.uid);
      _applyBilling(t);
    } on FirebaseException {
      // بدون إنترنت: بنكمّل على اللي بالذاكرة
    }
    if (bookingSync != this) return;
    _billingSubs
      ..add(BillingData.watchBilling(t.uid).listen((b) {
        _billing = b ?? _billing;
        _applyBilling(t);
      }, onError: (_) {}))
      ..add(BillingData.watchMyInvoices(t.uid).listen((l) {
        _invoices = l;
        _applyBilling(t);
      }, onError: (_) {}));
  }

  /// الاشتراك = تاريخ الانضمام + لوين مدفوع، وفاتورة الشهر المفتوح إذا قيد المراجعة
  /// (إذا الأدمن رفضها بترجع الفاتورة مفتوحة عشان يعيد الإرسال)
  void _applyBilling(Therapist t) {
    final b = _billing;
    if (b == null) return;
    final base = TherapistSubscription(joinedAt: b.joinedAt, paidUntil: b.paidUntil);
    final open = _invoices.where((i) => i.month == monthKey(base.invoiceMonth)).firstOrNull;
    final review = open?.status == InvoiceStatus.underReview;
    invoiceRejection.value = open?.status == InvoiceStatus.rejected
        ? (open!.note.isEmpty ? 'لم يتطابق الإيصال مع المبلغ المطلوب.' : open.note)
        : null;
    applyRemoteBilling(t,
        joinedAt: b.joinedAt,
        paidUntil: b.paidUntil,
        sentAt: review ? (open!.sentAt ?? DateTime.now()) : null,
        receipt: review ? open!.receiptPath : null);
  }

  Future<void> _sendInvoice(Therapist t, TherapistSubscription sub, String receipt) async {
    final f = File(receipt);
    if (!f.existsSync()) return;
    final inv = invoiceOf(t);
    try {
      await BillingData.submitInvoice(
        uid: t.uid,
        therapistName: t.name,
        month: sub.invoiceMonth,
        amountUsd: inv.due,
        paymentsTotalUsd: inv.income,
        paymentsCount: inv.items.length,
        payMethod: 'jawwalPay',
        receipt: await f.readAsBytes(),
        receiptName: receipt,
      );
    } on FirebaseException {
      // بيتزامن لما يرجع الاتصال (أو الصورة كبيرة)
    }
  }

  // ===== طلبات حماية الطفل (protection_requests) =====

  void _startProtection(Therapist t) {
    onProtectionSent = (r) => _sendProtection(t, r).ignore();
    onProtectionCancelled = (r) {
      final rid = protectionRemoteIds[r.id];
      if (rid != null) ProtectionData.cancel(rid).ignore();
    };
    _billingSubs.add(ProtectionData.watchMine(t.uid).listen((list) {
      applyRemoteProtection([
        for (final p in list)
          (
            p.id,
            ProtectionRequest(
              id: 0,
              child: p.childName,
              reasons: p.reasons,
              details: p.details,
              asks: p.asks,
              urgent: p.urgent,
              sentAt: p.sentAt ?? DateTime.now(),
              slot: p.slot,
              status: switch (p.status) {
                ProtectionState.review => ProtectionStatus.review,
                ProtectionState.approved => ProtectionStatus.approved,
                // مرفوض / مغلق: الطلب انتهى (بيقدر يبعت طلب جديد)
                _ => ProtectionStatus.cancelled,
              },
            ),
          ),
      ]);
    }, onError: (_) {}));
  }

  Future<void> _sendProtection(Therapist t, ProtectionRequest r) async {
    final link = linkRequests.value[r.child];
    if (link == null) return;
    final rid = ProtectionData.newId();
    protectionRemoteIds[r.id] = rid;
    try {
      await ProtectionData.send(
        id: rid,
        therapistUid: t.uid,
        therapistName: t.name,
        bookingId: bookingIdFor(link),
        childName: r.child,
        reasons: r.reasons,
        details: r.details,
        asks: r.asks,
        urgent: r.urgent,
        slot: r.slot,
      );
    } on FirebaseException {
      // بيتزامن لما يرجع الاتصال
    }
  }

  /// مستمعين سجل المدفوعات: الحجز ← المستمع
  final _paymentSubs = <String, StreamSubscription<List<BookingPayment>>>{};

  void _watchPayments(String bookingId, String name, Therapist t) {
    if (_paymentSubs.containsKey(bookingId)) return;
    _paymentSubs[bookingId] = PaymentsData.watch(bookingId).listen((list) {
      if (list.isEmpty) return; // لسا ما انكتبت (بنضل على اللي بالذاكرة)
      applyRemotePayments(name, [
        for (final p in list)
          PaymentRecord(
            invoice: p.invoice,
            childName: name,
            therapist: t,
            amountUsd: p.amountUsd,
            method: payMethodLabel(_methodFrom(p.payMethod) ?? PayMethod.jawwalPay),
            paidAt: p.confirmedAt ?? p.paidAt ?? DateTime.now(),
            renewal: p.kind == PaymentKind.renewal,
          ),
      ]);
    }, onError: (_) {});
  }

  /// مستمعين تقدّم الأطفال (للأخصائي): الحجز ← المستمع
  final _progressSubs = <String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>{};

  void _watchProgress(String bookingId, String name, String guardianUid, String childId,
      {required bool on, bool girl = false}) {
    if (!on || guardianUid.isEmpty || childId.isEmpty) {
      _progressSubs.remove(bookingId)?.cancel();
      return;
    }
    if (_progressSubs.containsKey(bookingId)) return;
    _progressSubs[bookingId] = _db
        .collection('users')
        .doc(guardianUid)
        .collection('children')
        .doc(childId)
        .collection('data')
        .doc('progress')
        .snapshots()
        .listen((s) {
      final data = s.data();
      if (data == null) return;
      final p = progressFromMap(name, data);
      therapistChildren.value = [
        for (final c in therapistChildren.value) c.name == name ? childWithProgress(c, p) : c,
      ];
      // تنبيهات «يحتاج متابعة» من مشاعره ونشاطه الحقيقيين
      applyChildFlags(name, flagsFromProgress(name, p, girl: girl));
    }, onError: (_) {});
  }

  /// الأخصائي أكّد والجوال كان مسكّر ← أول جلسة ما انحجزت. بنحجزها إذا ما في ولا جلسة
  /// للحجز وموعدها لسا ما فات.
  Future<void> _bookFirstIfMissing(String id, LinkRequest r) async {
    final first = r.firstSession;
    if (first == null || !first.isAfter(DateTime.now())) return;
    try {
      final q = await _bookings.doc(id).collection('sessions').limit(1).get();
      if (q.docs.isNotEmpty || bookingSync != this) return;
      bookSession(currentChildFor(r.child), r.therapist, first,
          note: r.note,
          remind: r.remind,
          singlePaidUsd: r.singleSession ? r.amountUsd : null,
          inPerson: r.inPerson);
    } on FirebaseException {
      // بدون إنترنت: بنحاول بالمرة الجاية
    }
  }

  /// نهاية الخطة لكل طفل حسب الحجز (الأخصائي بيحسب منها التجديد الجاي)
  final _planEnds = <String, DateTime>{};

  /// تجديد الخطة: renewal (دفعة معلّقة) / renewalMissingAt / planEnds (بعد التأكيد)
  void _applyRenewal(String name, Map<String, dynamic> d) {
    final planEnds = _date(d['planEnds']) ??
        switch (_date(d['confirmedAt'])) {
          final c? => DateTime(c.year, c.month + 1, c.day),
          null => null,
        };
    final ren = (d['renewal'] as Map?)?.cast<String, dynamic>();
    _applying = true;
    try {
      if (ren != null) {
        applyRemoteRenewal(
            name,
            RenewalPayment(
              method: _methodFrom(ren['payMethod'] as String?) ?? PayMethod.jawwalPay,
              at: _date(ren['paidAt']) ?? DateTime.now(),
              receipt: ren['receiptPath'] as String?,
              missingAt: _date(d['renewalMissingAt']),
            ));
      } else if (!isTherapist && renewalPayments.value.containsKey(name) && d['planEnds'] != null) {
        // الأخصائي أكّد دفعة التجديد ← نفس مسار التأكيد على الجهاز (الدفعة + تجديد الخطة)
        confirmRenewalPayment(name);
      } else {
        applyRemoteRenewal(name, null);
      }
      if (planEnds != null) {
        _planEnds[name] = planEnds;
        if (isTherapist) {
          _setTherapistPlanUntil(name, planEnds);
        } else if (d['planEnds'] != null) {
          setPlanEnds(name, planEnds);
        }
      }
    } finally {
      _applying = false;
    }
  }

  void _setTherapistPlanUntil(String name, DateTime ends) {
    therapistChildren.value = [
      for (final c in therapistChildren.value) c.name == name ? c.withPlanUntil(ends) : c,
    ];
  }

  /// ولي الأمر أرسل/أعاد إيصال التجديد، أو الأخصائي قال «لم تصلني»
  Future<void> _pushRenewal(String name, RenewalPayment p) async {
    final r = linkRequests.value[name];
    if (r == null) return;
    final ref = _bookings.doc(bookingIdFor(r));
    try {
      if (isTherapist) {
        if (p.missingAt == null) return;
        await ref.set({'renewalMissingAt': _ts(p.missingAt)}, SetOptions(merge: true));
        await Inbox.send(
          toUid: ref.id.split('_').first,
          bookingId: ref.id,
          type: NoticeType.paymentMissing,
          title: 'لم ${r.therapist.g('يؤكد', 'تؤكد')} ${r.therapist.name} وصول دفعة التجديد',
          body: 'تأكد من الرقم والمبلغ، ثم أعد إرسال الإيصال.',
        );
        return;
      }
      final receipt = await _upload(ref.id, p.receipt);
      await ref.set({
        'renewal': {
          'payMethod': p.method.name,
          'paidAt': _ts(p.at),
          'receiptPath': ?receipt,
        },
        'renewalMissingAt': null,
      }, SetOptions(merge: true));
      await Inbox.send(
        toUid: r.therapist.uid,
        bookingId: ref.id,
        type: NoticeType.paymentSent,
        title: 'دفعة تجديد بانتظار تأكيدك',
        body: '${guardianName.isEmpty ? 'وليّ الأمر' : guardianName} أرسل \$${r.therapist.carePlan.priceUsd} · تجديد خطة ${r.child.firstName}',
      );
    } on FirebaseException {
      // بدون إنترنت: Firestore بيبعتها لما يرجع الاتصال
    }
  }

  /// الأخصائي أكّد دفعة التجديد ← الخطة بتتمدّد شهر من نهايتها (أو من اليوم إذا خلصت)
  Future<void> _pushRenewalConfirmed(String name, RenewalPayment paid) async {
    final r = linkRequests.value[name];
    if (!isTherapist || r == null) return;
    final now = DateTime.now();
    final cur = _planEnds[name];
    final base = cur != null && cur.isAfter(now) ? cur : DateTime(now.year, now.month, now.day);
    final ends = DateTime(base.year, base.month + 1, base.day);
    _planEnds[name] = ends;
    // بعد ما يخلّص onPaymentWebhook تحديثه (اللي ما بيعرف نهاية الخطة عند الأخصائي)
    scheduleMicrotask(() => _setTherapistPlanUntil(name, ends));
    final ref = _bookings.doc(bookingIdFor(r));
    try {
      await ref.set({
        'renewal': FieldValue.delete(),
        'renewalMissingAt': null,
        'planEnds': Timestamp.fromDate(ends),
      }, SetOptions(merge: true));
      await PaymentsData.record(
        ref.id,
        id: 'r${ends.year}${ends.month.toString().padLeft(2, '0')}${ends.day.toString().padLeft(2, '0')}',
        kind: PaymentKind.renewal,
        amountUsd: r.therapist.carePlan.priceUsd,
        payMethod: paid.method.name,
        invoice: paid.invoice,
        paidAt: paid.at,
        receiptPath: paid.receipt != null && isRemoteReceipt(paid.receipt!) ? paid.receipt : null,
      );
      await Inbox.send(
        toUid: ref.id.split('_').first,
        bookingId: ref.id,
        type: NoticeType.paymentConfirmed,
        title: 'تم تجديد الخطة',
        body: '${r.therapist.g('أكّد', 'أكّدت')} ${r.therapist.name} استلام دفعة التجديد. خطة ${r.child.firstName} فعّالة حتى ${ends.day}/${ends.month}.',
      );
    } on FirebaseException {
      // بيتزامن لما يرجع الاتصال
    }
  }

  void _ensureTherapistChild(LinkRequest r, String guardian) {
    if (therapistChildren.value.any((c) => c.name == r.child.name)) return;
    therapistChildren.value = [
      ...therapistChildren.value,
      TherapistChild(
        name: r.child.name,
        age: r.child.age,
        level: r.child.level ?? 'مبتدئ',
        guardian: guardian,
        lastActive: 'تم الربط للتو',
      ),
    ];
  }

  // ===== من التطبيق للسيرفر =====

  Future<void> _push(LinkRequest? before, LinkRequest r) async {
    final status = _status[r.status];
    if (status == null) return;
    final ref = _bookings.doc(bookingIdFor(r));
    try {
      if (isTherapist) {
        // الأخصائي بيكتب ردّه بس (القواعد بتمنع غيره)
        final m = <String, dynamic>{'status': status};
        if (r.status == LinkStatus.accepted && before?.status == LinkStatus.pending) {
          m['respondedAt'] = _ts(r.respondedAt ?? DateTime.now());
          m['payee'] = payoutsToMap(payoutsOf(r.therapist));
        } else if (r.status == LinkStatus.declined) {
          m['respondedAt'] = _ts(r.respondedAt ?? DateTime.now());
        } else if (r.status == LinkStatus.linked) {
          m['confirmedAt'] = FieldValue.serverTimestamp();
        } else if (r.status == LinkStatus.paymentReview) {
          if (r.missingAt == null) return; // ما في تغيير من طرفه
          m['missingAt'] = _ts(r.missingAt);
        }
        await ref.set(m, SetOptions(merge: true));
        if (r.status == LinkStatus.linked) {
          // سجل المدفوعات: الأخصائي هو اللي أكّد، فهو اللي بيسجّل الدفعة
          await PaymentsData.record(
            ref.id,
            id: 'first',
            kind: r.singleSession ? PaymentKind.single : PaymentKind.plan,
            amountUsd: r.amountUsd,
            payMethod: (r.payMethod ?? PayMethod.jawwalPay).name,
            invoice: r.invoice,
            paidAt: r.paidAt,
            receiptPath: r.receipt != null && isRemoteReceipt(r.receipt!) ? r.receipt : null,
          );
        }
        // إشعار لولي الأمر (معرّف الحجز = guardianUid_childId)
        final guardian = ref.id.split('_').first;
        final kid = r.child.firstName;
        final t = r.therapist;
        final (type, title, body) = switch (r.status) {
          LinkStatus.accepted => (
              NoticeType.bookingApproved,
              '${t.g('وافق', 'وافقت')} ${t.name} على الموعد',
              'ادفع خلال 24 ساعة لتأكيد أول جلسة لـ$kid.'
            ),
          LinkStatus.declined => (
              NoticeType.bookingDeclined,
              'لم يتم تأكيد الحجز',
              '${t.name} غير ${t.g('متاح', 'متاحة')} في هذا الموعد. اختر موعدًا آخر.'
            ),
          LinkStatus.linked => (
              NoticeType.paymentConfirmed,
              'تم تأكيد الدفعة',
              '${t.g('أكّد', 'أكّدت')} ${t.name} استلام دفعتك، وتأكد حجز $kid.'
            ),
          _ => (
              NoticeType.paymentMissing,
              'لم ${t.g('يؤكد', 'تؤكد')} ${t.name} وصول الدفعة',
              'تأكد من الرقم والمبلغ، ثم أعد إرسال الإيصال.'
            ),
        };
        await Inbox.send(toUid: guardian, bookingId: ref.id, type: type, title: title, body: body);
        return;
      }
      // ولي الأمر
      if (before == null || r.status == LinkStatus.pending) {
        await ref.set({
          'guardianUid': uid,
          'guardianName': guardianName,
          'therapistUid': r.therapist.uid,
          'therapist': r.therapist.toPublicMap(),
          'child': r.child.toMap(),
          'status': 'PENDING',
          'sentAt': _ts(r.sentAt),
          'firstSession': _ts(r.firstSession),
          'note': r.note,
          'remind': r.remind,
          'singleSession': r.singleSession,
          // أول جلسة حضورية (بعيادة الأخصائي) ولا فيديو
          'firstMode': r.inPerson ? 'inPerson' : 'video',
          'amountUsd': r.amountUsd,
          'shareReports': r.shareReports,
          'allowMessaging': r.allowMessaging,
        });
        await Inbox.send(
          toUid: r.therapist.uid,
          bookingId: ref.id,
          type: NoticeType.bookingRequest,
          title: 'طلب حجز جديد',
          body: '${guardianName.isEmpty ? 'وليّ أمر' : guardianName} طلب أول جلسة'
              '${r.inPerson ? ' حضورية' : ''} لـ${r.child.firstName}.',
        );
        return;
      }
      if (r.status == LinkStatus.paymentReview) {
        final receipt = await _upload(ref.id, r.receipt);
        await ref.set({
          'status': 'WAITING_CONFIRM',
          'payMethod': r.payMethod?.name,
          'paidAt': _ts(r.paidAt ?? DateTime.now()),
          'receiptPath': ?receipt,
          'missingAt': null,
        }, SetOptions(merge: true));
        await Inbox.send(
          toUid: r.therapist.uid,
          bookingId: ref.id,
          type: NoticeType.paymentSent,
          title: 'دفعة بانتظار تأكيدك',
          body: '${guardianName.isEmpty ? 'وليّ الأمر' : guardianName} أرسل \$${r.amountUsd} · ${r.invoiceItem}',
        );
      } else if (before.shareReports != r.shareReports ||
          before.allowMessaging != r.allowMessaging ||
          before.allowVideoNotes != r.allowVideoNotes) {
        // ملاحظات الفيديو: صلاحية قراءة الفيديوهات على Supabase (ولي الأمر والأخصائي بس).
        // الإطفاء بيمسح الفيديوهات وبيشيل صلاحية الأخصائي قبل ما يتسكّر على Firestore.
        if (before.allowVideoNotes != r.allowVideoNotes) {
          await setVideoNoteAccess(
              bookingId: ref.id, guardianUid: uid, therapistUid: r.therapist.uid, on: r.allowVideoNotes);
        }
        await ref.set({
          'shareReports': r.shareReports,
          'allowMessaging': r.allowMessaging,
          'allowVideoNotes': r.allowVideoNotes,
        }, SetOptions(merge: true));
      }
    } on FirebaseException {
      // بدون إنترنت: Firestore بيحفظها وبيبعتها لما يرجع الاتصال
    }
  }

  /// بيحفظ صورة الإيصال (مصغّرة) جوّا Firestore: bookings/{id}/receipts/{rid}
  /// (الخطة المجانية Spark: بلا Storage). بيرجّع مرجعها "fs:bookings/.../receipts/..."
  Future<String?> _upload(String bookingId, String? path) async {
    if (path == null || isRemoteReceipt(path)) return path;
    final f = File(path);
    if (!f.existsSync()) return null;
    final bytes = await f.readAsBytes();
    if (bytes.length > maxReceiptBytes) {
      throw FirebaseException(plugin: 'abber', code: 'receipt-too-large');
    }
    final ref = _bookings.doc(bookingId).collection('receipts').doc();
    await ref.set({
      'data': base64Encode(bytes),
      'contentType': path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg',
      'by': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return 'fs:${ref.path}';
  }
}

/// أكبر حجم للإيصال (بعد التصغير). Firestore بيقبل لحد 1MB للمستند، والـ base64 بيكبّر الثلث
const maxReceiptBytes = 700 * 1024;

/// الإيصال محفوظ على Firestore (مش ملف على هالجوال)
bool isRemoteReceipt(String path) => path.startsWith('fs:');

final _receiptCache = <String, Uint8List>{};

/// صورة الإيصال من Firestore (للطرفين بس، حسب القواعد)
Future<Uint8List> receiptBytes(String ref) async {
  final cached = _receiptCache[ref];
  if (cached != null) return cached;
  final doc = await _db.doc(ref.substring(3)).get();
  final data = doc.data()?['data'] as String?;
  if (data == null) throw StateError('receipt missing');
  return _receiptCache[ref] = base64Decode(data);
}

/// الأخصائيين المنشورين (ملفهم مكتمل) ← بدل التجريبيين بالبحث
Future<void> loadPublishedTherapists() async {
  try {
    final snap = await _db.collection('therapists').where('published', isEqualTo: true).get();
    final list = [for (final d in snap.docs) Therapist.fromPublicMap(d.id, d.data())];
    demoTherapists
      ..clear()
      ..addAll(list);
  } on FirebaseException {
    // بدون إنترنت: بتضل القائمة فاضية لحد المحاولة الجاية
    demoTherapists.clear();
  }
}

/// نشر ملف الأخصائي (بعد الإعداد وكل تعديل)
Future<void> publishTherapist(Therapist t) async {
  // صورة جديدة من الجهاز ← بترفع لـ Supabase ({uid}/profile.jpg) وبالملف بس المسار
  if (isLocalPhoto(t.photo)) {
    final local = t.photo!;
    final stored = await uploadPhoto(local, profilePhotoPath(t.uid));
    if (stored != null) {
      // بنكتب المسار بنفس النشر (مش مستنيين hook ينشر مرة تانية)
      t = t.copyWith(photo: stored);
      _replaceTherapistInMemory(t, onlyIfPhoto: local);
    } else {
      _retryPhotoLater(t.uid, local);
    }
  }
  final map = t.toPublicMap();
  // لسا ما انرفعت (بدون إنترنت): ما بنمسح الصورة اللي قبلها
  if (isLocalPhoto(t.photo)) {
    map
      ..remove('photo')
      ..remove('photoPath');
  } else if (isStoragePhoto(t.photo)) {
    map['photo'] = null; // الصورة القديمة (data:) بتنشال لما ينرفع غيرها
  }
  await _db.collection('therapists').doc(t.uid).set(map, SetOptions(merge: true));
}

/// بيبدّل نسخة الأخصائي بالذاكرة بلا ما ينشر من جديد. [onlyIfPhoto] = بس إذا
/// صورته لسا هي اللي انرفعت (ما اختار غيرها بالنص)
void _replaceTherapistInMemory(Therapist t, {String? onlyIfPhoto}) {
  final i = demoTherapists.indexWhere((x) => x.uid == t.uid);
  if (i < 0) return;
  if (onlyIfPhoto != null && demoTherapists[i].photo != onlyIfPhoto) return;
  demoTherapists[i] = t;
}

/// الصورة ما انرفعت (مثلاً بدون إنترنت): بنعيد المحاولة كل دقيقة، لحد 10 مرات،
/// طول ما التطبيق مفتوح وما اختار صورة غيرها
final _photoRetries = <String, int>{};

void _retryPhotoLater(String uid, String local) {
  final n = (_photoRetries[uid] ?? 0) + 1;
  if (n == 1) {
    reportSyncError('تعذّر رفع صورتك الشخصية. سنحاول مرة أخرى تلقائيًا، أو اخترها من جديد لاحقًا.');
  }
  if (n > 10) {
    reportSyncError('لم نتمكن من رفع صورتك الشخصية. تأكد من الاتصال واخترها من جديد من ملفك.');
    return;
  }
  _photoRetries[uid] = n;
  Timer(const Duration(minutes: 1), () {
    final current = demoTherapists.where((x) => x.uid == uid).firstOrNull;
    if (current == null || current.photo != local) return;
    publishTherapist(current).catchError((Object e) => debugPrint('[photo] retry publish failed: $e'));
  });
}
