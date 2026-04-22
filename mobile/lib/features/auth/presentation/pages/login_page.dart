import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../widgets/auth_widgets.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/keyboard_dismissable.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _identifierCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late final AnimationController _bgCtrl;
  late final AnimationController _cardCtrl;
  late final Animation<double> _cardSlide;
  late final Animation<double> _cardFade;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
    _cardCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _cardSlide = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutCubic);
    _cardFade = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeIn);
    _cardCtrl.forward();
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _cardCtrl.dispose();
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: KeyboardDismissable(
        child: Stack(
          fit: StackFit.expand,
          children: [
            AuthAnimatedBg(controller: _bgCtrl, isDark: isDark),
            SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: size.width > 600 ? size.width * 0.15 : 24,
                  vertical: 24,
                ),
                child: Column(
                  children: [
                    SizedBox(height: size.height * 0.07),
                    AnimatedBuilder(
                      animation: _bgCtrl,
                      builder: (_, child) => Transform.rotate(
                        angle: math.sin(_bgCtrl.value * math.pi) * 0.04,
                        child: child,
                      ),
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppTheme.primary, Color(0xFF5AC8FA)],
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withValues(alpha: 0.45),
                              blurRadius: 28,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.chat_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                      ),
                    ),
                    SizedBox(height: size.height * 0.04),
                    AnimatedBuilder(
                      animation: _cardSlide,
                      builder: (_, child) => Transform.translate(
                        offset: Offset(0, 40 * (1 - _cardSlide.value)),
                        child: Opacity(opacity: _cardFade.value, child: child),
                      ),
                      child: AuthGlassCard(
                        isDark: isDark,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Welcome back',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Sign in to continue chatting',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark
                                      ? Colors.white38
                                      : const Color(0xFF8E8E93),
                                ),
                              ),
                              const SizedBox(height: 28),
                              AuthStyledField(
                                controller: _identifierCtrl,
                                label: 'Email or Phone',
                                icon: Icons.person_outline_rounded,
                                isDark: isDark,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                validator: validateEmailOrPhone,
                              ),
                              const SizedBox(height: 14),
                              Obx(
                                () => AuthStyledField(
                                  controller: _passwordCtrl,
                                  label: 'Password',
                                  icon: Icons.lock_outline_rounded,
                                  isDark: isDark,
                                  obscureText: auth.obscureLogin.value,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) =>
                                      _submit(auth, context),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      auth.obscureLogin.value
                                          ? Icons.visibility_off_rounded
                                          : Icons.visibility_rounded,
                                      size: 20,
                                      color: isDark
                                          ? Colors.white38
                                          : Colors.black38,
                                    ),
                                    onPressed: () => auth.obscureLogin.toggle(),
                                  ),
                                  validator: validatePassword,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Obx(() {
                                final msg = auth.errorMessage.value;
                                return msg.isEmpty
                                    ? const SizedBox.shrink()
                                    : AuthErrorBanner(
                                        message: msg,
                                        onDismiss: () =>
                                            auth.errorMessage.value = '',
                                      );
                              }),
                              Obx(
                                () => AuthGradientButton(
                                  label: 'Sign In',
                                  isLoading: auth.isLoading,
                                  onTap: () => _submit(auth, context),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "Don't have an account? ",
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white54
                                          : const Color(0xFF8E8E93),
                                      fontSize: 14,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      auth.errorMessage.value = '';
                                      Get.toNamed(AppRoutes.register);
                                    },
                                    child: const Text(
                                      'Register',
                                      style: TextStyle(
                                        color: AppTheme.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: size.height * 0.04),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submit(AuthController auth, BuildContext context) {
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    if (_formKey.currentState!.validate()) {
      auth.login(
        identifier: _identifierCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
    }
  }
}
