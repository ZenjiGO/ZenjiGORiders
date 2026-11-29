import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/utils/location_access.dart';
import '../../providers/app_provider.dart';
import '../auth/login_screen.dart';
import '../../core/theme/zenji_icons.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const Color _text = Color(0xFF3A3A3A);
  static const Color _textSoft = Color(0xFF6F6F6F);
  static const Color _line = Color(0xFFE8E8E8);

  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _locationGranted = false;
  bool _subscribeOffers = true;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _requestLocation() async {
    try {
      final position = await requestPickupPosition(context);
      if (!mounted) return;
      if (position == null) {
        setState(() => _locationGranted = false);
        context.read<AppProvider>().setLocationGranted(false);
        return;
      }
      setState(() => _locationGranted = true);
      context.read<AppProvider>().setLocationGranted(true);
      context.read<AppProvider>().setCurrentLocation(
        lat: position.latitude,
        lng: position.longitude,
        address:
            'Current Location (${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)})',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _locationGranted = false);
      context.read<AppProvider>().setLocationGranted(false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  void _next() {
    if (_currentPage < 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      return;
    }
    if (!_locationGranted) {
      _requestLocation();
      return;
    }
    context.read<AppProvider>().completeOnboarding();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const LoginScreen(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Row(
                children: [
                  if (_currentPage > 0)
                    IconButton(
                      onPressed: () => _pageController.previousPage(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeInOut,
                      ),
                      icon: const ZIcon(ZenjiIcons.arrowBackIos, size: 18, color: _text),
                    )
                  else
                    const SizedBox(width: 48),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _line),
                    ),
                    child: Row(
                      children: [
                        _langChip(app, look, 'EN', 'en'),
                        _langChip(app, look, 'SW', 'sw'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  _buildWelcomePage(app, look),
                  _buildPermissionsPage(app, look),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  SmoothPageIndicator(
                    controller: _pageController,
                    count: 2,
                    effect: ExpandingDotsEffect(
                      activeDotColor: look.action,
                      dotColor: _line,
                      dotHeight: 8,
                      dotWidth: 8,
                      expansionFactor: 3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  LoadingButton(
                    text: _currentPage == 0
                        ? app.t('Next', 'Endelea')
                        : app.t('Get Started', 'Anza Sasa'),
                    onPressed: _next,
                    icon: ZenjiIcons.arrowForward,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _langChip(AppProvider app, ZenjiTheme look, String label, String code) {
    final selected = app.locale.languageCode == code;
    return GestureDetector(
      onTap: () => app.setLocale(Locale(code)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? look.action : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: ZenjiType.text(
            size: 13,
            weight: FontWeight.w600,
            color: selected ? Colors.white : _textSoft,
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomePage(AppProvider app, ZenjiTheme look) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppLogo(height: 56, preferLight: true)
              .animate()
              .fadeIn(duration: 500.ms)
              .slideY(begin: -0.15, end: 0),
          const SizedBox(height: 20),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/zanzibar_beach_hero.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => ColoredBox(color: look.sand),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.05),
                          Colors.black.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Text(
                      app.t('Ride across Zanzibar', 'Safiri Zanzibar'),
                      style: ZenjiType.text(
                        size: 16,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ).animate().fadeIn(duration: 550.ms).scale(begin: const Offset(0.98, 0.98)),

          const SizedBox(height: 28),
          Text(
            app.t('Welcome to ZenjiGO', 'Karibu ZenjiGO'),
            style: ZenjiType.screenTitle(_text).copyWith(fontSize: 28),
          ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.15, end: 0),
          const SizedBox(height: 10),
          Text(
            app.t(
              'Your trusted ride partner in Zanzibar. Fast, safe & affordable rides across Unguja & Pemba.',
              'Mshirika wako wa kuaminika wa usafiri Zanzibar. Safari za haraka, salama na nafuu Unguja na Pemba.',
            ),
            style: ZenjiType.body(_textSoft).copyWith(height: 1.5, fontSize: 15),
          ).animate().fadeIn(delay: 250.ms),

          const SizedBox(height: 28),
          _featureRow(
            look,
            ZenjiIcons.boda,
            app.t('Boda, Bajaji & Taxi', 'Boda, Bajaji & Teksi'),
            app.t('Choose the ride that fits your trip', 'Chagua usafiri unaofaa safari yako'),
            0,
          ),
          _featureRow(
            look,
            ZenjiIcons.myLocation,
            app.t('Live Tracking', 'Ufuatiliaji wa Moja kwa Moja'),
            app.t('Track your driver in real-time', 'Fuatilia dereva wako kwa wakati halisi'),
            1,
          ),
          _featureRow(
            look,
            ZenjiIcons.cash,
            app.t('Flexible Payments', 'Malipo Rahisi'),
            app.t('Cash, M-Pesa, Airtel, Wallet & more', 'Fedha, M-Pesa, Airtel, Pochi na zaidi'),
            2,
          ),
          _featureRow(
            look,
            ZenjiIcons.support,
            app.t('24/7 Support', 'Msaada 24/7'),
            app.t('We are always here for you', 'Tuko hapa kila wakati kwa ajili yako'),
            3,
          ),
        ],
      ),
    );
  }

  Widget _featureRow(
    ZenjiTheme look,
    ZenjiIconData icon,
    String title,
    String subtitle,
    int index,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: look.actionWash,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ZIcon(icon, color: look.action, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: ZenjiType.text(size: 15, weight: FontWeight.w700, color: _text),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: ZenjiType.meta(_textSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: (350 + index * 80).ms).slideX(begin: 0.06, end: 0);
  }

  Widget _buildPermissionsPage(AppProvider app, ZenjiTheme look) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: look.actionWash,
                shape: BoxShape.circle,
                border: Border.all(color: _line),
              ),
              child: ZIcon(Icons.shield_outlined, size: 40, color: look.action),
            ).animate().scale(duration: 450.ms, curve: Curves.easeOutBack),
          ),
          const SizedBox(height: 24),
          Text(
            app.t('Enable Permissions', 'Ruhusu Ruhusa'),
            textAlign: TextAlign.center,
            style: ZenjiType.screenTitle(_text).copyWith(fontSize: 26),
          ),
          const SizedBox(height: 10),
          Text(
            app.t(
              'To give you the best experience, we need a few permissions.',
              'Ili kukupa huduma bora, tunahitaji ruhusa chache.',
            ),
            textAlign: TextAlign.center,
            style: ZenjiType.body(_textSoft).copyWith(height: 1.45),
          ),
          const SizedBox(height: 32),
          _permissionTile(
            look,
            ZenjiIcons.destination,
            app.t('Location Access', 'Ufikiaji wa Mahali'),
            app.t(
              'Required to find nearby drivers and show your position on the map.',
              'Inahitajika kupata madereva karibu na kuonyesha nafasi yako kwenye ramani.',
            ),
            _locationGranted,
            (v) async {
              if (v == true) {
                await _requestLocation();
              } else {
                setState(() => _locationGranted = false);
                if (mounted) context.read<AppProvider>().setLocationGranted(false);
              }
            },
            true,
          ),
          const SizedBox(height: 12),
          _permissionTile(
            look,
            ZenjiIcons.notificationsActive,
            app.t('Offers & Updates', 'Ofa na Taarifa'),
            app.t(
              'Receive exclusive promotions, ride updates and news from ZenjiGO.',
              'Pokea ofa maalum, taarifa za safari na habari kutoka ZenjiGO.',
            ),
            _subscribeOffers,
            (v) => setState(() => _subscribeOffers = v),
            false,
          ),
          const SizedBox(height: 20),
          if (!_locationGranted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: look.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: look.error.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  ZIcon(Icons.info_outline_rounded, size: 18, color: look.error),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      app.t('Location is required to continue', 'Mahali inahitajika kuendelea'),
                      style: ZenjiType.meta(look.error),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _permissionTile(
    ZenjiTheme look,
    ZenjiIconData icon,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
    bool required,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: value ? look.action : _line,
          width: value ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: look.actionWash,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ZIcon(icon, color: look.action, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: ZenjiType.text(size: 15, weight: FontWeight.w700, color: _text),
                      ),
                    ),
                    if (required) ...[
                      const SizedBox(width: 4),
                      Text('*', style: TextStyle(color: look.error, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: ZenjiType.meta(_textSoft).copyWith(height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: look.action,
            activeThumbColor: Colors.white,
          ),
        ],
      ),
    );
  }
}
