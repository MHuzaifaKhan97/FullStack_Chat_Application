import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/chat_controller.dart';
import '../../domain/entities/chat_entity.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/theme/app_theme.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> with TickerProviderStateMixin {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _focusNode = FocusNode();
  // Reactive so the ListView.builder Obx re-evaluates isMine once the
  // async load completes (plain String? would not trigger a rebuild).
  final _myUserId = RxnString();
  ChatEntity? _chat;
  bool _showScrollToBottom = false;
  bool _hasText = false;

  late final AnimationController _fabCtrl;
  late final Animation<double> _fabScale;

  @override
  void initState() {
    super.initState();
    _fabCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _fabScale = CurvedAnimation(parent: _fabCtrl, curve: Curves.easeOutBack);

    _init();
    _scrollCtrl.addListener(_onScroll);
    _msgCtrl.addListener(() {
      final hasText = _msgCtrl.text.trim().isNotEmpty;
      if (hasText != _hasText) setState(() => _hasText = hasText);
    });
    // Auto-scroll when a new incoming message arrives and user is near bottom.
    ever(Get.find<ChatController>().incomingMessageSignal, (_) {
      final distFromBottom = _scrollCtrl.hasClients
          ? _scrollCtrl.position.maxScrollExtent - _scrollCtrl.position.pixels
          : 0.0;
      if (distFromBottom < 300) _scrollToBottom();
    });
  }

  Future<void> _init() async {
    // Seed immediately from the in-memory cache so the first frame is correct.
    _myUserId.value = SecureStorageService.cachedUserId;
    final stored = await SecureStorageService.getUserId();
    _myUserId.value = stored;
    final args = Get.arguments as Map<String, dynamic>?;
    _chat = args?['chat'] as ChatEntity?;
    final chatId = args?['chatId'] as String?;
    if (mounted) setState(() {});
    // Open chat (subscribe to socket events + load messages).
    if (chatId != null) {
      await Get.find<ChatController>().openChat(chatId);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _onScroll() {
    final distFromBottom = _scrollCtrl.hasClients
        ? _scrollCtrl.position.maxScrollExtent - _scrollCtrl.position.pixels
        : 0.0;
    final shouldShow = distFromBottom > 200;
    if (shouldShow != _showScrollToBottom) {
      setState(() => _showScrollToBottom = shouldShow);
      shouldShow ? _fabCtrl.forward() : _fabCtrl.reverse();
    }
    if (_scrollCtrl.position.pixels <= 150) {
      Get.find<ChatController>().loadMoreMessages();
    }
  }

  @override
  void dispose() {
    Get.find<ChatController>().closeChat();
    _fabCtrl.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _send() {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    Get.find<ChatController>().sendMessage(text);
    _msgCtrl.clear();
    setState(() => _hasText = false);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ChatController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final other = _chat?.participants.firstWhereOrNull(
      (p) => p.id != _myUserId.value,
    );

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFFF2F2F7),
      appBar: _buildAppBar(context, other, isDark),
      body: Column(
        children: [
          // ── Messages ──────────────────────────────────────────────────
          Expanded(
            child: Obx(() {
              final ctrl2 = Get.find<ChatController>();
              if (ctrl2.isLoadingMessages.value && ctrl2.messages.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation(AppTheme.primary),
                    strokeWidth: 2,
                  ),
                );
              }
              if (ctrl2.messages.isEmpty) {
                return _buildEmptyMessages(context);
              }
              return Stack(
                children: [
                  GestureDetector(
                    onTap: () => FocusScope.of(context).unfocus(),
                    child: ListView.builder(
                      controller: _scrollCtrl,
                      padding: EdgeInsets.only(
                        top: 12,
                        bottom: 8,
                        left: 12,
                        right: 12,
                      ),
                      itemCount: ctrl2.messages.length,
                      itemBuilder: (ctx, i) {
                        final msg = ctrl2.messages[i];
                        final isMine = msg.senderId == _myUserId.value;
                        final showDate =
                            i == 0 ||
                            !_sameDay(
                              ctrl2.messages[i - 1].createdAt,
                              msg.createdAt,
                            );
                        return Column(
                          children: [
                            if (showDate) _DateDivider(date: msg.createdAt),
                            _MessageBubble(
                              key: ValueKey(msg.id),
                              message: msg,
                              isMine: isMine,
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  // Scroll-to-bottom FAB
                  Positioned(
                    bottom: 8,
                    right: 16,
                    child: ScaleTransition(
                      scale: _fabScale,
                      child: FloatingActionButton.small(
                        backgroundColor: isDark
                            ? const Color(0xFF2C2C2E)
                            : Colors.white,
                        foregroundColor: AppTheme.primary,
                        elevation: 4,
                        onPressed: _scrollToBottom,
                        child: const Icon(Icons.keyboard_arrow_down_rounded),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),

          // ── Typing indicator ──────────────────────────────────────────
          Obx(
            () => ctrl.isTyping.value
                ? _TypingIndicator(isDark: isDark)
                : const SizedBox.shrink(),
          ),

          // ── Input bar ─────────────────────────────────────────────────
          _InputBar(
            controller: _msgCtrl,
            focusNode: _focusNode,
            hasText: _hasText,
            isDark: isDark,
            onChanged: (_) => ctrl.onUserTyping(),
            onSend: _send,
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    UserEntity? other,
    bool isDark,
  ) {
    return AppBar(
      backgroundColor: isDark ? const Color(0xFF1C1C1E) : Colors.white,
      leadingWidth: 40,
      titleSpacing: 0,
      leading: IconButton(
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        onPressed: () => Get.back(),
      ),
      title: other != null
          ? GestureDetector(
              onTap: () {
                /* open profile */
              },
              child: Row(
                children: [
                  Hero(
                    tag: 'avatar_${_chat?.id ?? ''}',
                    child: _AvatarWidget(
                      name: other.name,
                      url: other.avatar,
                      size: 36,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          other.name,
                          style: Theme.of(context).textTheme.titleMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Obx(() {
                          final liveOther = Get.find<ChatController>()
                              .currentChat
                              .value
                              ?.participants
                              .firstWhereOrNull((p) => p.id != _myUserId.value);
                          final isOnline =
                              liveOther?.isOnline ?? other.isOnline;
                          return AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: Text(
                              isOnline ? 'Online' : 'last seen recently',
                              key: ValueKey(isOnline),
                              style: TextStyle(
                                fontSize: 12,
                                color: isOnline
                                    ? AppTheme.accent
                                    : const Color(0xFF8E8E93),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : const Text('Chat'),
      actions: [
        IconButton(
          icon: const Icon(Icons.videocam_outlined, size: 22),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.call_outlined, size: 20),
          onPressed: () {},
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(0.5),
        child: Container(
          height: 0.5,
          color: isDark ? const Color(0xFF38383A) : const Color(0xFFD1D1D6),
        ),
      ),
    );
  }

  Widget _buildEmptyMessages(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.waving_hand_rounded,
            size: 48,
            color: Colors.amber.shade400,
          ),
          const SizedBox(height: 12),
          Text('Say hello!', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Start the conversation',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ─── Date divider ─────────────────────────────────────────────────────────────

class _DateDivider extends StatelessWidget {
  final DateTime date;

  const _DateDivider({required this.date});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _label(),
              style: const TextStyle(fontSize: 11, color: Color(0xFF8E8E93)),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }

  String _label() {
    final now = DateTime.now();
    final diff = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(date.year, date.month, date.day)).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '${date.day}/${date.month}/${date.year}';
  }
}

// ─── Message bubble ───────────────────────────────────────────────────────────

class _MessageBubble extends StatefulWidget {
  final MessageEntity message;
  final bool isMine;

  const _MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
  });

  @override
  State<_MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<_MessageBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMine = widget.isMine;
    final msg = widget.message;

    return FadeTransition(
      opacity: _fade,
      child: ScaleTransition(
        scale: _scale,
        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
        child: Align(
          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: EdgeInsets.only(
              top: 2,
              bottom: 2,
              left: isMine ? 60 : 0,
              right: isMine ? 0 : 60,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMine
                  ? AppTheme.primary
                  : (isDark
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFE9E9EB)),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(isMine ? 18 : 4),
                bottomRight: Radius.circular(isMine ? 4 : 18),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: isMine
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  msg.content,
                  style: TextStyle(
                    color: isMine ? Colors.white : scheme.onSurface,
                    fontSize: 15,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatTime(msg.createdAt),
                      style: TextStyle(
                        fontSize: 10,
                        color: isMine
                            ? Colors.white60
                            : const Color(0xFF8E8E93),
                      ),
                    ),
                    if (isMine) ...[
                      const SizedBox(width: 4),
                      _StatusIcon(status: msg.status),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    // Convert to Pakistan Standard Time (UTC+5)
    final pkt = dt.toUtc().add(const Duration(hours: 5));
    final h = pkt.hour;
    final m = pkt.minute.toString().padLeft(2, '0');
    final period = h >= 12 ? 'PM' : 'AM';
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    return '$hour12:$m $period';
  }
}

// ─── Status icon ──────────────────────────────────────────────────────────────

class _StatusIcon extends StatelessWidget {
  final String status;

  const _StatusIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case 'seen':
        return const Icon(
          Icons.done_all_rounded,
          size: 14,
          color: Color(0xFF64D2FF),
        );
      case 'delivered':
        return const Icon(
          Icons.done_all_rounded,
          size: 14,
          color: Colors.white60,
        );
      case 'sent':
        return const Icon(Icons.done_rounded, size: 14, color: Colors.white60);
      case 'sending':
        return const SizedBox(
          width: 11,
          height: 11,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            valueColor: AlwaysStoppedAnimation(Colors.white54),
          ),
        );
      default:
        return const Icon(
          Icons.error_outline_rounded,
          size: 13,
          color: AppTheme.error,
        );
    }
  }
}

// ─── Typing indicator ─────────────────────────────────────────────────────────

class _TypingIndicator extends StatefulWidget {
  final bool isDark;

  const _TypingIndicator({required this.isDark});

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(left: 16, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: widget.isDark
              ? const Color(0xFF2C2C2E)
              : const Color(0xFFE9E9EB),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(18),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            return AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final delay = i * 0.2;
                final t = (_ctrl.value - delay).clamp(0.0, 1.0);
                final bounce = (t < 0.5 ? t * 2 : 2 - t * 2);
                return Container(
                  margin: EdgeInsets.only(
                    left: i > 0 ? 4 : 0,
                    bottom: bounce * 5,
                  ),
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8E8E93),
                    shape: BoxShape.circle,
                  ),
                );
              },
            );
          }),
        ),
      ),
    );
  }
}

// ─── Input bar ────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasText;
  final bool isDark;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;

  const _InputBar({
    required this.controller,
    required this.focusNode,
    required this.hasText,
    required this.isDark,
    required this.onChanged,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF38383A) : const Color(0xFFD1D1D6),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // ── Text input ──────────────────────────────────────────────
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF2C2C2E)
                      : const Color(0xFFF2F2F7),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  onChanged: onChanged,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  style: TextStyle(
                    fontSize: 15,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Message',
                    hintStyle: const TextStyle(
                      color: Color(0xFF8E8E93),
                      fontSize: 15,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    isDense: true,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 8),

            // ── Send button ─────────────────────────────────────────────
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: GestureDetector(
                key: ValueKey(hasText),
                onTap: hasText ? onSend : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasText
                        ? AppTheme.primary
                        : (isDark
                              ? const Color(0xFF2C2C2E)
                              : const Color(0xFFF2F2F7)),
                  ),
                  child: Icon(
                    hasText
                        ? Icons.arrow_upward_rounded
                        : Icons.mic_none_rounded,
                    size: 20,
                    color: hasText ? Colors.white : const Color(0xFF8E8E93),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Avatar widget ────────────────────────────────────────────────────────────

class _AvatarWidget extends StatelessWidget {
  final String name;
  final String? url;
  final double size;

  const _AvatarWidget({required this.name, this.url, required this.size});

  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xFF0A84FF),
      Color(0xFF30D158),
      Color(0xFFFF9F0A),
      Color(0xFFFF453A),
      Color(0xFF64D2FF),
      Color(0xFFBF5AF2),
    ];
    final bg = name.isEmpty
        ? colors[0]
        : colors[name.codeUnitAt(0) % colors.length];

    return CircleAvatar(
      radius: size / 2,
      backgroundImage: url != null ? NetworkImage(url!) : null,
      backgroundColor: bg,
      child: url == null
          ? Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.4,
                fontWeight: FontWeight.w600,
              ),
            )
          : null,
    );
  }
}
