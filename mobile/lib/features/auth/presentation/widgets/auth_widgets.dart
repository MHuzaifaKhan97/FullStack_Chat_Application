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

class AuthErrorBanner extends StatelessWidget {
  final String message;
  const AuthErrorBanner({super.key, required this.message});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: AppTheme.error.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          color: AppTheme.error,
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: AppTheme.error, fontSize: 13),
          ),
        ),
      ],
    ),
  );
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
