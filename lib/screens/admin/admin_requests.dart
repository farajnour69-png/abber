// الأزرار (bottom) بعد المحتوى بالكود زي ما بتظهر بالشاشة
// ignore_for_file: sort_child_properties_last
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/admin_accounts.dart';
import '../../services/admin_data.dart';
import '../../theme/app_colors.dart';
import 'admin_shell.dart';
import 'admin_ui.dart';

// ===================================================================
// الأدمن 03 – الطلبات (طلبات الانضمام / حماية الطفل)
// 03.1 تفاصيل طلب الانضمام، 03.2 تفاصيل طلب حماية الطفل
// ===================================================================

class AdminRequestsTab extends StatelessWidget {
  const AdminRequestsTab({super.key, required this.ctx});
  final AdminContext ctx;
  @override
  Widget build(BuildContext context) => Column(children: [
        const ATabTitle('الطلبات'),
        Expanded(child: _RequestsView(ctx: ctx, protection: false)),
      ]);
}

class AdminRequestsScreen extends StatelessWidget {
  const AdminRequestsScreen({super.key, required this.ctx, this.protection = false});
  final AdminContext ctx;
  final bool protection;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: aBg,
        appBar: AppBar(
          backgroundColor: aBg,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          title: const Text('الطلبات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: aText)),
          leading: IconButton(
            tooltip: 'رجوع',
            icon: const Icon(Icons.chevron_right_rounded, size: 28, color: aText),
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        body: _RequestsView(ctx: ctx, protection: protection),
      );
}

String appStatusLabel(ApplicationStatus s) => switch (s) {
      ApplicationStatus.received => 'بانتظار المراجعة',
      ApplicationStatus.missingDocuments => 'ناقص وثائق',
      ApplicationStatus.documentsReviewed => 'الوثائق سليمة',
      ApplicationStatus.interview => 'مقابلة',
      ApplicationStatus.approved => 'مقبول',
      ApplicationStatus.rejected => 'مرفوض',
    };

ATone appStatusTone(ApplicationStatus s) => switch (s) {
      ApplicationStatus.received || ApplicationStatus.documentsReviewed || ApplicationStatus.interview => ATone.warning,
      ApplicationStatus.missingDocuments => ATone.error,
      ApplicationStatus.approved => ATone.success,
      ApplicationStatus.rejected => ATone.neutral,
    };

String protStatusLabel(ProtectionState s) => switch (s) {
      ProtectionState.review => 'قيد المراجعة',
      ProtectionState.approved => 'تمت الموافقة',
      ProtectionState.rejected => 'مرفوض',
      ProtectionState.cancelled => 'ألغاه الأخصائي',
      ProtectionState.closed => 'مغلق',
    };

/// كم وثيقة من 3 (الهوية، الشهادة، الرخصة)
int _docs(TherapistApplicationData a) => a.documents.length.clamp(0, 3);

class _RequestsView extends StatefulWidget {
  const _RequestsView({required this.ctx, required this.protection});
  final AdminContext ctx;
  final bool protection;
  @override
  State<_RequestsView> createState() => _RequestsViewState();
}

class _RequestsViewState extends State<_RequestsView> {
  late bool _protection = widget.protection;
  int _filter = 0;

  AdminContext get ctx => widget.ctx;

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final apps = ctx.applications;
    final prot = ctx.protection;
    final openApps = apps.where((a) => a.status != ApplicationStatus.approved && a.status != ApplicationStatus.rejected).length;
    final openProt = prot.where((p) => p.status == ProtectionState.review).length;

    final List<AFilter> filters;
    final List<Widget> cards;
    if (!_protection) {
      final waiting = apps
          .where((a) => const [ApplicationStatus.received, ApplicationStatus.documentsReviewed, ApplicationStatus.interview]
              .contains(a.status))
          .toList();
      final missing = apps.where((a) => a.status == ApplicationStatus.missingDocuments).toList();
      final rejected = apps.where((a) => a.status == ApplicationStatus.rejected).toList();
      final accepted = apps.where((a) => a.status == ApplicationStatus.approved).toList();
      filters = [
        (label: 'الكل', count: apps.length, dot: null),
        (label: 'بانتظار المراجعة', count: waiting.length, dot: AppColors.warning),
        (label: 'ناقص وثائق', count: missing.length, dot: AppColors.error),
        (label: 'مقبول', count: accepted.length, dot: AppColors.success),
        (label: 'مرفوض', count: rejected.length, dot: AppColors.neutral),
      ];
      final shown = [apps, waiting, missing, accepted, rejected][_filter.clamp(0, 4)];
      cards = [for (final a in shown) _applicationCard(a)];
    } else {
      final urgent = prot.where((p) => p.urgent && p.status == ProtectionState.review).toList();
      final review = prot.where((p) => p.status == ProtectionState.review).toList();
      final closed = prot.where((p) => p.status != ProtectionState.review).toList();
      filters = [
        (label: 'الكل', count: prot.length, dot: null),
        (label: 'عاجل', count: urgent.length, dot: AppColors.error),
        (label: 'قيد المراجعة', count: review.length, dot: AppColors.warning),
        (label: 'مغلق', count: closed.length, dot: AppColors.neutral),
      ];
      final shown = [prot, urgent, review, closed][_filter.clamp(0, 3)];
      cards = [for (final p in shown) _protectionCard(p)];
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        ASegments(
          labels: ['طلبات الانضمام ($openApps)', 'حماية الطفل ($openProt)'],
          index: _protection ? 1 : 0,
          onChanged: (i) => setState(() {
            _protection = i == 1;
            _filter = 0;
          }),
        ),
        const SizedBox(height: 16),
        if (_protection) ...[
          const ANote('طلبات حماية الطفل سرّية: ما بيوصل إشي منها لولي الأمر.', tone: ATone.error),
          const SizedBox(height: 16),
        ],
        AFilters(filters: filters, index: _filter, onChanged: (i) => setState(() => _filter = i)),
        const SizedBox(height: 16),
        if (cards.isEmpty) const AStateView.empty('ما في طلبات هون'),
        for (final c in cards) ...[c, const SizedBox(height: 12)],
      ],
    );
  }

  Widget _applicationCard(TherapistApplicationData a) => ACard(
        key: ValueKey('application-${a.uid}'),
        onTap: () => _open(AdminApplicationScreen(ctx: ctx, application: a)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ALetter(a.name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text([a.title, if (a.years.isNotEmpty) '${a.years} خبرة'].where((s) => s.isNotEmpty).join(' · '), style: aSmall),
                const SizedBox(height: 6),
                APill(appStatusLabel(a.status), tone: appStatusTone(a.status)),
              ]),
            ),
            const Icon(Icons.chevron_left_rounded, color: aMuted),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.description_outlined, size: 16, color: aMuted),
            const SizedBox(width: 4),
            Expanded(child: Text('الوثائق ${_docs(a)} من 3', style: aSmall)),
            Text(aDate(a.sentAt), style: aSmall),
          ]),
        ]),
      );

  Widget _protectionCard(ProtectionRequestData p) {
    final b = ctx.dir?.booking(p.bookingId);
    return ACard(
      key: ValueKey('protection-${p.id}'),
      onTap: () => _open(AdminProtectionScreen(ctx: ctx, request: p)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ALetter(p.childName),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.childName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              if (b != null && b.guardianName.isNotEmpty) Text('ولي الأمر: ${b.guardianName}', style: aSmall),
              const SizedBox(height: 6),
              Wrap(spacing: 6, children: [
                if (p.urgent && p.status == ProtectionState.review) const APill('عاجل', tone: ATone.error),
                APill(protStatusLabel(p.status),
                    tone: p.status == ProtectionState.review ? ATone.warning : ATone.neutral),
              ]),
            ]),
          ),
          const Icon(Icons.chevron_left_rounded, color: aMuted),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.person_outline_rounded, size: 16, color: aMuted),
          const SizedBox(width: 4),
          Expanded(child: Text('من ${p.therapistName}', style: aSmall)),
          Text(aWhen(p.sentAt), style: aSmall),
        ]),
      ]),
    );
  }
}

// ===================================================================
// 03.1 تفاصيل طلب الانضمام
// ===================================================================

class AdminApplicationScreen extends StatefulWidget {
  const AdminApplicationScreen({super.key, required this.ctx, required this.application});
  final AdminContext ctx;
  final TherapistApplicationData application;
  @override
  State<AdminApplicationScreen> createState() => _AdminApplicationScreenState();
}

class _AdminApplicationScreenState extends State<AdminApplicationScreen> {
  bool _busy = false;

  TherapistApplicationData get a => widget.application;

  Future<void> _set(ApplicationStatus s, {String note = '', String done = ''}) async {
    setState(() => _busy = true);
    try {
      await ApplicationsData.setStatus(a.uid, s, note: note, adminUid: widget.ctx.uid);
      if (!mounted) return;
      if (done.isNotEmpty) aSnack(context, done);
      Navigator.pop(context);
    } catch (_) {
      if (mounted) aSnack(context, 'ما زبط. تأكد من الاتصال وحاول مرة تانية.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// قبول الطلب ← حساب أخصائي بكلمة سر مؤقتة (بيغيّرها بأول دخول)
  Future<void> _accept() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('قبول الطلب وتفعيل الحساب؟'),
        content: Text('رح ينعمل حساب أخصائي لـ${a.name} على ${a.email} بكلمة سر مؤقتة، وبيكمّل إعداد ملفه بأول دخول.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('قبول')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final password = tempPassword();
    var existed = false;
    try {
      try {
        await createAccount(email: a.email, name: a.name, role: 'therapist', password: password);
      } on AccountExists {
        existed = true;
      }
      await ApplicationsData.setStatus(a.uid, ApplicationStatus.approved, adminUid: widget.ctx.uid);
      await widget.ctx.reload();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('انقبل الطلب ✅'),
          content: existed
              ? Text('في حساب من قبل على ${a.email}. اتأكدي إن دوره «أخصائي»، وابعتيله يدخل بكلمة سرّه أو «نسيت كلمة المرور».')
              : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('ابعتي للأخصائي بيانات الدخول (بيغيّر كلمة السر بأول دخول):'),
                  const SizedBox(height: 12),
                  SelectableText('الإيميل: ${a.email}\nكلمة السر المؤقتة: $password',
                      textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
          actions: [
            if (!existed)
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: 'عَبِّر\nالإيميل: ${a.email}\nكلمة السر المؤقتة: $password'));
                  aSnack(context, 'انتسخت بيانات الدخول');
                },
                child: const Text('نسخ'),
              ),
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('تم')),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint('[admin] accept failed: $e');
      if (mounted) aSnack(context, 'ما زبط إنشاء الحساب. تأكد من الاتصال وحاول مرة تانية.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _viewDoc(ApplicationDocument d) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            title: Text(d.label, style: aTitle),
            trailing: IconButton(tooltip: 'إغلاق', icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
          ),
          Flexible(
            child: FutureBuilder(
              future: imageBytes(d.path),
              builder: (_, snap) => snap.hasData
                  ? InteractiveViewer(child: Image.memory(snap.data!))
                  : snap.hasError
                      ? const AStateView.empty('ما قدرنا نفتح الوثيقة')
                      : const AStateView.loading(),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final closed = a.status == ApplicationStatus.approved || a.status == ApplicationStatus.rejected;
    return APage(
      title: 'طلب انضمام',
      children: [
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ALetter(a.name, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('${a.title} · قدّم الطلب ${aDate(a.sentAt)}', style: aSmall),
                  const SizedBox(height: 4),
                  APill(appStatusLabel(a.status), tone: appStatusTone(a.status)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
              child: Column(children: [
                AInfoRow('الإيميل', a.email, icon: Icons.mail_outline_rounded),
                if (a.phone.isNotEmpty) AInfoRow('الجوال', a.phone, icon: Icons.phone_outlined),
                if (a.city.isNotEmpty || a.country.isNotEmpty)
                  AInfoRow('المكان', [a.city, a.country].where((s) => s.isNotEmpty).join('، '), icon: Icons.place_outlined),
              ]),
            ),
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const ASectionHeader('المعلومات المهنية', icon: Icons.school_outlined),
            const SizedBox(height: 4),
            AInfoRow('المسمى المهني', a.title),
            AInfoRow('سنوات الخبرة', a.years),
            AInfoRow('إتقان لغة الإشارة', a.signLevel),
            if (a.specialties.isNotEmpty) ...[
              const Text('مجالات التخصص', style: TextStyle(fontSize: 13, color: aMuted)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final s in a.specialties) APill(s)]),
            ],
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const ASectionHeader('الوثائق والترخيص', icon: Icons.verified_user_outlined),
            const SizedBox(height: 4),
            AInfoRow('جهة الإصدار', a.issuer),
            AInfoRow('رقم الترخيص', a.licenseNo),
            const Divider(color: aBorder),
            if (a.documents.isEmpty) const Text('ما في وثائق مرفوعة', style: aSmall),
            ADivided([
              for (final d in a.documents)
                ARow(
                  leading: const ATile(Icons.badge_outlined, tint: AppColors.primaryLight, fg: aTeal, size: 36),
                  title: d.label,
                  subtitle: d.file,
                  trailing: TextButton(onPressed: () => _viewDoc(d), child: const Text('عرض')),
                ),
            ]),
          ]),
        ),
        const ANote('راجعي الوثائق قبل القبول. المقابلة التعريفية بتصير برّا التطبيق، والأخصائي ما بيظهر للأهالي إلا بعد تفعيل حسابه وإكمال ملفه.'),
        if (a.note.isNotEmpty) ANote('ملاحظة سابقة: ${a.note}', tone: ATone.warning),
      ],
      // القرار للمشرف أو مدير النظام (الدعم الفني بيشوف بس)
      bottom: closed || !widget.ctx.isSupervisor
          ? null
          : Column(children: [
              APrimaryButton('قبول الطلب وتفعيل الحساب', busy: _busy, onPressed: _accept),
              const SizedBox(height: 16),
              AOutlineButton('طلب وثائق ناقصة', onPressed: _busy
                  ? null
                  : () async {
                      final note = await aAskNote(context,
                          title: 'شو الوثائق الناقصة؟', hint: 'مثلاً: صورة الرخصة مش واضحة', confirm: 'إرسال الطلب');
                      if (note != null) await _set(ApplicationStatus.missingDocuments, note: note, done: 'انطلبت الوثائق الناقصة');
                    }),
              const SizedBox(height: 16),
              ADangerText('رفض الطلب', onPressed: _busy
                  ? null
                  : () async {
                      final note = await aAskNote(context,
                          title: 'سبب الرفض', hint: 'اكتبي السبب باختصار', confirm: 'رفض الطلب', danger: true);
                      if (note != null) await _set(ApplicationStatus.rejected, note: note, done: 'انرفض الطلب');
                    }),
            ]),
    );
  }
}

// ===================================================================
// 03.2 تفاصيل طلب حماية الطفل
// ===================================================================

const _asks = ['جلسة فيديو خاصة', 'سجل المشاعر', 'مراسلة مباشرة'];

class AdminProtectionScreen extends StatefulWidget {
  const AdminProtectionScreen({super.key, required this.ctx, required this.request});
  final AdminContext ctx;
  final ProtectionRequestData request;
  @override
  State<AdminProtectionScreen> createState() => _AdminProtectionScreenState();
}

class _AdminProtectionScreenState extends State<AdminProtectionScreen> {
  bool _busy = false;

  ProtectionRequestData get p => widget.request;

  Future<void> _set(ProtectionState s, {String note = '', required String done}) async {
    setState(() => _busy = true);
    try {
      await ProtectionData.setStatus(p.id, s, note: note, adminUid: widget.ctx.uid);
      if (!mounted) return;
      aSnack(context, done);
      Navigator.pop(context);
    } catch (_) {
      if (mounted) aSnack(context, 'ما زبط. تأكد من الاتصال وحاول مرة تانية.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dir = widget.ctx.dir;
    final b = dir?.booking(p.bookingId);
    final child = dir?.children.where((c) => b != null && c.guardianUid == b.guardianUid && c.name == b.childName).firstOrNull;
    final therapist = dir?.user(p.therapistUid);
    final number = p.id.length > 4 ? p.id.substring(0, 4).toUpperCase() : p.id;
    return APage(
      title: 'طلب حماية الطفل',
      children: [
        const ANote('هذا الطلب سرّي، وما بيوصل أي إشعار لولي الأمر.'),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ALetter(p.childName, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.childName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  Text([if (child != null) child.ageLabel.split(' · ').first, if (b != null && b.guardianName.isNotEmpty) 'ولي الأمر: ${b.guardianName}']
                      .join(' · '), style: aSmall),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, children: [
                    if (p.urgent) const APill('عاجل', tone: ATone.error),
                    APill(protStatusLabel(p.status), tone: p.status == ProtectionState.review ? ATone.warning : ATone.neutral),
                  ]),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
              child: Column(children: [
                AInfoRow('رقم الطلب', number, icon: Icons.description_outlined),
                AInfoRow('أُرسل', aWhen(p.sentAt), icon: Icons.schedule_rounded),
              ]),
            ),
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('مقدّم الطلب', style: aTitle),
            ARow(
              leading: ALetter(p.therapistName, size: 40),
              title: p.therapistName,
              subtitle: [
                if (dir?.therapistInfo[p.therapistUid]?.specialty.isNotEmpty == true) dir!.therapistInfo[p.therapistUid]!.specialty,
                'تتابع ${p.childName.split(' ').first}',
              ].join(' · '),
              trailing: therapist == null
                  ? null
                  : TextButton.icon(
                      onPressed: () => launchUrl(Uri(
                          scheme: 'mailto', path: therapist.email, queryParameters: {'subject': 'طلب حماية الطفل $number'})),
                      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                      label: const Text('مراسلة'),
                    ),
            ),
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const ASectionHeader('تفاصيل الطلب', icon: Icons.gpp_maybe_outlined, iconColor: AppColors.error),
            const SizedBox(height: 4),
            AInfoRow('السبب', p.reasons.join('، ')),
            AInfoRow('المطلوب', [for (final i in p.asks) if (i >= 0 && i < _asks.length) _asks[i]].join('، ')),
            if (p.slot != null) AInfoRow('الموعد المقترح', aWhen(p.slot)),
            if (p.details.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('ملاحظة الأخصائي', style: TextStyle(fontSize: 12, color: aMuted)),
                  const SizedBox(height: 4),
                  Text(p.details, style: const TextStyle(fontSize: 14, height: 1.6)),
                ]),
              ),
            ],
            if (p.note.isNotEmpty) ...[const SizedBox(height: 8), ANote('ملاحظة الإدارة: ${p.note}', tone: ATone.warning)],
          ]),
        ),
      ],
      bottom: p.status != ProtectionState.review || !widget.ctx.isSupervisor
          ? null
          : Column(children: [
              APrimaryButton('الموافقة وفتح الجلسة', busy: _busy,
                  onPressed: () => _set(ProtectionState.approved, done: 'تمت الموافقة، والأخصائي بيقدر يفتح الجلسة')),
              const SizedBox(height: 16),
              AOutlineButton('طلب معلومات إضافية', onPressed: _busy
                  ? null
                  : () async {
                      final note = await aAskNote(context,
                          title: 'شو المعلومات اللي بدك ياها؟', hint: 'اكتبي سؤالك للأخصائي', confirm: 'إرسال');
                      if (note != null) {
                        await _set(ProtectionState.review, note: 'طلب معلومات إضافية: $note', done: 'انبعت الطلب للأخصائي');
                      }
                    }),
              const SizedBox(height: 16),
              ADangerText('رفض الطلب', onPressed: _busy
                  ? null
                  : () async {
                      final note = await aAskNote(context,
                          title: 'سبب الرفض', hint: 'اكتبي السبب باختصار', confirm: 'رفض الطلب', danger: true);
                      if (note != null) await _set(ProtectionState.rejected, note: note, done: 'انرفض الطلب');
                    }),
            ]),
    );
  }
}
