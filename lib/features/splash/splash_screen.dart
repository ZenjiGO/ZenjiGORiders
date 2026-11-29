import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/widgets/loading_button.dart';
import '../../providers/app_provider.dart';
import '../onboarding/onboarding_screen.dart';
import '../auth/login_screen.dart';
import '../home/main_shell.dart';

class _RideSplash {
  final String image;
  final String titleEn;
  final String titleSw;
  final String bodyEn;
  final String bodySw;

  const _RideSplash({
    required this.image,
    required this.titleEn,
    required this.titleSw,
    required this.bodyEn,
    required this.bodySw,
  });
}

const _slides = <_RideSplash>[
  _RideSplash(
    image: 'assets/icons/3d/boda.png',
    titleEn: 'Boda across Stone Town',
    titleSw: 'Boda katika Stone Town',
    bodyEn: 'Weave through the alleys fast — quick pickups for short trips around Unguja.',
    bodySw: 'Pitia vijia kwa haraka — safari fupi za haraka Unguja kote.',
  ),
  _RideSplash(
    image: 'assets/icons/3d/bajaji.png',
    titleEn: 'Bajaji for island days',
    titleSw: 'Bajaji kwa siku za kisiwa',
    bodyEn: 'Room for friends and bags. Comfortable rides between beach, market, and home.',
    bodySw: 'Nafasi kwa marafiki na mizigo. Safari starehe kati ya pwani, soko na nyumbani.',
  ),
  _RideSplash(
    image: 'assets/icons/3d/taxi.png',
    titleEn: 'Taxi when you need space',
    titleSw: 'Teksi unapohitaji nafasi',
    bodyEn: 'Air-conditioned trips across Zanzibar — airport, hotels, and longer journeys.',
    bodySw: 'Safari zenye kiyoyozi Zanzibar kote — uwanja wa ndege, hoteli na safari ndefu.',
  ),
];

/// Full-bleed branded ride intro over Stone Town.
/// Returning users skip the carousel and go straight to login/home.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _pageController = PageController();
  int _page = 0;
  bool _ready = false;
  bool _showIntro = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final app = context.read<AppProvider>();
    // Wait until prefs (and optional /rider/me) finish restoring.
    while (mounted && !app.isReady) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    if (!mounted) return;
    if (!app.onboardingComplete) {
      setState(() {
        _showIntro = true;
        _ready = true;
      });
      return;
    }
    setState(() => _ready = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    _goNext(app);
  }

  void _goNext(AppProvider app) {
    if (_navigated) return;
    _navigated = true;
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
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 450),
      ),
    );
  }

  void _onPrimary() {
    if (_page < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOut,
      );
      return;
    }
    _goNext(context.read<AppProvider>());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = ZenjiTheme.of(context);
    final app = context.watch<AppProvider>();

    if (!_ready) {
      return const Scaffold(backgroundColor: Colors.white, body: SizedBox.expand());
    }

    if (!_showIntro) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Image.asset(
            'assets/logos/logo_light.png',
            height: 72,
            errorBuilder: (_, __, ___) => Text(
              'ZenjiGO',
              style: ZenjiType.screenTitle(look.ink),
            ),
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => _SplashSlide(slide: _slides[i], app: app),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/logos/logo_light.png',
                          height: 36,
                          errorBuilder: (_, __, ___) => const Text(
                            'ZenjiGO',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (_page < _slides.length - 1)
                          TextButton(
                            onPressed: () => _goNext(app),
                            child: Text(
                              app.t('Skip', 'Ruka'),
                              style: ZenjiType.text(
                                size: 14,
                                weight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    SmoothPageIndicator(
                      controller: _pageController,
                      count: _slides.length,
                      effect: ExpandingDotsEffect(
                        activeDotColor: look.action,
                        dotColor: Colors.white.withValues(alpha: 0.35),
                        dotHeight: 8,
                        dotWidth: 8,
                        expansionFactor: 3,
                      ),
                    ),
                    const SizedBox(height: 18),
                    LoadingButton(
                      text: _page < _slides.length - 1
                          ? app.t('Next', 'Endelea')
                          : app.t('Continue', 'Endelea'),
                      onPressed: _onPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashSlide extends StatelessWidget {
  final _RideSplash slide;
  final AppProvider app;

  const _SplashSlide({required this.slide, required this.app});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/zanzibar_stone_town_aerial.jpg',
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1C1915)),
        ),
        // Soft mid wash so the 3D ride stays readable.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.center,
              colors: [
                Colors.black.withValues(alpha: 0.25),
                Colors.transparent,
              ],
            ),
          ),
        ),
        // Bottom gradient for copy.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.15),
                Colors.black.withValues(alpha: 0.72),
                Colors.black.withValues(alpha: 0.92),
              ],
              stops: const [0.35, 0.52, 0.72, 1],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 72, 24, 140),
            child: Column(
              children: [
                const Spacer(flex: 2),
                Image.asset(
                  slide.image,
                  height: 210,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox(height: 210),
                ),
                const Spacer(flex: 3),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.t(slide.titleEn, slide.titleSw),
                        style: ZenjiType.text(
                          size: 28,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ).copyWith(height: 1.15),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        app.t(slide.bodyEn, slide.bodySw),
                        style: ZenjiType.body(Colors.white.withValues(alpha: 0.82))
                            .copyWith(height: 1.45, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
