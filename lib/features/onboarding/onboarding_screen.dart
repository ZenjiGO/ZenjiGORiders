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

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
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
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: look.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: look.line),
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
                  _buildAboutPage(app, look),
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
                      dotColor: look.line,
                      dotHeight: 8,
                      dotWidth: 8,
                      expansionFactor: 3,
                    ),
                  ),
                  const SizedBox(height: 24),
                  LoadingButton(
                    text: _currentPage == 0
                        ? app.t('Next', 'Endelea')
                        : app.t('Get Started', 'Anza Sasa'),
                    onPressed: _next,
                    icon: _currentPage == 1
                        ? Icons.arrow_forward_rounded
                        : Icons.arrow_forward_rounded,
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
            color: selected ? look.onAction : look.mist,
          ),
        ),
      ),
    );
  }

  Widget _buildAboutPage(AppProvider app, ZenjiTheme look) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          const SizedBox(height: 12),
          const AppLogo(height: 70, preferLight: true)
              .animate()
              .fadeIn(duration: 600.ms)
              .slideY(begin: -0.2, end: 0),
          const SizedBox(height: 20),
          // Soft island photo — faint, not a dark marketing card.
          ClipRRect(
            borderRadius: BorderRadius.circular(ZenjiMetrics.radiusCard),
            child: SizedBox(
              height: 160,
              width: double.infinity,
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
                          look.card.withValues(alpha: 0.05),
                          look.ink.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    bottom: 14,
                    child: Text(
                      'Zanzibar • Unguja • Pemba',
                      style: ZenjiType.text(
                        size: 14,
                        weight: FontWeight.w700,
                        color: look.card,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ).animate().fadeIn(duration: 650.ms).scale(begin: const Offset(0.98, 0.98)),
          const SizedBox(height: 24),
          Text(
            app.t('Welcome to ZenjiGO', 'Karibu ZenjiGO'),
            textAlign: TextAlign.center,
            style: look.screenTitle.copyWith(fontSize: 26),
          ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2, end: 0),
          const SizedBox(height: 12),
          Text(
            app.t(
              'Your trusted ride partner in Zanzibar. Fast, safe & affordable rides across Unguja & Pemba.',
              'Mshirika wako wa kuaminika wa usafiri Zanzibar. Safari za haraka, salama na nafuu Unguja na Pemba.',
            ),
            textAlign: TextAlign.center,
            style: look.body.copyWith(color: look.mist, height: 1.5, fontSize: 15),
          ).animate().fadeIn(delay: 350.ms),
          const SizedBox(height: 28),
          _featureCard(
            look,
            Icons.two_wheeler_rounded,
            app.t('Boda, Bajaji & Taxi', 'Boda, Bajaji & Teksi'),
            app.t('Choose the ride that fits your trip', 'Chagua usafiri unaofaa safari yako'),
            0,
          ),
          _featureCard(
            look,
            Icons.my_location_rounded,
            app.t('Live Tracking', 'Ufuatiliaji wa Moja kwa Moja'),
            app.t('Track your driver in real-time', 'Fuatilia dereva wako kwa wakati halisi'),
            1,
          ),
          _featureCard(
            look,
            Icons.payments_rounded,
            app.t('Flexible Payments', 'Malipo Rahisi'),
            app.t('Cash, M-Pesa, Airtel, Wallet & more', 'Fedha, M-Pesa, Airtel, Pochi na zaidi'),
            2,
          ),
          _featureCard(
            look,
            Icons.support_agent_rounded,
            app.t('24/7 Support', 'Msaada 24/7'),
            app.t('We are always here for you', 'Tuko hapa kila wakati kwa ajili yako'),
            3,
          ),
        ],
      ),
    );
  }

  Widget _featureCard(
    ZenjiTheme look,
    IconData icon,
    String title,
    String subtitle,
    int index,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: look.card,
        borderRadius: BorderRadius.circular(ZenjiMetrics.radiusRow),
        border: Border.all(color: look.line),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: look.actionWash,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: look.action),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: look.rideName),
                const SizedBox(height: 2),
                Text(subtitle, style: look.meta),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: (400 + index * 100).ms).slideX(begin: 0.1, end: 0);
  }

  Widget _buildPermissionsPage(AppProvider app, ZenjiTheme look) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: look.actionWash,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.security_rounded, size: 44, color: look.action),
          ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
          const SizedBox(height: 24),
          Text(
            app.t('Enable Permissions', 'Ruhusu Ruhusa'),
            style: look.screenTitle.copyWith(fontSize: 26),
          ),
          const SizedBox(height: 10),
          Text(
            app.t(
              'To give you the best experience, we need a few permissions.',
              'Ili kukupa huduma bora, tunahitaji ruhusa chache.',
            ),
            textAlign: TextAlign.center,
            style: look.body.copyWith(color: look.mist),
          ),
          const SizedBox(height: 36),
          _permissionTile(
            look,
            Icons.location_on_rounded,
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
          const SizedBox(height: 14),
          _permissionTile(
            look,
            Icons.notifications_active_rounded,
            app.t('Offers & Updates', 'Ofa na Taarifa'),
            app.t(
              'Receive exclusive promotions, ride updates and news from ZenjiGO.',
              'Pokea ofa maalum, taarifa za safari na habari kutoka ZenjiGO.',
            ),
            _subscribeOffers,
            (v) => setState(() => _subscribeOffers = v),
            false,
          ),
          const SizedBox(height: 24),
          if (!_locationGranted)
            Text(
              app.t('Location is required to continue', 'Mahali inahitajika kuendelea'),
              style: ZenjiType.meta(look.error),
            ),
        ],
      ),
    );
  }

  Widget _permissionTile(
    ZenjiTheme look,
    IconData icon,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
    bool required,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: look.card,
        borderRadius: BorderRadius.circular(ZenjiMetrics.radiusRow),
        border: Border.all(
          color: value ? look.action : look.line,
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
            child: Icon(icon, color: look.action, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: look.rideName),
                    if (required) ...[
                      const SizedBox(width: 6),
                      Text('*', style: TextStyle(color: look.error, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: look.meta.copyWith(height: 1.3)),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: look.action,
            activeThumbColor: look.card,
          ),
        ],
      ),
    );
  }
}
