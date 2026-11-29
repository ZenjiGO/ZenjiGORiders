import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/zenji_theme.dart';
import '../../providers/app_provider.dart';
import '../onboarding/onboarding_screen.dart';
import '../auth/login_screen.dart';
import '../home/main_shell.dart';
import '../../core/theme/zenji_icons.dart';

/// Light brand splash: paper surface, faint beach behind the wordmark,
/// a teal pin drop, and a small road loader.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _dropCtrl;
  late final Animation<double> _dropY;
  late final Animation<double> _pinScale;
  late final Animation<double> _shadowScale;
  late final Animation<double> _shadowOpacity;

  late final AnimationController _rippleCtrl;
  late final AnimationController _glowCtrl;
  late final Animation<double> _glowScale;
  late final AnimationController _roadCtrl;

  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    _dropCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _dropY = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: -230.0, end: 16.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 58,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 16.0, end: -8.0).chain(CurveTween(curve: Curves.easeOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -8.0, end: 0.0).chain(CurveTween(curve: Curves.easeOut)),
        weight: 22,
      ),
    ]).animate(_dropCtrl);

    _pinScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.45, end: 1.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 58,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.14).chain(CurveTween(curve: Curves.easeOut)),
        weight: 14,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.14, end: 0.95).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 14,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.95, end: 1.0).chain(CurveTween(curve: Curves.easeOut)),
        weight: 14,
      ),
    ]).animate(_dropCtrl);

    _shadowScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.25, end: 0.32), weight: 58),
      TweenSequenceItem(
        tween: Tween(begin: 0.32, end: 1.2).chain(CurveTween(curve: Curves.easeOut)),
        weight: 14,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.2, end: 0.92).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 28,
      ),
    ]).animate(_dropCtrl);

    _shadowOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.18), weight: 58),
      TweenSequenceItem(tween: Tween(begin: 0.18, end: 0.38), weight: 14),
      TweenSequenceItem(tween: Tween(begin: 0.38, end: 0.30), weight: 28),
    ]).animate(_dropCtrl);

    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
    _glowScale = Tween<double>(begin: 1.0, end: 1.035).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );

    _roadCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();

    _dropCtrl.forward();
    Future.delayed(const Duration(milliseconds: 560), () {
      if (!mounted) return;
      _rippleCtrl.repeat();
      _glowCtrl.repeat(reverse: true);
    });

    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 3300));
    if (!mounted || _navigated) return;
    _navigated = true;
    final app = context.read<AppProvider>();
    final Widget next;
    if (!app.onboardingComplete) {
      next = const OnboardingScreen();
    } else if (!app.isAuthenticated) {
      next = const LoginScreen();
    } else {
      next = const MainShell();
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => next,
        transitionsBuilder: (_, anim, __, child) {
          return FadeTransition(opacity: anim, child: child);
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  void dispose() {
    _dropCtrl.dispose();
    _rippleCtrl.dispose();
    _glowCtrl.dispose();
    _roadCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = ZenjiTheme.of(context);
    final app = context.watch<AppProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Faint beach only behind the wordmark / pin zone.
          Align(
            alignment: const Alignment(0, -0.28),
            child: IgnorePointer(
              child: SizedBox(
                width: 320,
                height: 320,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: look.sand.withValues(alpha: 0.35),
                  ),
                  child: ClipOval(
                    child: Opacity(
                      opacity: 0.22,
                      child: Image.asset(
                        'assets/images/zanzibar_beach_hero.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 4),

                SizedBox(
                  height: 260,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_dropCtrl, _rippleCtrl, _glowCtrl]),
                    builder: (context, child) {
                      final landed = _dropCtrl.isCompleted;
                      final scale = _pinScale.value * (landed ? _glowScale.value : 1.0);
                      return Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          Positioned(
                            bottom: 18,
                            child: Transform.scale(
                              scale: _shadowScale.value,
                              child: Container(
                                width: 120,
                                height: 22,
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.all(Radius.elliptical(60, 11)),
                                  color: look.ink.withValues(alpha: _shadowOpacity.value * 0.55),
                                ),
                              ),
                            ),
                          ),

                          if (_rippleCtrl.isAnimating)
                            ...List.generate(3, (i) {
                              final offset = i / 3;
                              final t = (_rippleCtrl.value + offset) % 1.0;
                              final w = 40 + t * 170;
                              final h = 14 + t * 26;
                              return Positioned(
                                bottom: 26,
                                child: Opacity(
                                  opacity: (1 - t).clamp(0.0, 1.0) * 0.4,
                                  child: Container(
                                    width: w,
                                    height: h,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.all(Radius.elliptical(w / 2, h / 2)),
                                      border: Border.all(color: look.action, width: 1.4),
                                    ),
                                  ),
                                ),
                              );
                            }),

                          Transform.translate(
                            offset: Offset(0, _dropY.value),
                            child: Transform.scale(
                              scale: scale,
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: landed
                                      ? [
                                          BoxShadow(
                                            color: look.action.withValues(alpha: 0.28),
                                            blurRadius: 28,
                                            spreadRadius: 1,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Image.asset(
                                  'assets/logos/logo_light.png',
                                  width: 148,
                                  height: 148,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => ZIcon(
                                    ZenjiIcons.destination,
                                    size: 120,
                                    color: look.action,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 22),

                RichText(
                  text: TextSpan(
                    style: ZenjiType.text(size: 34, weight: FontWeight.w700, color: look.ink),
                    children: [
                      const TextSpan(text: 'Zenji'),
                      TextSpan(text: 'GO', style: TextStyle(color: look.action)),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(delay: 640.ms, duration: 520.ms)
                    .slideY(begin: 0.35, end: 0, delay: 640.ms, duration: 520.ms, curve: Curves.easeOutCubic),

                const SizedBox(height: 8),

                Text(
                  app.t('RIDE  •  EXPLORE  •  ZANZIBAR', 'SAFARI  •  GUNDUA  •  ZANZIBAR').toUpperCase(),
                  style: ZenjiType.text(
                    size: 12,
                    weight: FontWeight.w600,
                    color: look.mist,
                  ).copyWith(letterSpacing: 2.2),
                )
                    .animate()
                    .fadeIn(delay: 900.ms, duration: 500.ms)
                    .slideY(begin: 0.3, end: 0, delay: 900.ms, duration: 500.ms, curve: Curves.easeOutCubic),

                const Spacer(flex: 3),

                Padding(
                  padding: const EdgeInsets.only(bottom: 40),
                  child: SizedBox(
                    width: 168,
                    height: 30,
                    child: AnimatedBuilder(
                      animation: _roadCtrl,
                      builder: (_, __) => CustomPaint(
                        painter: _RoadLoaderPainter(
                          progress: _roadCtrl.value,
                          ink: look.ink,
                          accent: look.action,
                          card: look.card,
                        ),
                      ),
                    ),
                  ),
                ).animate().fadeIn(delay: 1150.ms, duration: 450.ms),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoadLoaderPainter extends CustomPainter {
  final double progress;
  final Color ink;
  final Color accent;
  final Color card;

  _RoadLoaderPainter({
    required this.progress,
    required this.ink,
    required this.accent,
    required this.card,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final roadY = size.height * 0.72;

    final roadPaint = Paint()
      ..color = ink.withValues(alpha: 0.12)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, roadY), Offset(size.width, roadY), roadPaint);

    final dashPaint = Paint()
      ..color = accent.withValues(alpha: 0.9)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    const dashWidth = 10.0;
    const dashGap = 9.0;
    final shift = progress * (dashWidth + dashGap);
    for (double x = -dashWidth + shift; x < size.width; x += dashWidth + dashGap) {
      canvas.drawLine(Offset(x, roadY), Offset(x + dashWidth * 0.55, roadY), dashPaint);
    }

    final carX = size.width * progress;
    final bob = math.sin(progress * math.pi * 6) * 1.4;
    final carCenter = Offset(carX, roadY - 9 + bob);

    final bodyPaint = Paint()..color = ink;
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: carCenter, width: 26, height: 12),
      const Radius.circular(5),
    );
    canvas.drawRRect(bodyRect, bodyPaint);

    final cabinRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: carCenter.translate(-1, -7), width: 14, height: 8),
      const Radius.circular(3),
    );
    canvas.drawRRect(cabinRect, bodyPaint);

    final wheelPaint = Paint()..color = card;
    canvas.drawCircle(carCenter.translate(-7, 6.5), 3.1, wheelPaint);
    canvas.drawCircle(carCenter.translate(7, 6.5), 3.1, wheelPaint);

    final glowPaint = Paint()
      ..color = accent.withValues(alpha: 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(carCenter, 14, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _RoadLoaderPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.ink != ink ||
      oldDelegate.accent != accent ||
      oldDelegate.card != card;
}
