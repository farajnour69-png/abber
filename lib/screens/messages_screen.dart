import 'dart:async';

import 'video_session_screen.dart';
import '../models/care_plan_data.dart';
import '../services/family_chat.dart';
import '../models/chat_filter.dart';
import '../models/helper_chat.dart' show clockOnly;
import '../models/therapist.dart';
import '../demo.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/empty_state.dart';
import '../widgets/screen_header.dart';

const _teal = AppColors.primary;
const _purple = AppColors.secondary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _border = AppColors.neutralLightActive;
const _bg = AppColors.background;

// ===== بيانات مؤقتة (منبدّلها بـ Firebase لاحقاً) =====

class Conversation {
  const Conversation({
    required this.name,
    required this.role,
    required this.lastMessage,
    required this.time,
    this.unread = 0,
    this.online = false,
    this.color = _teal,
  });

  final String name, role, lastMessage, time;
  final int unread;
  final bool online;
  final Color color;
}

/// رسائل كل محادثة (المفتاح اسم المحادثة)
final _threads = <String, List<_Message>>{};

/// بيمسح المحادثات (لما يطلع ولي الأمر)
void resetGuardianChats() => _threads.clear();

/// المحادثات. حساب جديد: محادثة الدعم بس (برسالة ترحيب)، ومحادثة الأخصائي
/// بتنضاف لما ينربط.
// TODO: من Firestore
List<Conversation> get _conversations => demoMode
    ? _demoConversations
    : [
        // الأخصائيين المربوطين (بعد تفعيل الخطة)
        for (final t in {for (final s in subscriptions.value.values) s.therapist.name: s.therapist}.values)
          conversationFor(t),
        // الدعم بيظهر بعد ما ينربط بأخصائي (قبلها: «لا توجد رسائل بعد»)
        if (subscriptions.value.isNotEmpty) ..._newAccount,
      ];

/// محادثة ولي الأمر مع الأخصائي
Conversation conversationFor(Therapist t) => Conversation(
      name: t.name,
      role: t.specialty,
      lastMessage: 'يمكنك الآن التواصل مع ${t.name} 💙',
      time: 'اليوم',
      online: true,
    );

const _newAccount = [
  Conversation(
    name: 'دعم عبّر',
    role: 'مركز المساعدة',
    lastMessage: 'أهلاً بك في عبّر! 👋 راسلنا في أي وقت إذا احتجت مساعدة.',
    time: 'اليوم',
    color: _purple,
  ),
];

const _demoConversations = [
  Conversation(
    name: 'د. ملك المسلاتي',
    role: 'أخصائية نطق ولغة',
    lastMessage: 'عمل رائع هذا الأسبوع! جرّبوا إشارة «ماء» على العشاء 💧',
    time: '10:24 ص',
    unread: 2,
    online: true,
  ),
  Conversation(
    name: 'دعم عبّر',
    role: 'مركز المساعدة',
    lastMessage: 'تم تفعيل خطتك بنجاح.',
    time: 'أمس',
    color: _purple,
  ),
];

/// قائمة المحادثات (بتنفتح من أيقونة الرسائل فوق بالرئيسية)
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: _bg,
      body: Column(
      children: [
        // العنوان بالنص وعلى بعد 66 من أعلى الشاشة (ثابت فوق، والمحتوى بيتسكرول تحته)
        const ScreenHeader(
          title: 'الرسائل',
          titleStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textDark),
        ),
        Expanded(
      child: ListView(
        padding: EdgeInsets.fromLTRB(AppSpacing.screen, 10, AppSpacing.screen, 24 + bottomInset),
        children: [

          // البحث
          SizedBox(
            height: 46,
            child: TextField(
              decoration: InputDecoration(
                hintText: 'ابحث في الرسائل',
                hintStyle: const TextStyle(color: _grey, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: _grey),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                border: AppInputBorders.idle(color: _border),
                enabledBorder: AppInputBorders.idle(color: _border),
                focusedBorder: AppInputBorders.focused(),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // معلومة
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryLightHover),
            ),
            child: const Row(
              children: [
                Icon(Icons.schedule, size: AppSpacing.icon, color: _teal),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                      'يردّ الأخصائيون عادةً خلال 24 ساعة في أيام العمل.',
                      style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const Text('المحادثات',
              style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w600,
                  color: _grey)),
          const SizedBox(height: 10),

          // 21.3 Messages – Empty: لسا ما في أخصائي مربوط
          if (!demoMode && subscriptions.value.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: EmptyState(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'لا توجد رسائل بعد',
                text: 'تُفتح المحادثة مع الأخصائية بعد تأكيد أول دفعة.',
              ),
            ),

          for (final c in _conversations) ...[
            _ConversationTile(
              c: c,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ChatScreen(conversation: c)),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    ),
      ],
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.c, required this.onTap});
  final Conversation c;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasUnread = c.unread > 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: hasUnread ? AppColors.primaryLightActive : _border,
              width: hasUnread ? 1.5 : 1),
        ),
        child: Row(
          children: [
            _Avatar(name: c.name, color: c.color, online: c.online),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(c.name,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                      Text(c.time,
                          style: TextStyle(
                              fontSize: 11,
                              color: hasUnread ? _teal : _grey)),
                    ],
                  ),
                  Text(c.role,
                      style: TextStyle(fontSize: 11, color: c.color)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(c.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 13,
                                color: hasUnread ? _ink : _grey,
                                fontWeight: hasUnread
                                    ? FontWeight.w600
                                    : FontWeight.normal)),
                      ),
                      if (hasUnread)
                        Container(
                          margin: const EdgeInsetsDirectional.only(start: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: _teal,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('${c.unread}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar(
      {required this.name, required this.color, this.online = false, this.radius = 24});
  final String name;
  final Color color;
  final bool online;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .replaceAll('د. ', '')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0])
        .join();
    return Stack(
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: color.withValues(alpha: 0.15),
          child: Text(initials,
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: radius * 0.6)),
        ),
        if (online)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: radius * 0.5,
              height: radius * 0.5,
              decoration: BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

// ===================================================================
// شاشة المحادثة
// ===================================================================

class _Message {
  _Message(this.text, {required this.mine, required this.time});
  final String text;
  final bool mine;
  final String time;
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.conversation, this.introClosesAt});
  final Conversation conversation;

  /// محادثة تعارف مؤقتة (قبل الدفع): بتنسكّر بهالوقت وممنوع فيها الأرقام
  final DateTime? introClosesAt;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  // بوضع الـ Demo: محادثة جاهزة مع الأخصائي. غير هيك: آخر رسالة بالمحادثة بس.
  // الرسائل محفوظة لكل محادثة (ما بتروح لما تطلع وترجع). TODO: Firestore
  late final List<_Message> _messages = _threads.putIfAbsent(
      widget.conversation.name,
      () => demoMode && widget.conversation.name.startsWith('د.')
          ? _demoMessages()
          : [
              _Message(widget.conversation.lastMessage,
                  mine: false, time: widget.conversation.time),
            ]);

  List<_Message> _demoMessages() => [
    _Message('مرحباً د. ملك! استخدم آدم إشارة «أكل» وحده اليوم 😊',
        mine: true, time: '9:41 ص'),
    _Message(
        'خبر رائع! استخدام الإشارة باستقلالية إنجاز كبير.',
        mine: false,
        time: '10:02 ص'),
    _Message('عمل رائع هذا الأسبوع! جرّبوا إشارة «ماء» على العشاء 💧',
        mine: false, time: '10:24 AM'),
  ];

  /// محادثة حقيقية مع الأخصائي (حجز مدفوع على Firestore). null = ديمو / الدعم
  late final String? _bookingId = familyBookingWith(therapistName: widget.conversation.name);
  StreamSubscription<List<FamilyMsg>>? _sub;
  List<_Message>? _remote;

  @override
  void initState() {
    super.initState();
    final id = _bookingId;
    if (id == null) return;
    _sub = watchFamilyChat(id).listen((list) {
      if (!mounted) return;
      setState(() => _remote = [
            for (final m in list) _Message(m.text, mine: !m.fromTherapist, time: clockOnly(m.time)),
          ]);
      _scrollToEnd();
    }, onError: (_) {});
  }

  List<_Message> get _shown => _remote ?? _messages;

  bool get _canSend => _controller.text.trim().isNotEmpty;

  String _now() {
    final t = TimeOfDay.now();
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.period == DayPeriod.am ? 'ص' : 'م'}';
  }

  bool get _introClosed {
    final closes = widget.introClosesAt;
    return closes != null && !DateTime.now().isBefore(closes);
  }

  void _send() {
    if (!_canSend) return;
    if (_introClosed) {
      setState(() {});
      return;
    }
    // التواصل داخل عبّر بس: ممنوع أرقام الهواتف بكل المحادثات
    if (containsPhoneNumber(_controller.text)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(widget.introClosesAt != null
                ? 'لا يُسمح بإرسال الأرقام في محادثة التعارف. التواصل والدفع يتمّان داخل عبّر.'
                : 'لا يُسمح بإرسال أرقام الهواتف. للحفاظ على خصوصيتكم، يتم التواصل داخل عبّر فقط.')));
      return;
    }
    final id = _bookingId;
    if (id != null) {
      // بتوصل للأخصائي، وبترجع هون من Firestore
      sendFamilyMessage(id, _controller.text.trim(), fromTherapist: false).ignore();
      setState(_controller.clear);
      return;
    }
    setState(() {
      _messages.add(_Message(_controller.text.trim(), mine: true, time: _now()));
      _controller.clear();
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.conversation;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: AppSpacing.icon),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            _Avatar(name: c.name, color: c.color, online: c.online, radius: 19),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.name,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(c.online ? 'متصل الآن' : c.role,
                      style: TextStyle(
                          fontSize: 11,
                          color: c.online ? AppColors.success : _grey)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // الفيديو مع الأخصائي بس بجلسة محجوزة (مش مكالمة بأي وقت)
          if (c.name.startsWith('د.'))
            IconButton(
              tooltip: 'جلسة فيديو',
              icon: const Icon(Icons.videocam_outlined, color: _teal),
              onPressed: () => openVideoFromChat(context, c.name),
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: _border),
        ),
      ),
      body: Column(
        children: [
          if (widget.introClosesAt != null)
            Container(
              width: double.infinity,
              color: AppColors.warningLight,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: 8),
              child: Text(
                _introClosed
                    ? 'انتهت محادثة التعارف. تُفتح المراسلة بعد تأكيد الدفع.'
                    : 'محادثة تعارف تُغلق الساعة ${clockOnly(widget.introClosesAt!)} · لا يُسمح بإرسال الأرقام',
                style: const TextStyle(fontSize: 12, color: AppColors.warningDark, fontWeight: FontWeight.w600),
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 16, AppSpacing.screen, 16),
              itemCount: _shown.length + 2,
              itemBuilder: (_, i) {
                if (i == 0) return const _DayDivider('اليوم');
                if (i == _shown.length + 1) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_outline, size: 14, color: _grey),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text('للحفاظ على خصوصيتكم، يتم التواصل داخل عبّر فقط.',
                              style: TextStyle(fontSize: 11, color: _grey)),
                        ),
                      ],
                    ),
                  );
                }
                return _Bubble(_shown[i - 1]);
              },
            ),
          ),
          if (!_introClosed) _inputBar(),
        ],
      ),
    );
  }

  Widget _inputBar() {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'اكتب رسالة... بدون أرقام هواتف',
                  hintStyle: const TextStyle(color: _grey, fontSize: 14),
                  filled: true,
                  fillColor: AppColors.neutralLight,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: AppInputBorders.idle(radius: 22, color: _border),
                  enabledBorder:
                      AppInputBorders.idle(radius: 22, color: _border),
                  focusedBorder: AppInputBorders.focused(radius: 22),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // زر الإرسال
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _canSend ? _teal : AppColors.primaryLightActive,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: _canSend ? _send : null,
                icon: const Icon(Icons.send_rounded,
                    color: Colors.white, size: AppSpacing.icon),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayDivider extends StatelessWidget {
  const _DayDivider(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.neutralLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(text,
              style: const TextStyle(fontSize: 11, color: _grey)),
        ),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);
  final _Message m;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: Radius.circular(m.mine ? 16 : 4),
      bottomRight: Radius.circular(m.mine ? 4 : 16),
    );

    return Align(
      alignment: m.mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.75),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: m.mine ? _teal : AppColors.surface,
            borderRadius: radius,
            border: m.mine ? null : Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment:
                m.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(m.text,
                    style: TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        color: m.mine ? Colors.white : _ink)),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(m.time,
                      style: TextStyle(
                          fontSize: 10,
                          color: m.mine ? Colors.white70 : _grey)),
                  if (m.mine) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.done_all,
                        size: 13, color: Colors.white70),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
