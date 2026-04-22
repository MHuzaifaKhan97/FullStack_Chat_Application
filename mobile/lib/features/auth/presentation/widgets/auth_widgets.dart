import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

// ─── Animated Background ──────────────────────────────────────────────────────

class AuthAnimatedBg extends StatelessWidget {
  final AnimationController controller;
  final bool isDark;
  const AuthAnimatedBg({
    super.key,
    required this.controller,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        final t = controller.value;
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      const Color(0xFF0A0A0F),
                      Color.lerp(
                        const Color(0xFF0D0D2E),
                        const Color(0xFF1A0A2E),
                        t,
                      )!,
                    ]
                  : [
                      Color.lerp(
                        const Color(0xFFEEF2FF),
                        const Color(0xFFE8F4FF),
                        t,
                      )!,
                      const Color(0xFFF8F0FF),
                    ],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -80 + 30 * math.sin(t * math.pi),
                left: -60 + 20 * math.cos(t * math.pi),
                child: AuthBlob(
                  color: AppTheme.primary.withValues(
                    alpha: isDark ? 0.12 : 0.08,
                  ),
                  size: 280,
                ),
              ),
              Positioned(
                bottom: -60 + 25 * math.cos(t * math.pi),
                right: -80 + 20 * math.sin(t * math.pi),
                child: AuthBlob(
                  color: const Color(
                    0xFF5AC8FA,
                  ).withValues(alpha: isDark ? 0.1 : 0.07),
                  size: 260,
                ),
              ),
              Positioned(
                top: size.height * 0.4 + 20 * math.sin(t * math.pi * 1.5),
                left: size.width * 0.6,
                child: AuthBlob(
                  color: const Color(
                    0xFFBF5AF2,
                  ).withValues(alpha: isDark ? 0.08 : 0.05),
                  size: 180,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AuthBlob extends StatelessWidget {
  final Color color;
  final double size;
  const AuthBlob({super.key, required this.color, required this.size});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

// ─── Glass Card ───────────────────────────────────────────────────────────────

class AuthGlassCard extends StatelessWidget {
  final bool isDark;
  final Widget child;
  const AuthGlassCard({super.key, required this.isDark, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: isDark
          ? Colors.white.withValues(alpha: 0.05)
          : Colors.white.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(28),
      border: Border.all(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.9),
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
          blurRadius: 30,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: child,
  );
}

// ─── Styled Field ─────────────────────────────────────────────────────────────

class AuthStyledField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool isDark;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final void Function(String)? onFieldSubmitted;
  final void Function(String)? onChanged;
  final Widget? suffixIcon;

  const AuthStyledField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    required this.isDark,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onFieldSubmitted,
    this.onChanged,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    obscureText: obscureText,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    validator: validator,
    onFieldSubmitted: onFieldSubmitted,
    onChanged: onChanged,
    style: TextStyle(
      color: isDark ? Colors.white : const Color(0xFF1C1C1E),
      fontSize: 15,
    ),
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isDark
          ? Colors.white.withValues(alpha: 0.07)
          : const Color(0xFFF2F3F8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.error, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      isDense: true,
    ),
  );
}

// ─── Error Banner ─────────────────────────────────────────────────────────────

class AuthErrorBanner extends StatefulWidget {
  final String message;
  final VoidCallback? onDismiss;
  const AuthErrorBanner({super.key, required this.message, this.onDismiss});

  @override
  State<AuthErrorBanner> createState() => _AuthErrorBannerState();
}

class _AuthErrorBannerState extends State<AuthErrorBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _slide = Tween<double>(
      begin: -10,
      end: 0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, _slide.value),
        child: Opacity(opacity: _fade.value, child: child),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isDark
              ? AppTheme.error.withValues(alpha: 0.10)
              : AppTheme.error.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.error.withValues(alpha: 0.22)),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left accent bar
              Container(
                width: 4,
                decoration: const BoxDecoration(
                  color: AppTheme.error,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(14),
                    bottomLeft: Radius.circular(14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Icon bubble
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppTheme.error.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.error_rounded,
                    color: AppTheme.error,
                    size: 17,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Message
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    widget.message,
                    style: TextStyle(
                      color: isDark
                          ? AppTheme.error.withValues(alpha: 0.9)
                          : const Color(0xFFBB1D15),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              // Dismiss
              if (widget.onDismiss != null)
                GestureDetector(
                  onTap: widget.onDismiss,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: AppTheme.error.withValues(alpha: 0.55),
                    ),
                  ),
                )
              else
                const SizedBox(width: 14),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Validation Helpers ───────────────────────────────────────────────────────

final _emailRegex = RegExp(
  r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
);
final _phoneRegex = RegExp(r'^\+?[0-9]{7,15}$');

/// Used on the Login page — accepts either email or phone number.
String? validateEmailOrPhone(String? v) {
  if (v == null || v.trim().isEmpty) return 'Enter your email or phone number';
  final val = v.trim();
  if (val.contains('@')) {
    if (!_emailRegex.hasMatch(val)) return 'Enter a valid email address';
  } else {
    if (!_phoneRegex.hasMatch(val.replaceAll(' ', ''))) {
      return 'Enter a valid phone number';
    }
  }
  return null;
}

/// Used on the Register page — strict email only.
String? validateEmail(String? v) {
  if (v == null || v.trim().isEmpty) return 'Enter your email address';
  if (!_emailRegex.hasMatch(v.trim())) return 'Enter a valid email address';
  return null;
}

/// Shared password validator.
String? validatePassword(String? v) {
  if (v == null || v.isEmpty) return 'Enter your password';
  if (v.length < 8) return 'Password must be at least 8 characters';
  return null;
}

/// Full name validator.
String? validateName(String? v) {
  if (v == null || v.trim().isEmpty) return 'Enter your full name';
  if (v.trim().length < 2) return 'Name must be at least 2 characters';
  if (v.trim().length > 50) return 'Name must be under 50 characters';
  return null;
}

// ─── Gradient Button ──────────────────────────────────────────────────────────

class AuthGradientButton extends StatefulWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onTap;
  const AuthGradientButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onTap,
  });
  @override
  State<AuthGradientButton> createState() => _AuthGradientButtonState();
}

class _AuthGradientButtonState extends State<AuthGradientButton> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        if (!widget.isLoading) widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.isLoading
                  ? [Colors.grey.shade400, Colors.grey.shade500]
                  : [AppTheme.primary, const Color(0xFF5AC8FA)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: widget.isLoading
                ? []
                : [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.4),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Center(
            child: widget.isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : Text(
                    widget.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
