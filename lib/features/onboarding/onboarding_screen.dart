import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/utils/location_access.dart';
import '../../providers/app_provider.dart';
import '../auth/login_screen.dart';

/// Brief permissions step after the ride splash intro.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const Color _text = Color(0xFF3A3A3A);
  static const Color _textSoft = Color(0xFF6F6F6F);
  static const Color _line = Color(0xFFE8E8E8);

  bool _locationGranted = false;
  bool _loadingLocation = false;

  Future<void> _requestLocation() async {
    setState(() => _loadingLocation = true);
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
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  Future<void> _continue() async {
    if (!_locationGranted) {
      await _requestLocation();
      if (!_locationGranted) return;
    }
    if (!mounted) return;
    context.read<AppProvider>().completeOnboarding();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const LoginScreen(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 450),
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _langChip(app, look, 'EN', 'en'),
                      _langChip(app, look, 'SW', 'sw'),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: look.actionWash,
                    shape: BoxShape.circle,
                  ),
                  child: ZIcon(ZenjiIcons.destination, size: 34, color: look.action),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                app.t('Allow location', 'Ruhusu eneo'),
                textAlign: TextAlign.center,
                style: ZenjiType.screenTitle(_text).copyWith(fontSize: 26),
              ),
              const SizedBox(height: 10),
              Text(
                app.t(
                  'ZenjiGO needs your location to find nearby drivers and show your pickup on the map.',
                  'ZenjiGO inahitaji eneo lako kupata madereva karibu na kuonyesha mahali pa kuchukuliwa.',
                ),
                textAlign: TextAlign.center,
                style: ZenjiType.body(_textSoft).copyWith(height: 1.45),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _locationGranted ? look.action : _line,
                    width: _locationGranted ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    ZIcon(ZenjiIcons.myLocation, size: 22, color: look.action),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _locationGranted
                            ? app.t('Location enabled', 'Eneo limeruhusiwa')
                            : app.t('Location access', 'Ufikiaji wa eneo'),
                        style: ZenjiType.text(size: 15, weight: FontWeight.w600, color: _text),
                      ),
                    ),
                    if (_loadingLocation)
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.2, color: look.action),
                      )
                    else
                      Switch.adaptive(
                        value: _locationGranted,
                        onChanged: (v) async {
                          if (v) {
                            await _requestLocation();
                          } else {
                            setState(() => _locationGranted = false);
                            context.read<AppProvider>().setLocationGranted(false);
                          }
                        },
                        activeTrackColor: look.action,
                        activeThumbColor: Colors.white,
                      ),
                  ],
                ),
              ),
              const Spacer(),
              if (!_locationGranted)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    app.t('Turn on location to continue', 'Washa eneo kuendelea'),
                    textAlign: TextAlign.center,
                    style: ZenjiType.meta(look.error),
                  ),
                ),
              LoadingButton(
                text: app.t('Get Started', 'Anza Sasa'),
                onPressed: _continue,
                icon: ZenjiIcons.arrowForward,
              ),
            ],
          ),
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
}
