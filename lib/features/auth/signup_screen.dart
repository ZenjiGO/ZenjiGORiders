import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/constants/location_data.dart';
import '../../core/widgets/places_autocomplete_field.dart';
import '../../models/user_model.dart';
import '../../core/api/api_client.dart';
import '../../core/api/rider_api.dart';
import '../../providers/app_provider.dart';
import '../home/main_shell.dart';
import '../payments/payment_methods_screen.dart';
import '../../core/theme/zenji_icons.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  static const Color _text = Color(0xFF3A3A3A);
  static const Color _textSoft = Color(0xFF6F6F6F);
  static const Color _line = Color(0xFFE8E8E8);

  bool _loading = false;
  bool _otpSent = false;
  int _countdown = 0;
  Timer? _countdownTimer;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _islandCtrl = TextEditingController();
  final _regionCtrl = TextEditingController();
  String _countryCode = '+255';

  String? _island;
  String? _region;
  double? _homeLat;
  double? _homeLng;
  String? _homeAddress;
  String? _district;
  String? _ward;

  final List<Map<String, String>> _countries = [
    {'name': 'Tanzania', 'code': '+255', 'flag': 'TZ'},
    {'name': 'Kenya', 'code': '+254', 'flag': 'KE'},
    {'name': 'Uganda', 'code': '+256', 'flag': 'UG'},
    {'name': 'Rwanda', 'code': '+250', 'flag': 'RW'},
    {'name': 'United Kingdom', 'code': '+44', 'flag': 'GB'},
    {'name': 'United States', 'code': '+1', 'flag': 'US'},
    {'name': 'India', 'code': '+91', 'flag': 'IN'},
    {'name': 'UAE', 'code': '+971', 'flag': 'AE'},
    {'name': 'Germany', 'code': '+49', 'flag': 'DE'},
    {'name': 'South Africa', 'code': '+27', 'flag': 'ZA'},
  ];

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _islandCtrl.dispose();
    _regionCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final name = _nameCtrl.text.trim();
    final local = _phoneCtrl.text.trim().replaceAll(RegExp(r'\D'), '');
    final normalizedLocal = local.startsWith('0') ? local.substring(1) : local;
    final phone = '$_countryCode$normalizedLocal';
    final email = _emailCtrl.text.trim().toLowerCase();

    if (name.isEmpty || normalizedLocal.length < 7) {
      _snack(context.read<AppProvider>().t(
            'Please enter your full name and a valid phone number',
            'Ingiza jina kamili na nambari sahihi ya simu',
          ));
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _snack(context.read<AppProvider>().t('Enter a valid email address', 'Ingiza barua pepe sahihi'));
      return;
    }

    setState(() => _loading = true);
    try {
      await RiderApi.sendOtp(phone: phone, email: email);
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _countdown = 60;
      });
      _startCountdown();
      _snack(context.read<AppProvider>().t(
            'Verification code sent by SMS',
            'Nambari ya uthibitisho imetumwa kwa SMS',
          ));
    } catch (e) {
      if (mounted) _snack(_errorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _countdown <= 1) {
        t.cancel();
        if (mounted) setState(() => _countdown = 0);
        return;
      }
      setState(() => _countdown--);
    });
  }

  String _errorText(Object error) {
    final text = error.toString().replaceFirst('Exception: ', '').trim();
    return text.isEmpty ? 'Request failed. Please try again.' : text;
  }

  Future<void> _verifyAndNext() async {
    final code = _otpCtrl.text.trim();
    if (code.length < 4 || code.length > 8 || !RegExp(r'^\d+$').hasMatch(code)) {
      _snack(context.read<AppProvider>().t('Enter the verification code', 'Ingiza nambari ya uthibitisho'));
      return;
    }
    final local = _phoneCtrl.text.trim().replaceAll(RegExp(r'\D'), '');
    final normalizedLocal = local.startsWith('0') ? local.substring(1) : local;
    final phone = '$_countryCode$normalizedLocal';
    final email = _emailCtrl.text.trim().toLowerCase();

    setState(() => _loading = true);
    try {
      final data = await RiderApi.verifyOtp(
        code,
        phone: phone,
        email: email,
        fullName: _nameCtrl.text.trim(),
        island: _islandCtrl.text.trim(),
        region: _regionCtrl.text.trim(),
      );
      await ApiClient.saveTokens(data);
      final rawUser = data['user'] ?? data['rider'];
      if (rawUser is! Map) {
        throw Exception(
          'OTP verified but the server did not return a rider account. Please contact support.',
        );
      }
      final user = UserModel.fromJson(Map<String, dynamic>.from(rawUser));
      await context.read<AppProvider>().login(user);
      if (!mounted) return;
      await _saveRegistrationAsHome();

      _countdownTimer?.cancel();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PaymentMethodsScreen(onSkip: _goHome, onComplete: _goHome),
        ),
      );
    } catch (e) {
      if (mounted) _snack(_errorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _completeSignup({bool skipPayment = false}) async {
    if (_island == null || _region == null || _district == null || _ward == null) {
      _snack(context.read<AppProvider>().t('Please select full location', 'Chagua mahali kamili'));
      return;
    }
    setState(() => _loading = true);
    try {
      final r = await ApiClient.request('PATCH', '/rider/me', body: {
        'fullName': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        'island': _island,
        'region': _region,
        'district': _district,
        'ward': _ward,
      });
      final user = UserModel.fromJson(Map<String, dynamic>.from(r['data'] ?? {}));
      await context.read<AppProvider>().login(user);
      if (!mounted) return;
      await _saveRegistrationAsHome();

      setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _snack(e.toString().replaceFirst('Exception: ', ''));
      }
      return;
    }
    if (skipPayment) {
      _goHome();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PaymentMethodsScreen(onSkip: _goHome, onComplete: _goHome),
        ),
      );
    }
  }

  Future<void> _saveRegistrationAsHome() async {
    try {
      var addr = (_homeAddress ?? _regionCtrl.text.trim());
      if (addr.isEmpty) {
        addr = [_region, _district, _ward, _island]
            .where((e) => e != null && e.toString().trim().isNotEmpty)
            .map((e) => e.toString().trim())
            .join(', ');
      }
      if (addr.isEmpty) return;

      double? lat = _homeLat;
      double? lng = _homeLng;
      if (lat == null || lng == null) {
        try {
          final results = await locationFromAddress('$addr, Tanzania');
          if (results.isNotEmpty) {
            lat = results.first.latitude;
            lng = results.first.longitude;
          }
        } catch (_) {}
      }
      if (lat == null || lng == null) return;

      await context.read<AppProvider>().addSavedLocation(
        SavedLocationModel(
          id: '',
          label: 'Home',
          address: addr,
          lat: lat,
          lng: lng,
          region: _regionCtrl.text.trim().isNotEmpty ? _regionCtrl.text.trim() : (_region ?? ''),
          island: _islandCtrl.text.trim().isNotEmpty ? _islandCtrl.text.trim() : (_island ?? ''),
          district: _district ?? '',
          ward: _ward ?? '',
        ),
      );
    } catch (_) {
      // Non-fatal: account is still created
    }
  }

  void _goHome() {
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const MainShell(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
      (_) => false,
    );
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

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
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _line),
      ),
    );
  }

  void _showSearchablePicker({
    required String title,
    required List<String> items,
    required ValueChanged<String> onSelect,
  }) {
    final look = ZenjiTheme.of(context);
    final searchCtrl = TextEditingController();
    List<String> filtered = List.from(items);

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
              initialChildSize: 0.6,
              minChildSize: 0.4,
              maxChildSize: 0.9,
              expand: false,
              builder: (_, sc) {
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(2)),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            title,
                            style: ZenjiType.text(size: 18, weight: FontWeight.w700, color: _text),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: searchCtrl,
                            style: ZenjiType.body(_text),
                            decoration: _fieldDecoration(
                              label: context.read<AppProvider>().t('Search...', 'Tafuta...'),
                              prefixIcon: const ZIcon.field(ZenjiIcons.search, color: _textSoft),
                            ),
                            onChanged: (q) {
                              setModal(() {
                                filtered = items.where((e) => e.toLowerCase().contains(q.toLowerCase())).toList();
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: sc,
                        itemCount: filtered.length,
                        itemBuilder: (_, i) => ListTile(
                          title: Text(filtered[i], style: ZenjiType.body(_text)),
                          onTap: () {
                            onSelect(filtered[i]);
                            Navigator.pop(ctx);
                          },
                        ),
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

  void _showCountryPicker(ZenjiTheme look, AppProvider app) {
    final searchCtrl = TextEditingController();
    List<Map<String, String>> filtered = List.from(_countries);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(ZenjiMetrics.radiusSheet)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => DraggableScrollableSheet(
          initialChildSize: 0.6,
          expand: false,
          builder: (_, sc) => Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: searchCtrl,
                  style: ZenjiType.body(_text),
                  decoration: _fieldDecoration(
                    label: app.t('Search country', 'Tafuta nchi'),
                    prefixIcon: const ZIcon.field(ZenjiIcons.search, color: _textSoft),
                  ),
                  onChanged: (q) => setModal(() {
                    filtered = _countries
                        .where((c) =>
                            c['name']!.toLowerCase().contains(q.toLowerCase()) || c['code']!.contains(q))
                        .toList();
                  }),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: sc,
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final c = filtered[i];
                    final selected = c['code'] == _countryCode;
                    return ListTile(
                      leading: Text(c['flag']!, style: const TextStyle(fontSize: 24)),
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
          ),
        ),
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
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const ZIcon(
                  ZenjiIcons.arrowBackIos,
                  size: ZIcon.fieldSize,
                  color: _text,
                  strokeWidth: ZIcon.fieldStroke,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      _otpSent
                          ? app.t('Verify OTP', 'Thibitisha OTP')
                          : app.t('Create Account', 'Unda Akaunti'),
                      textAlign: TextAlign.center,
                      style: ZenjiType.screenTitle(_text).copyWith(fontSize: 26),
                    ).animate().fadeIn(delay: 100.ms),
                    const SizedBox(height: 8),
                    Text(
                      _otpSent
                          ? app.t(
                              'Enter the verification code sent by SMS',
                              'Ingiza nambari ya uthibitisho iliyotumwa kwa SMS',
                            )
                          : app.t(
                              'Create your ZenjiGO account',
                              'Unda akaunti yako ya ZenjiGO',
                            ),
                      textAlign: TextAlign.center,
                      style: ZenjiType.body(_textSoft),
                    ),
                    const SizedBox(height: 28),
                    if (!_otpSent) ...[
                      TextField(
                        controller: _nameCtrl,
                        style: ZenjiType.body(_text),
                        textCapitalization: TextCapitalization.words,
                        decoration: _fieldDecoration(
                          label: app.t('Full Name', 'Jina Kamili'),
                          prefixIcon: const ZIcon.field(ZenjiIcons.person, color: _textSoft),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _phoneCtrl,
                        style: ZenjiType.body(_text),
                        keyboardType: TextInputType.phone,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: _fieldDecoration(
                          label: app.t('Phone number', 'Nambari ya simu'),
                          hint: '7XX XXX XXX',
                          prefixIcon: const ZIcon.field(ZenjiIcons.phone, color: _textSoft),
                          prefix: GestureDetector(
                            onTap: () => _showCountryPicker(look, app),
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
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _emailCtrl,
                        style: ZenjiType.body(_text),
                        keyboardType: TextInputType.emailAddress,
                        decoration: _fieldDecoration(
                          label: app.t('Email', 'Barua pepe'),
                          hint: 'name@example.com',
                          prefixIcon: const ZIcon.field(ZenjiIcons.email, color: _textSoft),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _islandCtrl,
                        style: ZenjiType.body(_text),
                        textCapitalization: TextCapitalization.words,
                        decoration: _fieldDecoration(
                          label: app.t('Island', 'Kisiwa'),
                          hint: 'e.g. Unguja',
                          prefixIcon: const ZIcon.field(ZenjiIcons.landscape, color: _textSoft),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Theme(
                        data: Theme.of(context).copyWith(
                          inputDecorationTheme: InputDecorationTheme(
                            filled: true,
                            fillColor: Colors.white,
                            labelStyle: ZenjiType.body(_textSoft),
                            hintStyle: ZenjiType.body(_textSoft),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            prefixIconConstraints: ZIcon.fieldConstraints,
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
                          ),
                        ),
                        child: PlacesAutocompleteField(
                          controller: _regionCtrl,
                          hint: app.t('Region / Area', 'Mkoa / Eneo'),
                          icon: ZenjiIcons.locationOutlined,
                          iconColor: _textSoft,
                          onSelected: (sel) {
                            setState(() {
                              _region = sel.displayName;
                              _regionCtrl.text = sel.displayName;
                              _homeLat = sel.lat;
                              _homeLng = sel.lng;
                              _homeAddress = sel.displayName;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 28),
                      LoadingButton(
                        text: app.t('Send OTP', 'Tuma OTP'),
                        isLoading: _loading,
                        onPressed: _sendOtp,
                        icon: ZenjiIcons.send,
                      ).animate().fadeIn(delay: 250.ms),
                    ] else ...[
                      PinCodeTextField(
                        appContext: context,
                        length: 6,
                        controller: _otpCtrl,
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
                        onCompleted: (_) => _verifyAndNext(),
                        onChanged: (_) {},
                      ).animate().fadeIn().scale(begin: const Offset(0.9, 0.9)),
                      const SizedBox(height: 16),
                      Center(
                        child: _countdown > 0
                            ? Text(
                                app.t(
                                  'Resend in $_countdown s',
                                  'Tuma tena baada ya $_countdown s',
                                ),
                                style: ZenjiType.meta(_textSoft),
                              )
                            : TextButton(
                                onPressed: _sendOtp,
                                child: Text(
                                  app.t('Resend OTP', 'Tuma OTP tena'),
                                  style: ZenjiType.text(
                                    size: 14,
                                    weight: FontWeight.w600,
                                    color: look.action,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 24),
                      LoadingButton(
                        text: app.t('Verify & Continue', 'Thibitisha & Endelea'),
                        isLoading: _loading,
                        onPressed: _verifyAndNext,
                        icon: ZenjiIcons.checkOutline,
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          _otpSent = false;
                          _otpCtrl.clear();
                        }),
                        child: Text(
                          app.t('Change details', 'Badilisha taarifa'),
                          style: ZenjiType.body(_textSoft),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          app.t('Already have an account? ', 'Una akaunti tayari? '),
                          style: ZenjiType.body(_textSoft),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Text(
                            app.t('Sign In', 'Ingia'),
                            style: ZenjiType.text(
                              size: 14,
                              weight: FontWeight.w700,
                              color: look.action,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Kept for the optional multi-step location flow; not shown in the current PageView.
  // ignore: unused_element
  Widget _buildLocationStep(AppProvider app, ZenjiTheme look) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(app.t('Your Location', 'Mahali Pako'), style: ZenjiType.screenTitle(_text)),
          const SizedBox(height: 8),
          Text(
            app.t('Help us serve you better in Zanzibar', 'Tusaidie kukuhudumia vizuri Zanzibar'),
            style: ZenjiType.body(_textSoft),
          ),
          const SizedBox(height: 24),
          _locationField(
            app.t('Island', 'Kisiwa'),
            _island,
            () => _showSearchablePicker(
              title: app.t('Select Island', 'Chagua Kisiwa'),
              items: LocationData.islands,
              onSelect: (v) => setState(() {
                _island = v;
                _region = null;
                _district = null;
                _ward = null;
              }),
            ),
          ),
          const SizedBox(height: 14),
          _locationField(
            app.t('Region', 'Mkoa'),
            _region,
            _island == null
                ? null
                : () => _showSearchablePicker(
                      title: app.t('Select Region', 'Chagua Mkoa'),
                      items: LocationData.regions[_island!] ?? [],
                      onSelect: (v) => setState(() {
                        _region = v;
                        _regionCtrl.text = v;
                        _homeAddress = v;
                        _homeLat = null;
                        _homeLng = null;
                        _district = null;
                        _ward = null;
                      }),
                    ),
          ),
          const SizedBox(height: 14),
          _locationField(
            app.t('District', 'Wilaya'),
            _district,
            _region == null
                ? null
                : () => _showSearchablePicker(
                      title: app.t('Select District', 'Chagua Wilaya'),
                      items: LocationData.districts[_region!] ?? [],
                      onSelect: (v) => setState(() {
                        _district = v;
                        _ward = null;
                      }),
                    ),
          ),
          const SizedBox(height: 14),
          _locationField(
            app.t('Ward (Shehia)', 'Kata (Shehia)'),
            _ward,
            _district == null
                ? null
                : () => _showSearchablePicker(
                      title: app.t('Select Ward', 'Chagua Kata'),
                      items: LocationData.wards[_district!] ?? LocationData.getAllWards(),
                      onSelect: (v) => setState(() => _ward = v),
                    ),
          ),
          const SizedBox(height: 32),
          LoadingButton(
            text: app.t('Continue to Payments', 'Endelea kwa Malipo'),
            isLoading: _loading,
            onPressed: () => _completeSignup(skipPayment: false),
            icon: ZenjiIcons.payment,
          ),
          const SizedBox(height: 12),
          LoadingButton(
            text: app.t('Skip for now', 'Ruka kwa sasa'),
            isOutlined: true,
            onPressed: () => _completeSignup(skipPayment: true),
          ),
        ],
      ),
    );
  }

  Widget _locationField(String label, String? value, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: ZenjiType.meta(_textSoft)),
                  const SizedBox(height: 4),
                  Text(
                    value ?? context.read<AppProvider>().t('Select', 'Chagua'),
                    style: ZenjiType.text(
                      size: 15,
                      weight: value != null ? FontWeight.w600 : FontWeight.w400,
                      color: value != null ? _text : _textSoft,
                    ),
                  ),
                ],
              ),
            ),
            const ZIcon(
              ZenjiIcons.arrowDown,
              size: 14,
              color: _textSoft,
              strokeWidth: ZIcon.fieldStroke,
            ),
          ],
        ),
      ),
    );
  }
}
