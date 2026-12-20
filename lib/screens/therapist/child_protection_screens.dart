import 'package:flutter/material.dart';

import '../../models/helper_chat.dart' show clockOnly;
import '../../models/protection_request.dart';
import '../../models/therapist_workspace.dart';
import '../../theme/app_colors.dart';
import 'therapist_more.dart' show TherapistPrepareSessionScreen;
import 'therapist_widgets.dart';

/// "اليوم، 7:30 م" / "غدًا، 4:00 م"
String slotLabel(DateTime d) {
  final now = DateTime.now();
  final days = DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  final day = switch (days) { 0 => 'اليوم', 1 => 'غدًا', _ => '${d.day}/${d.month}' };
  return '$day، ${clockOnly(d)}';
}

/// مواعيد مقترحة للجلسة الخاصة: أقرب مساء اليوم، وبكرا العصر والمسا
List<DateTime> _slots() {
  final now = DateTime.now();
  DateTime at(int dayOffset, int h, int m) => DateTime(now.year, now.month, now.day + dayOffset, h, m);
  return [
    if (at(0, 19, 30).isAfter(now.add(const Duration(hours: 1)))) at(0, 19, 30),
    at(1, 16, 0),
    at(1, 18, 0),
    at(2, 17, 0),
  ];
}

// ===================================================================
// 15 · طلب حماية الطفل
// ===================================================================

class ChildProtectionRequestScreen extends StatefulWidget {
  const ChildProtectionRequestScreen({super.key, required this.flag});
  final AttentionFlag flag;

  @override
  State<ChildProtectionRequestScreen> createState() => _ChildProtectionRequestScreenState();
}

class _ChildProtectionRequestScreenState extends State<ChildProtectionRequestScreen> {
  late final Set<String> _reasons = {...widget.flag.reasons};
  final Set<int> _asks = {0, 1};
  bool _urgent = true;
  late DateTime _slot = _slots().first;
  late final _details = TextEditingController(text: _draft());

  TherapistChild? get _child {
    for (final c in therapistChildren.value) {
      if (c.name == widget.flag.child) return c;
    }
    return null;
  }

  String _draft() {
    final first = widget.flag.child.split(' ').first;
    return widget.flag.protection
        ? 'سجّلت $first شعور الحزن مرتين اليوم وربطته بالعائلة. أرى أنها تحتاج إلى مساحة آمنة تعبّر فيها عن مشاعرها دون حضور ولي الأمر.'
        : '';
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  bool get _ready => _reasons.isNotEmpty && _asks.isNotEmpty && _details.text.trim().isNotEmpty;

  void _send() {
    final r = sendProtectionRequest(
      child: widget.flag.child,
      reasons: [for (final x in protectionReasons) if (_reasons.contains(x)) x],
      details: _details.text,
      asks: _asks.toList(),
      urgent: _urgent,
      slot: _slot,
    );
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ProtectionRequestStatusScreen(id: r.id)));
  }

  Future<void> _pickSlot() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('الموعد المقترح للجلسة',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: tInk)),
            const SizedBox(height: 8),
            for (final s in _slots())
              ListTile(
                leading: Icon(s == _slot ? Icons.radio_button_checked : Icons.radio_button_off, color: tTeal),
                title: Text(slotLabel(s), style: const TextStyle(color: tInk)),
                onTap: () => Navigator.pop(context, s),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _slot = picked);
  }

  Widget _label(String title, [String? hint]) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tInk)),
            if (hint != null) Text(hint, style: const TextStyle(fontSize: 12, color: tMuted)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final f = widget.flag;
    final c = _child;
    return TPage(
      title: 'طلب حماية الطفل',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
            child: const Row(
              children: [
                Icon(Icons.lock_outline_rounded, color: tTealDark),
                SizedBox(width: 10),
                Expanded(
                  child: Text('يصل هذا الطلب إلى إدارة عبّر فقط، ولن يُرسل أي إشعار إلى ولي الأمر.',
                      style: TextStyle(fontSize: 13, height: 1.5, color: tTealDark)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TCard(
            child: Row(
              children: [
                TAvatar(f.child, photo: c?.photo, radius: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.child, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tInk)),
                      Text('آخر تسجيل للمشاعر: ${c?.lastActive ?? 'اليوم'}',
                          style: const TextStyle(fontSize: 12, color: tMuted)),
                    ],
                  ),
                ),
                if (f.tag.isNotEmpty) TChip(f.tag, fg: AppColors.errorDark, bg: AppColors.errorLight),
              ],
            ),
          ),
          _label('سبب الطلب', 'يمكنك اختيار أكثر من سبب'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in protectionReasons)
                // Figma Therapist 15: Chip من الديزاين سيستم
                AbberChip(r,
                    selected: _reasons.contains(r),
                    onTap: () => setState(() => _reasons.contains(r) ? _reasons.remove(r) : _reasons.add(r))),
            ],
          ),
          _label('تفاصيل للإدارة', 'اكتب ما يساعد الإدارة على فهم الحالة'),
          TextField(
            key: const Key('protection-details'),
            controller: _details,
            minLines: 4,
            maxLines: 6,
            maxLength: protectionDetailsMax,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.neutralLightActive)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.neutralLightActive)),
            ),
          ),
          _label('ما الذي تطلبه من الإدارة؟'),
          TCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < protectionAsks.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  CheckboxListTile(
                    value: _asks.contains(i),
                    onChanged: (v) => setState(() => v == true ? _asks.add(i) : _asks.remove(i)),
                    activeColor: tTeal,
                    title: Text(protectionAsks[i].$1,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tInk)),
                    subtitle: Text(protectionAsks[i].$2, style: const TextStyle(fontSize: 12, color: tMuted)),
                  ),
                ],
              ],
            ),
          ),
          _label('درجة الاستعجال'),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                for (final urgent in [false, true])
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: _urgent == urgent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _urgent = urgent),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _urgent == urgent ? AppColors.surface : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (urgent) ...[
                                const CircleAvatar(radius: 4, backgroundColor: AppColors.error),
                                const SizedBox(width: 6),
                              ],
                              Text(urgent ? 'عاجل' : 'عادي',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: _urgent == urgent
                                          ? (urgent ? AppColors.errorDark : tInk)
                                          : tMuted)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(_urgent ? 'تُراجع الإدارة الطلبات العاجلة خلال ساعتين.' : 'تُراجع الإدارة الطلبات العادية خلال 24 ساعة.',
              style: const TextStyle(fontSize: 12, color: tMuted)),
          if (_asks.contains(0)) ...[
            _label('الموعد المقترح للجلسة'),
            TCard(
              onTap: _pickSlot,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, color: tTeal),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(slotLabel(_slot),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: tInk)),
                  ),
                  const Icon(Icons.keyboard_arrow_down_rounded, color: tMuted),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          tButton('إرسال الطلب إلى الإدارة', _ready ? _send : null, height: 54),
          const SizedBox(height: 8),
          const Text('سيصلك إشعار عند صدور قرار الإدارة.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: tMuted)),
        ],
      ),
    );
  }
}

// ===================================================================
// 15.1 · حالة الطلب
// ===================================================================

class ProtectionRequestStatusScreen extends StatelessWidget {
  const ProtectionRequestStatusScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) => TPage(
        title: 'حالة الطلب',
        body: ValueListenableBuilder(
          valueListenable: protectionRequests,
          builder: (context, _, _) {
            final r = protectionRequestById(id);
            if (r == null) return const SizedBox.shrink();
            final approved = r.status == ProtectionStatus.approved;
            final cancelled = r.status == ProtectionStatus.cancelled;
            TherapistChild? child;
            for (final c in therapistChildren.value) {
              if (c.name == r.child) child = c;
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: cancelled ? AppColors.neutralLight : AppColors.primaryLight,
                    child: Icon(
                        cancelled
                            ? Icons.block_rounded
                            : approved
                                ? Icons.verified_user_outlined
                                : Icons.send_outlined,
                        size: 36,
                        color: cancelled ? tMuted : tTeal),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                    cancelled
                        ? 'تم إلغاء الطلب'
                        : approved
                            ? 'وافقت الإدارة على طلبك'
                            : 'تم إرسال طلبك إلى الإدارة',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: tInk)),
                const SizedBox(height: 6),
                Text(
                    cancelled
                        ? 'لن تتم مراجعة هذا الطلب.'
                        : approved
                            ? 'يمكنك الآن بدء الجلسة الخاصة في موعدها.'
                            : 'ستراجع الإدارة طلبك وتُبلغك بالقرار، ولن يصل أي إشعار إلى ولي الأمر.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, height: 1.5, color: tInk)),
                const SizedBox(height: 18),
                TCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text('رقم الطلب ${r.id}', style: const TextStyle(fontSize: 13, color: tMuted)),
                          ),
                          cancelled
                              ? const TChip('ملغى', fg: tMuted, bg: AppColors.neutralLight)
                              : approved
                                  ? const TChip('تمت الموافقة', fg: AppColors.successDark, bg: AppColors.successLight)
                                  : const TChip('قيد المراجعة', fg: AppColors.warningDark, bg: AppColors.warningLight),
                        ],
                      ),
                      const Divider(height: 24),
                      _row('الطفل', r.child),
                      _row('السبب', r.reasons.join('، ')),
                      _row('المطلوب', [for (final i in r.asks) protectionAsks[i].$3].join('، ')),
                      _row('الاستعجال', r.urgent ? 'عاجل' : 'عادي',
                          color: r.urgent ? AppColors.errorDark : tInk),
                      if (r.slot != null) _row('الموعد المقترح', slotLabel(r.slot!)),
                    ],
                  ),
                ),
                TCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('مراحل الطلب',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tInk)),
                      const SizedBox(height: 12),
                      _step('أُرسل الطلب', slotLabel(r.sentAt), done: true),
                      _step('مراجعة الإدارة', approved ? 'تمت الموافقة' : 'قيد المراجعة الآن · ${r.reviewWindow}',
                          done: approved, current: !approved && !cancelled),
                      _step(
                          r.wantsSession ? 'الموافقة وفتح الجلسة' : 'الموافقة',
                          r.wantsSession ? 'يظهر زر بدء الجلسة بعد الموافقة' : 'سيصلك إشعار بالقرار',
                          done: approved,
                          last: true),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (r.wantsSession && !cancelled) ...[
                  tButton(
                    'ابدأ الجلسة الخاصة',
                    approved && child != null
                        ? () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => TherapistPrepareSessionScreen(child: child!)))
                        : null,
                    icon: approved ? Icons.videocam_rounded : Icons.lock_outline_rounded,
                    height: 54,
                  ),
                  const SizedBox(height: 10),
                ],
                AbberButton.secondary('العودة إلى الرئيسية',
                    onTap: () => Navigator.popUntil(context, (route) => route.isFirst)),
                if (!approved && !cancelled)
                  TextButton(
                    onPressed: () => _confirmCancel(context, r),
                    child: const Text('إلغاء الطلب',
                        style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.errorDark)),
                  ),
              ],
            );
          },
        ),
      );

  Future<void> _confirmCancel(BuildContext context, ProtectionRequest r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء الطلب؟'),
        content: const Text('لن تراجع الإدارة هذا الطلب. يمكنك إرسال طلب جديد لاحقًا.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('تراجع')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('إلغاء الطلب', style: TextStyle(color: AppColors.errorDark)),
          ),
        ],
      ),
    );
    if (ok == true) cancelProtectionRequest(r.id);
  }

  Widget _row(String k, String v, {Color color = tInk}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 110, child: Text(k, style: const TextStyle(fontSize: 13, color: tMuted))),
            Expanded(
              child: Text(v,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
            ),
          ],
        ),
      );

  Widget _step(String title, String sub, {bool done = false, bool current = false, bool last = false}) =>
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? AppColors.success : AppColors.surface,
                    border: Border.all(
                        color: done ? AppColors.success : current ? tTeal : AppColors.neutralLightActive, width: 2),
                  ),
                  child: done
                      ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                      : current
                          ? const Center(child: CircleAvatar(radius: 5, backgroundColor: tTeal))
                          : null,
                ),
                if (!last)
                  Expanded(
                    child: Container(width: 2, color: done ? AppColors.success : AppColors.neutralLightActive),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 0 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: done ? tInk : current ? tTealDark : tMuted)),
                    Text(sub, style: const TextStyle(fontSize: 12, color: tMuted)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
