import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../widgets/auth_widgets.dart';
import '../../../../core/theme/app_theme.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late final AnimationController _bgCtrl;
  late final AnimationController _cardCtrl;
  late final Animation<double> _cardSlide;
  late final Animation<double> _cardFade;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat(reverse: true);
    _cardCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _cardSlide = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutCubic);
    _cardFade = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeIn);
    _cardCtrl.forward();
  }

  @override
  void dispose() {
    _bgCtrl.dispose(); _cardCtrl.dispose();
    _nameCtrl.dispose(); _emailCtrl.dispose(); _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(fit: StackFit.expand, children: [
          AuthAnimatedBg(controller: _bgCtrl, isDark: isDark),
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: size.width > 600 ? size.width * 0.15 : 24, vertical: 24),
              child: Column(children: [
                SizedBox(height: size.height * 0.04),
                Row(children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.06)),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                    ),
                  ),
                  const Spacer(),
                  AnimatedBuilder(
                    animation: _bgCtrl,
                    builder: (_, child) => Transform.rotate(angle: math.sin(_bgCtrl.value * math.pi) * 0.04, child: child),
                    child: Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.primary, Color(0xFF5AC8FA)]),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: AppTheme.primary.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6))],
                      ),
                      child: const Icon(Icons.chat_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ]),
                SizedBox(height: size.height * 0.03),
                AnimatedBuilder(
                  animation: _cardSlide,
                  builder: (_, child) => Transform.translate(offset: Offset(0, 40 * (1 - _cardSlide.value)), child: Opacity(opacity: _cardFade.value, child: child)),
                  child: AuthGlassCard(isDark: isDark, child: Form(
                    key: _formKey,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('Create Account', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('Join the conversation', style: TextStyle(fontSize: 14, color: isDark ? Colors.white38 : const Color(0xFF8E8E93))),
                      const SizedBox(height: 28),
                      AuthStyledField(controller: _nameCtrl, label: 'Full Name', icon: Icons.badge_outlined, isDark: isDark,
                        textInputAction: TextInputAction.next,
                        validator: (v) => v == null || v.trim().length < 2 ? 'Min 2 characters' : null),
                      const SizedBox(height: 14),
                      AuthStyledField(controller: _emailCtrl, label: 'Email', icon: Icons.email_outlined, isDark: isDark,
                        keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next,
                        validator: (v) => v == null || !v.contains('@') ? 'Enter a valid email' : null),
                      const SizedBox(height: 14),
                      Obx(() => AuthStyledField(controller: _passwordCtrl, label: 'Password', icon: Icons.lock_outline_rounded, isDark: isDark,
                        obscureText: auth.obscureRegister.value, textInputAction: TextInputAction.done,
                        onChanged: (v) => auth.updatePasswordStrength(v),
                        onFieldSubmitted: (_) => _submit(auth, context),
                        suffixIcon: IconButton(
                          icon: Icon(auth.obscureRegister.value ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20, color: isDark ? Colors.white38 : Colors.black38),
                          onPressed: () => auth.obscureRegister.toggle()),
                        validator: (v) => v == null || v.length < 8 ? 'Min 8 characters' : null)),
                      const SizedBox(height: 10),
                      Obx(() => _StrengthBar(strength: auth.passwordStrength.value)),
                      const SizedBox(height: 20),
                      Obx(() { final msg = auth.errorMessage.value; return msg.isEmpty ? const SizedBox.shrink() : AuthErrorBanner(message: msg); }),
                      Obx(() => AuthGradientButton(label: 'Create Account', isLoading: auth.isLoading, onTap: () => _submit(auth, context))),
                      const SizedBox(height: 20),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('Already have an account? ', style: TextStyle(color: isDark ? Colors.white54 : const Color(0xFF8E8E93), fontSize: 14)),
                        GestureDetector(
                          onTap: () { auth.errorMessage.value = ''; Get.back(); },
                          child: const Text('Sign In', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w700, fontSize: 14))),
                      ]),
                    ]),
                  )),
                ),
                SizedBox(height: size.height * 0.04),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  void _submit(AuthController auth, BuildContext context) {
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    if (_formKey.currentState!.validate()) {
      auth.register(name: _nameCtrl.text.trim(), password: _passwordCtrl.text, email: _emailCtrl.text.trim());
    }
  }
}

class _StrengthBar extends StatelessWidget {
  final int strength;
  const _StrengthBar({required this.strength});

  @override
  Widget build(BuildContext context) {
    const colors = [Color(0xFFFF453A), Color(0xFFFF9F0A), Color(0xFF30D158)];
    const labels = ['Weak', 'Fair', 'Strong'];
    if (strength == 0) return const SizedBox.shrink();
    final idx = (strength - 1).clamp(0, 2);
    return Row(children: [
      ...List.generate(3, (i) => Expanded(child: Container(
        height: 4, margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
        decoration: BoxDecoration(
          color: i <= idx ? colors[idx] : Colors.grey.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(2)),
      ))),
      const SizedBox(width: 10),
      Text(labels[idx], style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: colors[idx])),
    ]);
  }
}
