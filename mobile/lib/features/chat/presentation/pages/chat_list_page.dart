import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/chat_controller.dart';
import '../../domain/entities/chat_entity.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/controllers/theme_controller.dart';

final _drawerKey = GlobalKey<ScaffoldState>();

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _listCtrl;

  @override
  void initState() {
    super.initState();
    _listCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _listCtrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final ctrl = Get.find<ChatController>();
        _listCtrl.reset();
        ctrl.loadChats().then((_) {
          if (mounted) _listCtrl.forward();
        });
      }
    });
  }

  @override
  void dispose() {
    _listCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ChatController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      key: _drawerKey,
      backgroundColor: isDark
          ? const Color(0xFF0A0A0F)
          : const Color(0xFFF0F2F8),
      drawer: _AppDrawer(isDark: isDark),
      appBar: _buildAppBar(context, isDark),
      floatingActionButton: _AnimatedFAB(
        onPressed: () => _showNewChatSheet(context, ctrl),
      ),
      body: Obx(() {
        if (ctrl.isLoadingChats.value && ctrl.chats.isEmpty)
          return _buildShimmer(context, isDark);
        if (ctrl.chats.isEmpty) return _buildEmptyState(context, isDark);
        return RefreshIndicator(
          color: AppTheme.primary,
          backgroundColor: isDark ? const Color(0xFF1C1C2E) : Colors.white,
          onRefresh: ctrl.loadChats,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(
              top: 12,
              bottom: MediaQuery.of(context).padding.bottom + 90,
              left: 12,
              right: 12,
            ),
            itemCount: ctrl.chats.length,
            itemBuilder: (ctx, i) {
              final anim = CurvedAnimation(
                parent: _listCtrl,
                curve: Interval(
                  (i * 0.07).clamp(0.0, 0.75),
                  ((i * 0.07) + 0.45).clamp(0.0, 1.0),
                  curve: Curves.easeOutCubic,
                ),
              );
              return FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.15),
                    end: Offset.zero,
                  ).animate(anim),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _ChatTile(chat: ctrl.chats[i]),
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }

  void _showNewChatSheet(BuildContext context, ChatController ctrl) {
    ctrl.searchResults.clear();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NewChatSheet(ctrl: ctrl),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, bool isDark) {
    return AppBar(
      backgroundColor: isDark ? const Color(0xFF0D0D1A) : Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primary, Color(0xFF5AC8FA)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.chat_bubble_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Messages',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1C1C2E) : const Color(0xFFF0F2F8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Obx(() {
              final auth = Get.find<AuthController>();
              final name = auth.currentUser.value?.name ?? '';
              if (name.isEmpty)
                return const Icon(Icons.person_rounded, size: 18);
              const grad = [Color(0xFF0A84FF), Color(0xFF5AC8FA)];
              return Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: grad),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    name[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }),
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            _drawerKey.currentState?.openDrawer();
          },
        ),
        const SizedBox(width: 8),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      Colors.transparent,
                      const Color(0xFF2C2C3E),
                      Colors.transparent,
                    ]
                  : [
                      Colors.transparent,
                      const Color(0xFFDDE0EA),
                      Colors.transparent,
                    ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primary.withValues(alpha: 0.2),
                      const Color(0xFF5AC8FA).withValues(alpha: 0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.15),
                      blurRadius: 28,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.forum_rounded,
                  size: 50,
                  color: AppTheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 26),
            Text(
              'No conversations yet',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Tap New Chat to start\nyour first conversation',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white38 : Colors.black38,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmer(BuildContext context, bool isDark) {
    return ListView.builder(
      itemCount: 7,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _ShimmerTile(isDark: isDark, index: i),
      ),
    );
  }
}

// ─── App Drawer ───────────────────────────────────────────────────────────────

class _AppDrawer extends StatefulWidget {
  final bool isDark;
  const _AppDrawer({required this.isDark});
  @override
  State<_AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<_AppDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final bg = isDark ? const Color(0xFF0D0D1A) : Colors.white;
    return Drawer(
      backgroundColor: bg,
      width: 300,
      child: FadeTransition(
        opacity: _fade,
        child: Column(
          children: [
            // ── Header ────────────────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 24,
                bottom: 28,
                left: 24,
                right: 24,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [const Color(0xFF1A1A2E), const Color(0xFF16213E)]
                      : [const Color(0xFFEEF2FF), const Color(0xFFE8F4FF)],
                ),
              ),
              child: Obx(() {
                final auth = Get.find<AuthController>();
                final user = auth.currentUser.value;
                final name = user?.name ?? '';
                final email = user?.email ?? '';
                const gradients = [
                  [Color(0xFF0A84FF), Color(0xFF5AC8FA)],
                  [Color(0xFFBF5AF2), Color(0xFF9B59B6)],
                  [Color(0xFF30D158), Color(0xFF32ADE6)],
                ];
                final grad =
                    gradients[name.isNotEmpty
                        ? name.codeUnitAt(0) % gradients.length
                        : 0];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () {
                        Get.back();
                        Get.toNamed(AppRoutes.profile);
                      },
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: grad,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: grad[0].withValues(alpha: 0.4),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : '?',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      name.isNotEmpty ? name : 'Loading…',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? Colors.white38
                              : const Color(0xFF8E8E93),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () {
                        Get.back();
                        Get.toNamed(AppRoutes.profile);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: grad,
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: grad[0].withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Edit Profile',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),

            // ── Menu Items ────────────────────────────────────────────────────
            const SizedBox(height: 12),
            _DrawerTile(
              icon: Icons.chat_bubble_rounded,
              label: 'Messages',
              isDark: isDark,
              isActive: true,
              onTap: () => Get.back(),
            ),
            _DrawerTile(
              icon: Icons.person_rounded,
              label: 'My Profile',
              isDark: isDark,
              onTap: () {
                Get.back();
                Get.toNamed(AppRoutes.profile);
              },
            ),
            _ThemeTile(isDark: isDark),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Divider(
                color: isDark
                    ? const Color(0xFF2C2C3E)
                    : const Color(0xFFEEEEF4),
              ),
            ),
            _DrawerTile(
              icon: Icons.logout_rounded,
              label: 'Sign Out',
              isDark: isDark,
              isDestructive: true,
              onTap: () {
                HapticFeedback.mediumImpact();
                Get.find<AuthController>().logout();
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ─── Theme Tile ───────────────────────────────────────────────────────────────

class _ThemeTile extends StatelessWidget {
  final bool isDark;
  const _ThemeTile({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ThemeController>();
    final labels = ['System', 'Light', 'Dark'];
    final icons = [
      Icons.brightness_auto_rounded,
      Icons.light_mode_rounded,
      Icons.dark_mode_rounded,
    ];
    return Obx(() {
      final current = ctrl.modeIndex;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.palette_rounded,
                    size: 20,
                    color: isDark ? Colors.white70 : const Color(0xFF3C3C43),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'Appearance',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white70 : const Color(0xFF3C3C43),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: List.generate(3, (i) {
                final selected = current == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => ctrl.setMode(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: EdgeInsets.only(
                        left: i == 0 ? 0 : 4,
                        right: i == 2 ? 0 : 4,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.primary.withValues(alpha: 0.15)
                            : (isDark
                                  ? const Color(0xFF2C2C3E)
                                  : const Color(0xFFF2F2F7)),
                        borderRadius: BorderRadius.circular(10),
                        border: selected
                            ? Border.all(
                                color: AppTheme.primary.withValues(alpha: 0.6),
                                width: 1.5,
                              )
                            : null,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            icons[i],
                            size: 18,
                            color: selected
                                ? AppTheme.primary
                                : (isDark ? Colors.white38 : Colors.black38),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            labels[i],
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: selected
                                  ? AppTheme.primary
                                  : (isDark ? Colors.white38 : Colors.black38),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      );
    });
  }
}

// ─── Drawer Tile ──────────────────────────────────────────────────────────────

class _DrawerTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isDark;
  final bool isActive;
  final bool isDestructive;
  final VoidCallback onTap;

  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.isDark,
    required this.onTap,
    this.isActive = false,
    this.isDestructive = false,
  });

  @override
  State<_DrawerTile> createState() => _DrawerTileState();
}

class _DrawerTileState extends State<_DrawerTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.isDestructive
        ? AppTheme.error
        : (widget.isActive
              ? AppTheme.primary
              : (widget.isDark ? Colors.white70 : const Color(0xFF3C3C43)));
    return GestureDetector(
      onTapDown: (_) => setState(() => _hover = true),
      onTapUp: (_) {
        setState(() => _hover = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: _hover || widget.isActive
              ? (widget.isDestructive
                    ? AppTheme.error.withValues(alpha: 0.08)
                    : AppTheme.primary.withValues(alpha: 0.1))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(widget.icon, size: 20, color: color),
            const SizedBox(width: 14),
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: widget.isActive ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Animated FAB ─────────────────────────────────────────────────────────────

class _AnimatedFAB extends StatefulWidget {
  final VoidCallback onPressed;
  const _AnimatedFAB({required this.onPressed});
  @override
  State<_AnimatedFAB> createState() => _AnimatedFABState();
}

class _AnimatedFABState extends State<_AnimatedFAB>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.primary, Color(0xFF5AC8FA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.45),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              HapticFeedback.mediumImpact();
              widget.onPressed();
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'New Chat',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Shimmer Tile ─────────────────────────────────────────────────────────────

class _ShimmerTile extends StatefulWidget {
  final bool isDark;
  final int index;
  const _ShimmerTile({required this.isDark, required this.index});
  @override
  State<_ShimmerTile> createState() => _ShimmerTileState();
}

class _ShimmerTileState extends State<_ShimmerTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.isDark ? const Color(0xFF14141F) : Colors.white;
    final shimmer = widget.isDark
        ? const Color(0xFF2C2C3E)
        : const Color(0xFFEEF0F6);
    const widths = [180.0, 220.0, 150.0, 200.0, 160.0, 190.0, 140.0];
    final w = widths[widget.index % widths.length];
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: widget.isDark ? 0.25 : 0.04,
              ),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Color.lerp(base, shimmer, _anim.value),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 13,
                    width: w,
                    decoration: BoxDecoration(
                      color: Color.lerp(base, shimmer, _anim.value),
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 11,
                    width: w * 0.65,
                    decoration: BoxDecoration(
                      color: Color.lerp(base, shimmer, _anim.value),
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              height: 10,
              width: 38,
              decoration: BoxDecoration(
                color: Color.lerp(base, shimmer, _anim.value),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Chat Tile ────────────────────────────────────────────────────────────────

class _ChatTile extends StatefulWidget {
  final ChatEntity chat;
  const _ChatTile({required this.chat});
  @override
  State<_ChatTile> createState() => _ChatTileState();
}

class _ChatTileState extends State<_ChatTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _pressAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _pressAnim = CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final myId = SecureStorageService.cachedUserId;
    final other =
        (myId != null
            ? widget.chat.participants.firstWhereOrNull((p) => p.id != myId)
            : null) ??
        widget.chat.participants.first;
    final lastMsg = widget.chat.lastMessage;
    final hasUnread = widget.chat.unreadCount > 0;

    return AnimatedBuilder(
      animation: _pressAnim,
      builder: (_, child) => Transform.scale(
        scale: 1.0 - (_pressAnim.value * 0.025),
        child: child,
      ),
      child: GestureDetector(
        onTapDown: (_) => _pressCtrl.forward(),
        onTapUp: (_) {
          _pressCtrl.reverse();
          HapticFeedback.selectionClick();
          Get.find<ChatController>().openChat(widget.chat.id);
          Get.toNamed(
            AppRoutes.chat,
            arguments: {'chatId': widget.chat.id, 'chat': widget.chat},
          );
        },
        onTapCancel: () => _pressCtrl.reverse(),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF14141F) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: hasUnread
                ? Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.35),
                    width: 1.2,
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.3)
                    : Colors.black.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Stack(
                children: [
                  Hero(
                    tag: 'avatar_${widget.chat.id}',
                    child: _Avatar(
                      name: other.name,
                      url: other.avatar,
                      size: 54,
                    ),
                  ),
                  if (other.isOnline)
                    Positioned(
                      bottom: 1,
                      right: 1,
                      child: Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          color: AppTheme.accent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF14141F)
                                : Colors.white,
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.accent.withValues(alpha: 0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            other.name,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: hasUnread
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  letterSpacing: -0.2,
                                ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (lastMsg != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: hasUnread
                                ? BoxDecoration(
                                    color: AppTheme.primary.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  )
                                : null,
                            child: Text(
                              _formatTime(lastMsg.createdAt),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: hasUnread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: hasUnread
                                    ? AppTheme.primary
                                    : (isDark
                                          ? Colors.white38
                                          : Colors.black38),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            lastMsg?.content ?? 'No messages yet',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: hasUnread
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: hasUnread
                                  ? (isDark ? Colors.white70 : Colors.black87)
                                  : (isDark ? Colors.white38 : Colors.black45),
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (hasUnread) ...[
                          const SizedBox(width: 8),
                          Container(
                            constraints: const BoxConstraints(minWidth: 24),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppTheme.primary, Color(0xFF5AC8FA)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primary.withValues(
                                    alpha: 0.45,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              widget.chat.unreadCount > 99
                                  ? '99+'
                                  : '${widget.chat.unreadCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    // Convert to Pakistan Standard Time (UTC+5)
    final pkt = dt.toUtc().add(const Duration(hours: 5));
    final nowPkt = DateTime.now().toUtc().add(const Duration(hours: 5));
    final diff = DateTime(
      nowPkt.year,
      nowPkt.month,
      nowPkt.day,
    ).difference(DateTime(pkt.year, pkt.month, pkt.day)).inDays;
    if (diff == 0) {
      final h = pkt.hour;
      final m = pkt.minute.toString().padLeft(2, '0');
      final period = h >= 12 ? 'PM' : 'AM';
      final hour12 = h % 12 == 0 ? 12 : h % 12;
      return '$hour12:$m $period';
    }
    if (diff == 1) return 'Yesterday';
    if (diff < 7) {
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return days[pkt.weekday - 1];
    }
    return '${pkt.day}/${pkt.month}/${pkt.year % 100}';
  }
}

// ─── New Chat Sheet ───────────────────────────────────────────────────────────

class _NewChatSheet extends StatefulWidget {
  final ChatController ctrl;
  const _NewChatSheet({required this.ctrl});
  @override
  State<_NewChatSheet> createState() => _NewChatSheetState();
}

class _NewChatSheetState extends State<_NewChatSheet> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPad = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D1A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 50,
            spreadRadius: -5,
          ),
        ],
      ),
      padding: EdgeInsets.only(bottom: bottomPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 14),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF3A3A4E) : const Color(0xFFDDE0EA),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primary, Color(0xFF5AC8FA)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.person_add_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'New Conversation',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1C1C2E)
                          : const Color(0xFFF0F2F8),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: isDark ? Colors.white60 : Colors.black45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1C1C2E)
                    : const Color(0xFFF0F2F8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                textInputAction: TextInputAction.search,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 15,
                ),
                decoration: InputDecoration(
                  hintText: 'Search by name\u2026',
                  hintStyle: TextStyle(
                    color: isDark ? Colors.white38 : Colors.black38,
                    fontSize: 15,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppTheme.primary,
                  ),
                  suffixIcon: Obx(
                    () => widget.ctrl.isSearching.value
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.primary,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                onChanged: (v) => widget.ctrl.searchUsers(v),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: Obx(() {
              final results = widget.ctrl.searchResults;
              final error = widget.ctrl.searchError.value;
              final searching = widget.ctrl.isSearching.value;

              if (results.isEmpty && !searching) {
                return Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        error.isNotEmpty
                            ? Icons.wifi_off_rounded
                            : Icons.person_search_rounded,
                        size: 56,
                        color: error.isNotEmpty
                            ? AppTheme.error.withValues(alpha: 0.5)
                            : (isDark ? Colors.white12 : Colors.black12),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        error.isNotEmpty ? error : 'Find people to chat with',
                        style: TextStyle(
                          color: error.isNotEmpty
                              ? AppTheme.error
                              : (isDark ? Colors.white38 : Colors.black38),
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }
              return ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(
                  vertical: 4,
                  horizontal: 12,
                ),
                itemCount: results.length,
                itemBuilder: (_, i) {
                  final user = results[i];
                  return _UserResultTile(
                    user: user,
                    isDark: isDark,
                    onTap: () => widget.ctrl.startChatWith(user),
                  );
                },
              );
            }),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _UserResultTile extends StatefulWidget {
  final dynamic user;
  final bool isDark;
  final VoidCallback onTap;
  const _UserResultTile({
    required this.user,
    required this.isDark,
    required this.onTap,
  });
  @override
  State<_UserResultTile> createState() => _UserResultTileState();
}

class _UserResultTileState extends State<_UserResultTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) =>
            Transform.scale(scale: 1 - _ctrl.value * 0.02, child: child),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: widget.isDark ? const Color(0xFF14141F) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: widget.isDark ? 0.25 : 0.05,
                ),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Stack(
                children: [
                  _Avatar(name: user.name, url: user.avatar, size: 48),
                  if (user.isOnline)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: AppTheme.accent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: widget.isDark
                                ? const Color(0xFF14141F)
                                : Colors.white,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.isOnline ? '\u25cf Online' : (user.email ?? ''),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: user.isOnline
                            ? AppTheme.accent
                            : (widget.isDark ? Colors.white38 : Colors.black38),
                        fontWeight: user.isOnline
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Avatar ───────────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final String name;
  final String? url;
  final double size;

  const _Avatar({required this.name, this.url, this.size = 54});

  static const _gradients = [
    [Color(0xFF0A84FF), Color(0xFF5AC8FA)],
    [Color(0xFF30D158), Color(0xFF34C759)],
    [Color(0xFFFF9F0A), Color(0xFFFFD60A)],
    [Color(0xFFFF453A), Color(0xFFFF375F)],
    [Color(0xFFBF5AF2), Color(0xFF9B59B6)],
    [Color(0xFF64D2FF), Color(0xFF5AC8FA)],
    [Color(0xFFFF6B6B), Color(0xFFEE5A24)],
    [Color(0xFF32ADE6), Color(0xFF0A84FF)],
  ];

  @override
  Widget build(BuildContext context) {
    final idx = name.isEmpty ? 0 : name.codeUnitAt(0) % _gradients.length;
    final grad = _gradients[idx];
    if (url != null) {
      return ClipOval(
        child: Image.network(
          url!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildInitials(grad),
        ),
      );
    }
    return _buildInitials(grad);
  }

  Widget _buildInitials(List<Color> grad) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: grad,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: grad[0].withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.38,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
