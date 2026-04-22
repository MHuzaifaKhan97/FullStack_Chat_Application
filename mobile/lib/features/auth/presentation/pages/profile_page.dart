import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../../../../core/theme/app_theme.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;
  late final AnimationController _headerCtrl;
  late final AnimationController _formCtrl;
  late final Animation<double> _avatarScale;
  late final Animation<double> _formSlide;

  bool _editing = false;

  @override
  void initState() {
    super.initState();
    final auth = Get.find<AuthController>();
    _nameCtrl = TextEditingController(text: auth.currentUser.value?.name ?? '');
    _bioCtrl = TextEditingController(text: auth.currentUser.value?.bio ?? '');

    _headerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _formCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _avatarScale = CurvedAnimation(
      parent: _headerCtrl,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
    );
    _formSlide = CurvedAnimation(parent: _formCtrl, curve: Curves.easeOutCubic);

    _headerCtrl.forward();
    Future.delayed(
      const Duration(milliseconds: 300),
      () => _formCtrl.forward(),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    _headerCtrl.dispose();
    _formCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.mediumImpact();
    final auth = Get.find<AuthController>();
    final ok = await auth.updateProfile(
      name: _nameCtrl.text.trim(),
      bio: _bioCtrl.text.trim(),
    );
    if (ok && mounted) {
      setState(() => _editing = false);
      _showSnack('Profile updated!', success: true);
    } else if (mounted) {
      _showSnack(auth.profileError.value, success: false);
    }
  }

  void _showSnack(String msg, {required bool success}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              success ? Icons.check_circle_rounded : Icons.error_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: success ? AppTheme.accent : AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0A0A0F)
          : const Color(0xFFF0F2F8),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context, isDark),
          SliverToBoxAdapter(
            child: AnimatedBuilder(
              animation: _formSlide,
              builder: (_, child) => Transform.translate(
                offset: Offset(0, 40 * (1 - _formSlide.value)),
                child: Opacity(opacity: _formSlide.value, child: child),
              ),
              child: _buildForm(context, isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, bool isDark) {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      stretch: true,
      backgroundColor: isDark ? const Color(0xFF0D0D1A) : Colors.white,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.black.withValues(alpha: 0.06),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
        ),
        onPressed: () => Get.back(),
      ),
      actions: [
        Obx(() {
          final saving = Get.find<AuthController>().isSavingProfile.value;
          if (_editing) {
            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton(
                onPressed: saving ? null : _save,
                style: TextButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                ),
                child: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Save',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: () => setState(() => _editing = true),
              style: TextButton.styleFrom(
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
                foregroundColor: isDark ? Colors.white : Colors.black87,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
              ),
              child: const Text(
                'Edit',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          );
        }),
      ],
      flexibleSpace: FlexibleSpaceBar(background: _buildHeader(isDark)),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Background gradient
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? [const Color(0xFF0D0D1A), const Color(0xFF1A1A2E)]
                  : [const Color(0xFFEEF2FF), const Color(0xFFF0F2F8)],
            ),
          ),
        ),
        // Floating orbs
        Positioned(
          top: -40,
          right: -40,
          child: _Orb(
            color: AppTheme.primary.withValues(alpha: 0.15),
            size: 160,
          ),
        ),
        Positioned(
          top: 80,
          left: -30,
          child: _Orb(
            color: const Color(0xFF5AC8FA).withValues(alpha: 0.1),
            size: 120,
          ),
        ),
        // Avatar + name
        Positioned(
          bottom: 24,
          left: 0,
          right: 0,
          child: ScaleTransition(
            scale: _avatarScale,
            child: Column(
              children: [
                Obx(() {
                  final user = Get.find<AuthController>().currentUser.value;
                  final name = user?.name ?? '';
                  return _GradientAvatar(name: name, size: 90);
                }),
                const SizedBox(height: 14),
                Obx(() {
                  final user = Get.find<AuthController>().currentUser.value;
                  return Column(
                    children: [
                      Text(
                        user?.name ?? 'Loading…',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1C1C1E),
                          letterSpacing: -0.5,
                        ),
                      ),
                      if ((user?.email ?? '').isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          user!.email!,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? Colors.white38
                                : const Color(0xFF8E8E93),
                          ),
                        ),
                      ],
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildForm(BuildContext context, bool isDark) {
    final cardColor = isDark ? const Color(0xFF14141F) : Colors.white;
    final dividerColor = isDark
        ? const Color(0xFF2C2C3E)
        : const Color(0xFFEEEEF4);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Info card ──────────────────────────────────────────────
            _SectionHeader(title: 'PROFILE INFO', isDark: isDark),
            const SizedBox(height: 10),
            _InfoCard(
              isDark: isDark,
              cardColor: cardColor,
              dividerColor: dividerColor,
              children: [
                _FieldTile(
                  icon: Icons.person_rounded,
                  label: 'Full Name',
                  controller: _nameCtrl,
                  isDark: isDark,
                  editing: _editing,
                  validator: (v) => v == null || v.trim().length < 2
                      ? 'Min 2 characters'
                      : null,
                ),
                Divider(height: 1, color: dividerColor, indent: 56),
                _FieldTile(
                  icon: Icons.edit_note_rounded,
                  label: 'Bio',
                  controller: _bioCtrl,
                  isDark: isDark,
                  editing: _editing,
                  hint: 'Add a short bio…',
                  maxLines: 3,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // ── Account card ───────────────────────────────────────────
            _SectionHeader(title: 'ACCOUNT', isDark: isDark),
            const SizedBox(height: 10),
            Obx(() {
              final user = Get.find<AuthController>().currentUser.value;
              return _InfoCard(
                isDark: isDark,
                cardColor: cardColor,
                dividerColor: dividerColor,
                children: [
                  _StaticTile(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: user?.email ?? '—',
                    isDark: isDark,
                  ),
                  Divider(height: 1, color: dividerColor, indent: 56),
                  _StaticTile(
                    icon: Icons.phone_outlined,
                    label: 'Phone',
                    value: user?.phone ?? '—',
                    isDark: isDark,
                  ),
                ],
              );
            }),

            const SizedBox(height: 24),

            // ── Danger zone ────────────────────────────────────────────
            _SectionHeader(title: 'SESSION', isDark: isDark),
            const SizedBox(height: 10),
            _InfoCard(
              isDark: isDark,
              cardColor: cardColor,
              dividerColor: dividerColor,
              children: [
                _ActionTile(
                  icon: Icons.logout_rounded,
                  label: 'Sign Out',
                  color: AppTheme.error,
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    Get.find<AuthController>().logout();
                  },
                ),
              ],
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ─── Gradient Avatar ──────────────────────────────────────────────────────────

class _GradientAvatar extends StatelessWidget {
  final String name;
  final double size;

  const _GradientAvatar({required this.name, required this.size});

  static const _gradients = [
    [Color(0xFF0A84FF), Color(0xFF5AC8FA)],
    [Color(0xFF30D158), Color(0xFF32ADE6)],
    [Color(0xFFBF5AF2), Color(0xFFFF375F)],
    [Color(0xFFFF9F0A), Color(0xFFFF6B35)],
    [Color(0xFF64D2FF), Color(0xFF0A84FF)],
  ];

  @override
  Widget build(BuildContext context) {
    final idx = name.isNotEmpty ? name.codeUnitAt(0) % _gradients.length : 0;
    final colors = _gradients[idx];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: colors[0].withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, 8),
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

// ─── Orb ─────────────────────────────────────────────────────────────────────

class _Orb extends StatelessWidget {
  final Color color;
  final double size;
  const _Orb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ─── Section Header ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final bool isDark;
  const _SectionHeader({required this.title, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: isDark ? Colors.white38 : const Color(0xFF8E8E93),
        ),
      ),
    );
  }
}

// ─── Info Card ────────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final bool isDark;
  final Color cardColor;
  final Color dividerColor;
  final List<Widget> children;

  const _InfoCard({
    required this.isDark,
    required this.cardColor,
    required this.dividerColor,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(children: children),
      ),
    );
  }
}

// ─── Field Tile ───────────────────────────────────────────────────────────────

class _FieldTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final TextEditingController controller;
  final bool isDark;
  final bool editing;
  final String? hint;
  final int maxLines;
  final String? Function(String?)? validator;

  const _FieldTile({
    required this.icon,
    required this.label,
    required this.controller,
    required this.isDark,
    required this.editing,
    this.hint,
    this.maxLines = 1,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppTheme.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white38 : const Color(0xFF8E8E93),
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                if (editing)
                  TextFormField(
                    controller: controller,
                    maxLines: maxLines,
                    validator: validator,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                    ),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: TextStyle(
                        color: isDark ? Colors.white30 : Colors.black26,
                      ),
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                  )
                else
                  Text(
                    controller.text.isEmpty ? (hint ?? '—') : controller.text,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: controller.text.isEmpty
                          ? (isDark ? Colors.white30 : Colors.black26)
                          : (isDark ? Colors.white : const Color(0xFF1C1C1E)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Static Tile ──────────────────────────────────────────────────────────────

class _StaticTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  const _StaticTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppTheme.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white38 : const Color(0xFF8E8E93),
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: value == '—'
                        ? (isDark ? Colors.white30 : Colors.black26)
                        : (isDark ? Colors.white : const Color(0xFF1C1C1E)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Action Tile ──────────────────────────────────────────────────────────────

class _ActionTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(widget.icon, size: 18, color: widget.color),
              ),
              const SizedBox(width: 14),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: widget.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
