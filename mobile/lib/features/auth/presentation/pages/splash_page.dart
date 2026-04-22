import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../../../../core/theme/app_theme.dart';

// ─── App Brand Constants ───────────────────────────────────────────────────────
const String kAppName = 'NexChat';
const String kAppTagline = 'Simple. Fast. Secure.';
const Color _primary = AppTheme.primary;
const Color _secondary = Color(0xFF5AC8FA);

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late final AnimationController _master;
  late final AnimationController _particles;
  late final AnimationController _iconPulse;
  bool _iconPressed = false;

  final List<AnimationController> _letterCtrls = [];

  late final Animation<double> _bgFade;
  late final Animation<double> _iconScale;
  late final Animation<double> _iconFade;
  late final Animation<double> _iconSlide;
  late final Animation<double> _taglineFade;
  late final Animation<double> _taglineSlide;
  late final Animation<double> _dotsFade;

  final List<_Particle> _particleList = List.generate(
    18,
    (i) => _Particle.random(i),
  );

  @override
  void initState() {
    super.initState();

    _master = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _particles = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _iconPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 1.0,
      upperBound: 1.08,
    )..repeat(reverse: true);

    _bgFade = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.0, 0.3, curve: Curves.easeIn),
    );
    _iconScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _master,
        curve: const Interval(0.05, 0.55, curve: Curves.elasticOut),
      ),
    );
    _iconFade = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.05, 0.35, curve: Curves.easeIn),
    );
    _iconSlide = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(
        parent: _master,
        curve: const Interval(0.05, 0.45, curve: Curves.easeOutCubic),
      ),
    );
    _taglineFade = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.75, 1.0, curve: Curves.easeIn),
    );
    _taglineSlide = Tween<double>(begin: 12, end: 0).animate(
      CurvedAnimation(
        parent: _master,
        curve: const Interval(0.75, 1.0, curve: Curves.easeOutCubic),
      ),
    );
    _dotsFade = CurvedAnimation(
      parent: _master,
      curve: const Interval(0.9, 1.0, curve: Curves.easeIn),
    );

    for (int i = 0; i < kAppName.length; i++) {
      _letterCtrls.add(
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 500),
        ),
      );
    }

    _master.addListener(() {
      for (int i = 0; i < kAppName.length; i++) {
        final start = 0.40 + i * 0.038;
        if (_master.value >= start &&
            !_letterCtrls[i].isAnimating &&
            _letterCtrls[i].value == 0) {
          _letterCtrls[i].forward();
        }
      }
    });

    _master.forward().then((_) => Get.find<AuthController>().checkAuthStatus());
  }

  @override
  void dispose() {
    _master.dispose();
    _particles.dispose();
    _iconPulse.dispose();
    for (final c in _letterCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _onIconTap() {
    HapticFeedback.mediumImpact();
    _iconPulse.forward(from: 0);
  }

  void _onIconPressDown() {
    setState(() => _iconPressed = true);
    HapticFeedback.lightImpact();
  }

  void _onIconPressUp() => setState(() => _iconPressed = false);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconSize = size.width * 0.26;

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_master, _particles, _iconPulse]),
        builder: (context, child) {
          return Container(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        Color.lerp(
                          const Color(0xFF0A0A0F),
                          const Color(0xFF0D1B2A),
                          _bgFade.value,
                        )!,
                        const Color(0xFF0A0A0F),
                      ]
                    : [
                        Color.lerp(
                          const Color(0xFFFFFFFF),
                          const Color(0xFFE8F4FF),
                          _bgFade.value,
                        )!,
                        const Color(0xFFF0F0FF),
                      ],
              ),
            ),
            child: Stack(
              children: [
                // Floating particles
                ..._particleList.map(
                  (p) => p.build(size, _particles.value, isDark),
                ),

                // Glow blob
                Positioned(
                  left: size.width / 2 - iconSize * 1.1,
                  top: size.height * 0.32 - iconSize * 0.8,
                  child: Opacity(
                    opacity: _iconFade.value * 0.5,
                    child: Container(
                      width: iconSize * 2.2,
                      height: iconSize * 2.2,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            _primary.withValues(alpha: 0.35),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                Positioned.fill(
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Spacer(flex: 3),

                        // ── Interactive icon ──────────────────────────────────
                        Transform.translate(
                          offset: Offset(0, _iconSlide.value),
                          child: Opacity(
                            opacity: _iconFade.value,
                            child: Transform.scale(
                              scale:
                                  _iconScale.value *
                                  (_iconPressed ? 0.92 : _iconPulse.value),
                              child: GestureDetector(
                                onTap: _onIconTap,
                                onTapDown: (_) => _onIconPressDown(),
                                onTapUp: (_) => _onIconPressUp(),
                                onTapCancel: _onIconPressUp,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 120),
                                  width: iconSize,
                                  height: iconSize,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [_primary, _secondary],
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      iconSize * 0.28,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: _primary.withValues(
                                          alpha: _iconPressed ? 0.25 : 0.55,
                                        ),
                                        blurRadius: _iconPressed ? 18 : 38,
                                        spreadRadius: _iconPressed ? 0 : 4,
                                        offset: Offset(
                                          0,
                                          _iconPressed ? 4 : 14,
                                        ),
                                      ),
                                      BoxShadow(
                                        color: _secondary.withValues(
                                          alpha: 0.18,
                                        ),
                                        blurRadius: 60,
                                        spreadRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Positioned(
                                        top: 0,
                                        left: 0,
                                        right: 0,
                                        height: iconSize * 0.5,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.vertical(
                                              top: Radius.circular(
                                                iconSize * 0.28,
                                              ),
                                            ),
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.white.withValues(
                                                  alpha: 0.22,
                                                ),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.chat_bubble_rounded,
                                        color: Colors.white,
                                        size: iconSize * 0.48,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.2,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: size.height * 0.038),

                        // ── App name — letter stagger ─────────────────────────
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(kAppName.length, (i) {
                            return AnimatedBuilder(
                              animation: _letterCtrls[i],
                              builder: (context2, child2) {
                                final v = _letterCtrls[i].value.clamp(0.0, 1.0);
                                final elastic = Curves.elasticOut.transform(v);
                                final slide = Curves.easeOutCubic.transform(v);
                                return Transform.translate(
                                  offset: Offset(0, 22 * (1 - slide)),
                                  child: Opacity(
                                    opacity: v,
                                    child: Transform.scale(
                                      scale: 0.5 + 0.5 * elastic,
                                      child: ShaderMask(
                                        blendMode: BlendMode.srcIn,
                                        shaderCallback: (b) =>
                                            const LinearGradient(
                                              colors: [_primary, _secondary],
                                            ).createShader(b),
                                        child: Text(
                                          kAppName[i],
                                          style: TextStyle(
                                            fontSize: size.width * 0.115,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -1.5,
                                            height: 1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          }),
                        ),

                        SizedBox(height: size.height * 0.014),

                        // ── Tagline ───────────────────────────────────────────
                        Transform.translate(
                          offset: Offset(0, _taglineSlide.value),
                          child: Opacity(
                            opacity: _taglineFade.value,
                            child: Text(
                              kAppTagline,
                              style: TextStyle(
                                fontSize: 13,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? Colors.white38
                                    : const Color(0xFF8E8E93),
                              ),
                            ),
                          ),
                        ),

                        const Spacer(flex: 3),

                        // ── Loading indicator ─────────────────────────────────
                        Opacity(
                          opacity: _dotsFade.value,
                          child: Obx(() {
                            final isLoading =
                                Get.find<AuthController>().isLoading;
                            return AnimatedOpacity(
                              opacity: isLoading ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 300),
                              child: const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation(_primary),
                                ),
                              ),
                            );
                          }),
                        ),

                        SizedBox(height: size.height * 0.06),
                      ],
                    ),
                  ),
                ),
                // ── end Positioned.fill ──
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─── Particle ─────────────────────────────────────────────────────────────────

class _Particle {
  final double x;
  final double startY;
  final double size;
  final double speed;
  final double opacity;
  final double driftX;

  const _Particle({
    required this.x,
    required this.startY,
    required this.size,
    required this.speed,
    required this.opacity,
    required this.driftX,
  });

  factory _Particle.random(int seed) {
    final r = math.Random(seed * 17 + 3);
    return _Particle(
      x: r.nextDouble(),
      startY: r.nextDouble(),
      size: 3.0 + r.nextDouble() * 5,
      speed: 0.3 + r.nextDouble() * 0.7,
      opacity: 0.06 + r.nextDouble() * 0.14,
      driftX: (r.nextDouble() - 0.5) * 0.04,
    );
  }

  Widget build(Size screen, double t, bool isDark) {
    final phase = (t * speed + startY) % 1.0;
    final py = screen.height * (1.0 - phase);
    final px = screen.width * (x + driftX * math.sin(t * math.pi * 2));
    final fade = phase < 0.1
        ? phase / 0.1
        : phase > 0.85
        ? (1.0 - phase) / 0.15
        : 1.0;
    return Positioned(
      left: px - size / 2,
      top: py - size / 2,
      child: Opacity(
        opacity: opacity * fade,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark ? _secondary : _primary,
          ),
        ),
      ),
    );
  }
}
