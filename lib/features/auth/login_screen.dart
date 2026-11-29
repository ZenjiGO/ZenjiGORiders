import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../services/push_service.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/widgets/loading_button.dart';
import '../../models/user_model.dart';
import '../../providers/app_provider.dart';
import '../../core/api/api_client.dart';
import '../../core/api/rider_api.dart';
import '../home/main_shell.dart';
import 'signup_screen.dart';
import '../../core/theme/zenji_icons.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  /// Soft charcoal — readable without full black.
  static const Color _text = Color(0xFF3A3A3A);
  static const Color _textSoft = Color(0xFF6F6F6F);
  static const Color _line = Color(0xFFE8E8E8);

  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  String _countryCode = '+255';
  bool _usePhone = true;
  bool _otpSent = false;
  bool _loading = false;
  int _countdown = 0;

  final List<Map<String, String>> _countries = [
    {'name': 'Tanzania', 'code': '+255', 'flag': 'TZ'},
    {'name': 'Kenya', 'code': '+254', 'flag': 'KE'},
    {'name': 'Uganda', 'code': '+256', 'flag': 'UG'},
    {'name': 'Rwanda', 'code': '+250', 'flag': 'RW'},
    {'name': 'Burundi', 'code': '+257', 'flag': 'BI'},
    {'name': 'Mozambique', 'code': '+258', 'flag': 'MZ'},
    {'name': 'Malawi', 'code': '+265', 'flag': 'MW'},
    {'name': 'Zambia', 'code': '+260', 'flag': 'ZM'},
    {'name': 'South Africa', 'code': '+27', 'flag': 'ZA'},
    {'name': 'Nigeria', 'code': '+234', 'flag': 'NG'},
    {'name': 'Ghana', 'code': '+233', 'flag': 'GH'},
    {'name': 'United Kingdom', 'code': '+44', 'flag': 'GB'},
    {'name': 'United States', 'code': '+1', 'flag': 'US'},
    {'name': 'India', 'code': '+91', 'flag': 'IN'},
    {'name': 'UAE', 'code': '+971', 'flag': 'AE'},
    {'name': 'Germany', 'code': '+49', 'flag': 'DE'},
    {'name': 'France', 'code': '+33', 'flag': 'FR'},
    {'name': 'China', 'code': '+86', 'flag': 'CN'},
    {'name': 'Canada', 'code': '+1', 'flag': 'CA'},
    {'name': 'Australia', 'code': '+61', 'flag': 'AU'},
  ];

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  String? _phoneNumber() {
    final local = _phoneController.text.trim().replaceAll(RegExp(r'\D'), '');
    if (local.length < 7) return null;
    final national = local.startsWith('0') ? local.substring(1) : local;
    if (national.length < 7) return null;
    return '$_countryCode$national';
  }

  Future<void> _sendOtp() async {
    final app = context.read<AppProvider>();
    final email = _emailController.text.trim().toLowerCase();
    final phone = _phoneNumber();
    if (_usePhone && phone == null) {
      _showSnack(app.t('Enter a valid phone number', 'Ingiza nambari sahihi ya simu'));
      return;
    }
    if (!_usePhone && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showSnack(app.t('Enter a valid email address', 'Ingiza barua pepe sahihi'));
      return;
    }
    setState(() => _loading = true);
    try {
      if (_usePhone) {
        await RiderApi.sendOtp(phone: phone);
      } else {
        await RiderApi.sendOtp(email: email);
      }
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _countdown = 60;
      });
      _startCountdown();
      _showSnack(_usePhone
          ? app.t('Verification code sent by SMS', 'Nambari ya uthibitisho imetumwa kwa SMS')
          : app.t('Verification code sent to your email', 'Nambari ya uthibitisho imetumwa kwenye barua pepe yako'));
    } catch (e) {
      if (mounted) _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startCountdown() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted || _countdown <= 0) return false;
      setState(() => _countdown--);
      return _countdown > 0;
    });
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.trim().length != 6) {
      _showSnack(context.read<AppProvider>().t('Enter the 6-digit OTP', 'Ingiza OTP ya tarakimu 6'));
      return;
    }
    setState(() => _loading = true);
    try {
      final data = await RiderApi.verifyOtp(
        _otpController.text.trim(),
        phone: _usePhone ? _phoneNumber() : null,
        email: _usePhone ? null : _emailController.text.trim().toLowerCase(),
      );
      await ApiClient.saveTokens(data);
      final user = UserModel.fromJson(Map<String, dynamic>.from(data['user'] ?? {}));
      await context.read<AppProvider>().login(user);
      await PushService.instance.init();
      await PushService.instance.registerTokenNow();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (_) => false,
      );
    } catch (e) {
      if (mounted) _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showCountryPicker() {
    final look = ZenjiTheme.of(context);
    final searchCtrl = TextEditingController();
    List<Map<String, String>> filtered = List.from(_countries);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(ZenjiMetrics.radiusSheet)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return DraggableScrollableSheet(
              initialChildSize: 0.7,
              minChildSize: 0.5,
              maxChildSize: 0.9,
              expand: false,
              builder: (_, scrollCtrl) {
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        controller: searchCtrl,
                        style: ZenjiType.body(_text),
                        decoration: InputDecoration(
                          labelText: context.read<AppProvider>().t('Search country', 'Tafuta nchi'),
                          prefixIcon: const ZIcon.field(ZenjiIcons.search, color: _textSoft),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _line),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: look.action, width: 1.5),
                          ),
                        ),
                        onChanged: (q) {
                          setModal(() {
                            filtered = _countries
                                .where((c) =>
                                    c['name']!.toLowerCase().contains(q.toLowerCase()) ||
                                    c['code']!.contains(q))
                                .toList();
                          });
                        },
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollCtrl,
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final c = filtered[i];
                          final selected = c['code'] == _countryCode;
                          return ListTile(
                            leading: Text(c['flag']!, style: const TextStyle(fontSize: 28)),
                            title: Text(c['name']!, style: ZenjiType.body(_text)),
                            trailing: Text(
                              c['code']!,
                              style: ZenjiType.text(
                                size: 14,
                                weight: FontWeight.w600,
                                color: selected ? look.action : _textSoft,
                              ),
                            ),
                            selected: selected,
                            selectedTileColor: look.actionWash,
                            onTap: () {
                              setState(() => _countryCode = c['code']!);
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _loginMethodSwitch(AppProvider app, ZenjiTheme look) {
    Widget option(String label, bool selected, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? look.action : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: ZenjiType.text(
                size: 14,
                weight: FontWeight.w700,
                color: selected ? Colors.white : _textSoft,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(ZenjiMetrics.radiusRow),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          option(app.t('Phone', 'Simu'), _usePhone, () => setState(() => _usePhone = true)),
          option(app.t('Email', 'Barua pepe'), !_usePhone, () => setState(() => _usePhone = false)),
        ],
      ),
    );
  }

  /// Standard outlined field — same look as before, just normal form chrome.
  InputDecoration _fieldDecoration({
    required String label,
    String? hint,
    Widget? prefixIcon,
    Widget? prefix,
  }) {
    final look = ZenjiTheme.of(context);
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon == null ? null : Center(child: prefixIcon),
      prefixIconConstraints: ZIcon.fieldConstraints,
      prefix: prefix,
      labelStyle: ZenjiType.body(_textSoft),
      hintStyle: ZenjiType.body(_textSoft),
      floatingLabelStyle: ZenjiType.body(_text),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: look.action, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: look.error),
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 48),
              Text(
                _otpSent
                    ? app.t('Verify OTP', 'Thibitisha OTP')
                    : app.t('Welcome Back', 'Karibu Tena'),
                textAlign: TextAlign.center,
                style: ZenjiType.screenTitle(_text).copyWith(fontSize: 26),
              ).animate().fadeIn(delay: 100.ms),
              const SizedBox(height: 8),
              Text(
                _otpSent
                    ? (_usePhone
                        ? app.t(
                            'Enter the verification code sent by SMS',
                            'Ingiza nambari ya uthibitisho iliyotumwa kwa SMS',
                          )
                        : app.t(
                            'Enter the verification code sent to your email',
                            'Ingiza nambari ya uthibitisho iliyotumwa kwenye barua pepe yako',
                          ))
                    : (_usePhone
                        ? app.t(
                            'Sign in with your phone number',
                            'Ingia kwa nambari ya simu',
                          )
                        : app.t(
                            'Sign in with your email',
                            'Ingia kwa barua pepe',
                          )),
                textAlign: TextAlign.center,
                style: ZenjiType.body(_textSoft),
              ),
              const SizedBox(height: 28),
              if (!_otpSent) ...[
                _loginMethodSwitch(app, look),
                const SizedBox(height: 18),
                if (_usePhone)
                  TextField(
                    controller: _phoneController,
                    style: ZenjiType.body(_text),
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _fieldDecoration(
                      label: app.t('Phone number', 'Nambari ya simu'),
                      hint: '7XX XXX XXX',
                      prefixIcon: const ZIcon.field(ZenjiIcons.phone, color: _textSoft),
                      prefix: GestureDetector(
                        onTap: _showCountryPicker,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _countryCode,
                                style: ZenjiType.text(
                                  size: 15,
                                  weight: FontWeight.w600,
                                  color: _text,
                                ),
                              ),
                              const ZIcon(
                                ZenjiIcons.arrowDown,
                                color: _textSoft,
                                size: 14,
                                strokeWidth: ZIcon.fieldStroke,
                              ),
                              Container(
                                width: 1,
                                height: 18,
                                margin: const EdgeInsets.only(left: 4),
                                color: _line,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  TextField(
                    controller: _emailController,
                    style: ZenjiType.body(_text),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    decoration: _fieldDecoration(
                      label: app.t('Email address', 'Barua pepe'),
                      hint: 'name@example.com',
                      prefixIcon: const ZIcon.field(ZenjiIcons.email, color: _textSoft),
                    ),
                  ),
                const SizedBox(height: 28),
                LoadingButton(
                  text: app.t('Send OTP', 'Tuma OTP'),
                  isLoading: _loading,
                  onPressed: _sendOtp,
                  icon: ZenjiIcons.send,
                ).animate().fadeIn(delay: 450.ms),
              ] else ...[
                PinCodeTextField(
                  appContext: context,
                  length: 6,
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  animationType: AnimationType.scale,
                  textStyle: ZenjiType.text(size: 18, weight: FontWeight.w600, color: _text),
                  pinTheme: PinTheme(
                    shape: PinCodeFieldShape.box,
                    borderRadius: BorderRadius.circular(12),
                    fieldHeight: 52,
                    fieldWidth: 48,
                    activeFillColor: Colors.white,
                    inactiveFillColor: Colors.white,
                    selectedFillColor: look.actionWash,
                    activeColor: look.action,
                    inactiveColor: _line,
                    selectedColor: look.action,
                  ),
                  enableActiveFill: true,
                  onCompleted: (_) => _verifyOtp(),
                  onChanged: (_) {},
                ).animate().fadeIn().scale(begin: const Offset(0.9, 0.9)),
                const SizedBox(height: 16),
                Center(
                  child: _countdown > 0
                      ? Text(
                          app.t('Resend in $_countdown s', 'Tuma tena baada ya $_countdown s'),
                          style: ZenjiType.meta(_textSoft),
                        )
                      : TextButton(
                          onPressed: () {
                            setState(() {
                              _otpSent = false;
                              _otpController.clear();
                            });
                          },
                          child: Text(
                            app.t('Resend OTP', 'Tuma OTP tena'),
                            style: ZenjiType.text(size: 14, weight: FontWeight.w600, color: look.action),
                          ),
                        ),
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  text: app.t('Verify & Continue', 'Thibitisha & Endelea'),
                  isLoading: _loading,
                  onPressed: _verifyOtp,
                  icon: ZenjiIcons.checkOutline,
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _otpSent = false;
                    _otpController.clear();
                  }),
                  child: Text(
                    _usePhone
                        ? app.t('Change number', 'Badilisha nambari')
                        : app.t('Change email', 'Badilisha barua pepe'),
                    style: ZenjiType.body(_textSoft),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    app.t("Don't have an account? ", 'Huna akaunti? '),
                    style: ZenjiType.body(_textSoft),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SignupScreen()),
                      );
                    },
                    child: Text(
                      app.t('Sign Up', 'Jisajili'),
                      style: ZenjiType.text(size: 14, weight: FontWeight.w700, color: look.action),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
