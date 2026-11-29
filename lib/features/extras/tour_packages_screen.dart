import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/rider_api.dart';
import '../../core/theme/zenji_3d_icons.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/tanzania_time.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/places_autocomplete_field.dart';
import '../../providers/app_provider.dart';

/// Tours: pick a package → pickup + when + people → booked.
class TourPackagesScreen extends StatefulWidget {
  const TourPackagesScreen({super.key});

  @override
  State<TourPackagesScreen> createState() => _TourPackagesScreenState();
}

class _TourPackagesScreenState extends State<TourPackagesScreen> {
  bool _loading = true;
  bool _booking = false;
  String? _error;
  bool _showBookings = false;
  Map<String, dynamic>? _success;
  List<Map<String, dynamic>> _packages = [];
  List<Map<String, dynamic>> _bookings = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> _asList(dynamic value) {
    final list = value is List
        ? value
        : value is Map && value['packages'] is List
            ? value['packages'] as List
            : value is Map && value['tours'] is List
                ? value['tours'] as List
                : value is Map && value['items'] is List
                    ? value['items'] as List
                    : const [];
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([RiderApi.tourPackages(), RiderApi.tours()]);
      if (!mounted) return;
      setState(() {
        _packages = _asList(results[0]);
        _bookings = _asList(results[1]);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _text(Map<String, dynamic> item, List<String> keys, [String fallback = '']) {
    for (final key in keys) {
      final value = item[key];
      if (value != null && value.toString().trim().isNotEmpty) return value.toString().trim();
    }
    return fallback;
  }

  String _short(String value, {int max = 72}) {
    final t = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.length <= max) return t;
    return '${t.substring(0, max - 1).trimRight()}…';
  }

  double _priceOf(Map<String, dynamic> item) {
    return double.tryParse(_text(item, ['base_price', 'price', 'fare', 'amount'], '0')) ?? 0;
  }

  Future<void> _openBook(Map<String, dynamic> package) async {
    final app = context.read<AppProvider>();
    final look = ZenjiTheme.of(context);
    final id = _text(package, ['id', '_id', 'packageId']);
    if (id.isEmpty) {
      _toast(app.t('This tour can’t be booked yet.', 'Ziara hii bado haiwezi kuwekwa.'));
      return;
    }

    final name = _text(package, ['name', 'title', 'packageName'], app.t('Tour', 'Ziara'));
    final basePrice = _priceOf(package);
    final maxTourists = int.tryParse(_text(package, ['max_tourists', 'maxTourists'], '4')) ?? 4;
    final pickupCtrl = TextEditingController();
    double? pickupLat;
    double? pickupLng;
    DateTime? date;
    TimeOfDay? time;
    var tourists = 1;

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: look.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(ZenjiMetrics.radiusSheet)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: StatefulBuilder(
            builder: (ctx, setLocal) {
              final total = basePrice * tourists;
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: look.line,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(name, style: ZenjiType.text(size: 18, weight: FontWeight.w700, color: look.ink)),
                    if (basePrice > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${formatTzs(basePrice)} ${app.t('per person', 'kwa mtu')}',
                        style: ZenjiType.meta(look.mist),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(app.t('Pickup', 'Kuchukuliwa'), style: ZenjiType.text(size: 13, weight: FontWeight.w700, color: look.ink)),
                    const SizedBox(height: 8),
                    PlacesAutocompleteField(
                      controller: pickupCtrl,
                      hint: app.t('Where should we pick you up?', 'Tukuchukue wapi?'),
                      icon: ZenjiIcons.myLocation,
                      onSelected: (s) {
                        setLocal(() {
                          pickupCtrl.text = s.displayName;
                          pickupLat = s.lat;
                          pickupLng = s.lng;
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _pickTile(
                            look,
                            icon: ZenjiIcons.calendar,
                            label: date == null
                                ? app.t('Date', 'Tarehe')
                                : TanzaniaTime.format(date, withTime: false),
                            onTap: () async {
                              final now = TanzaniaTime.now();
                              final d = await showDatePicker(
                                context: ctx,
                                initialDate: date ?? now.add(const Duration(days: 1)),
                                firstDate: now,
                                lastDate: now.add(const Duration(days: 180)),
                              );
                              if (d != null) setLocal(() => date = d);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _pickTile(
                            look,
                            icon: ZenjiIcons.accessTime,
                            label: time == null ? app.t('Time', 'Saa') : time!.format(ctx),
                            onTap: () async {
                              final t = await showTimePicker(
                                context: ctx,
                                initialTime: time ?? const TimeOfDay(hour: 9, minute: 0),
                              );
                              if (t != null) setLocal(() => time = t);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: look.subtle,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Text(app.t('People', 'Watu'), style: ZenjiType.text(size: 14, weight: FontWeight.w600, color: look.ink)),
                          const Spacer(),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: tourists > 1 ? () => setLocal(() => tourists--) : null,
                            icon: ZIcon(ZenjiIcons.removeCircle, color: tourists > 1 ? look.action : look.mist),
                          ),
                          Text(
                            '$tourists',
                            style: ZenjiType.text(size: 16, weight: FontWeight.w700, color: look.ink),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: tourists < maxTourists ? () => setLocal(() => tourists++) : null,
                            icon: ZIcon(ZenjiIcons.addCircle, color: tourists < maxTourists ? look.action : look.mist),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(app.t('Total', 'Jumla'), style: ZenjiType.text(size: 14, weight: FontWeight.w600, color: look.mist)),
                        const Spacer(),
                        Text(
                          formatTzs(total),
                          style: ZenjiType.text(size: 20, weight: FontWeight.w800, color: look.ink),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    LoadingButton(
                      text: app.t('Book tour', 'Weka ziara'),
                      icon: ZenjiIcons.tours,
                      onPressed: () {
                        if (pickupCtrl.text.trim().isEmpty || pickupLat == null || date == null || time == null) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(
                                app.t('Add pickup, date and time.', 'Ongeza kuchukuliwa, tarehe na saa.'),
                              ),
                            ),
                          );
                          return;
                        }
                        Navigator.pop(ctx, true);
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );

    final pickupLabel = pickupCtrl.text.trim();
    pickupCtrl.dispose();
    if (submitted != true || !mounted) return;

    final pickupAt = DateTime(
      date!.year,
      date!.month,
      date!.day,
      time!.hour,
      time!.minute,
    );

    setState(() => _booking = true);
    try {
      final result = await RiderApi.bookTour({
        'packageId': id,
        'tourPackageId': id,
        'tourists': tourists,
        'pickupLocation': pickupLabel,
        'pickupLat': pickupLat,
        'pickupLng': pickupLng,
        'pickupAt': pickupAt.toIso8601String().replaceFirst('T', ' ').substring(0, 19),
      });
      if (!mounted) return;
      await context.read<AppProvider>().markServiceUsed('tours');
      setState(() {
        _booking = false;
        _success = {
          'name': name,
          'when': TanzaniaTime.format(pickupAt),
          'pickup': pickupLabel,
          'people': tourists,
          'code': (result['code'] ?? result['booking_code'] ?? result['id'] ?? '').toString(),
          'total': formatTzs(basePrice * tourists),
        };
        _showBookings = false;
      });
      try {
        final bookings = await RiderApi.tours();
        if (mounted) setState(() => _bookings = _asList(bookings));
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      setState(() => _booking = false);
      _toast(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);

    if (_success != null) return _successView(app, look);
    if (_showBookings) return _bookingsView(app, look);

    return Scaffold(
      backgroundColor: look.paper,
      appBar: AppBar(
        backgroundColor: look.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: ZIcon(ZenjiIcons.arrowBack, color: look.ink),
        ),
        title: Text(
          app.t('Tours', 'Ziara'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() => _showBookings = true),
            child: Text(
              app.t('My tours', 'Ziara zangu'),
              style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.action),
            ),
          ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: look.action))
          : _error != null
              ? _errorView(app, look)
              : RefreshIndicator(
                  color: look.action,
                  onRefresh: _load,
                  child: _packages.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                            _emptyPackages(app, look),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                          itemCount: _packages.length + 1,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (_, index) {
                            if (index == 0) {
                              return Text(
                                app.t('Choose a tour', 'Chagua ziara'),
                                style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.mist),
                              );
                            }
                            return _packageCard(app, look, _packages[index - 1]);
                          },
                        ),
                ),
    );
  }

  Widget _packageCard(AppProvider app, ZenjiTheme look, Map<String, dynamic> item) {
    final name = _text(item, ['name', 'title', 'packageName'], app.t('Tour', 'Ziara'));
    final desc = _short(_text(item, ['description', 'summary', 'details']));
    final price = _priceOf(item);
    final duration = _text(item, ['duration', 'durationHours', 'hours']);

    return Material(
      color: look.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _booking ? null : () => _openBook(item),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: look.line),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: look.subtle,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Image.asset(Zenji3dIcons.tours, width: 40, height: 40, fit: BoxFit.contain),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ZenjiType.text(size: 15, weight: FontWeight.w700, color: look.ink),
                    ),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        desc,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ZenjiType.meta(look.mist),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (price > 0)
                          Text(
                            formatTzs(price),
                            style: ZenjiType.text(size: 14, weight: FontWeight.w700, color: look.action),
                          ),
                        if (duration.isNotEmpty) ...[
                          if (price > 0)
                            Text('  ·  ', style: ZenjiType.meta(look.mist)),
                          Text(duration, style: ZenjiType.meta(look.mist)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ZIcon(ZenjiIcons.chevron, color: look.mist, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyPackages(AppProvider app, ZenjiTheme look) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(Zenji3dIcons.tours, width: 88, height: 88),
          const SizedBox(height: 16),
          Text(
            app.t('No tours right now', 'Hakuna ziara sasa'),
            style: ZenjiType.text(size: 16, weight: FontWeight.w600, color: look.ink),
          ),
          const SizedBox(height: 6),
          Text(
            app.t('Check back later.', 'Rudi baadaye.'),
            style: ZenjiType.meta(look.mist),
          ),
        ],
      ),
    );
  }

  Widget _errorView(AppProvider app, ZenjiTheme look) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ZIcon(ZenjiIcons.cloudOff, size: 42, color: look.mist),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center, style: ZenjiType.body(look.ink)),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _load,
              style: FilledButton.styleFrom(
                backgroundColor: look.action,
                foregroundColor: look.onAction,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(app.t('Try again', 'Jaribu tena')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _successView(AppProvider app, ZenjiTheme look) {
    final s = _success!;
    return Scaffold(
      backgroundColor: look.paper,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(color: look.success.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Center(child: ZIcon(ZenjiIcons.check, size: 48, color: look.success)),
              ),
              const SizedBox(height: 22),
              Text(
                app.t('Tour booked', 'Ziara imewekwa'),
                textAlign: TextAlign.center,
                style: ZenjiType.text(size: 22, weight: FontWeight.w800, color: look.ink),
              ),
              const SizedBox(height: 10),
              Text(
                [
                  s['name'],
                  s['when'],
                  s['pickup'],
                  '${s['people']} ${app.t('people', 'watu')} · ${s['total']}',
                  if ((s['code'] as String).isNotEmpty) s['code'],
                ].whereType<String>().where((e) => e.trim().isNotEmpty).join('\n'),
                textAlign: TextAlign.center,
                style: ZenjiType.body(look.mist).copyWith(height: 1.45),
              ),
              const Spacer(),
              LoadingButton(
                text: app.t('Book another', 'Weka nyingine'),
                icon: ZenjiIcons.tours,
                onPressed: () => setState(() => _success = null),
              ),
              const SizedBox(height: 10),
              LoadingButton(
                text: app.t('Back to home', 'Rudi nyumbani'),
                isOutlined: true,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bookingsView(AppProvider app, ZenjiTheme look) {
    return Scaffold(
      backgroundColor: look.paper,
      appBar: AppBar(
        backgroundColor: look.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          onPressed: () => setState(() => _showBookings = false),
          icon: ZIcon(ZenjiIcons.arrowBack, color: look.ink),
        ),
        title: Text(
          app.t('My tours', 'Ziara zangu'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
      ),
      body: _bookings.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(Zenji3dIcons.tours, width: 88, height: 88),
                    const SizedBox(height: 16),
                    Text(
                      app.t('No bookings yet', 'Hakuna ziara bado'),
                      style: ZenjiType.text(size: 16, weight: FontWeight.w600, color: look.ink),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      app.t('Book a tour and it will show up here.', 'Weka ziara na itaonekana hapa.'),
                      textAlign: TextAlign.center,
                      style: ZenjiType.meta(look.mist),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              itemCount: _bookings.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _bookingTile(app, look, _bookings[i]),
            ),
    );
  }

  Widget _bookingTile(AppProvider app, ZenjiTheme look, Map<String, dynamic> b) {
    final title = _text(b, ['package_name', 'name', 'booking_code'], app.t('Tour', 'Ziara'));
    final when = TanzaniaTime.formatString(_text(b, ['pickup_at', 'pickupAt']));
    final pickup = _text(b, ['pickup_location', 'pickupLocation']);
    final status = _text(b, ['status'], 'pending');
    final amount = double.tryParse(_text(b, ['total_amount', 'totalAmount'], '0')) ?? 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: look.card,
        borderRadius: BorderRadius.circular(ZenjiMetrics.radiusRow),
        border: Border.all(color: look.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: look.actionWash, borderRadius: BorderRadius.circular(12)),
            child: Center(child: ZIcon(ZenjiIcons.tours, color: look.action, size: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ZenjiType.rideName(look.ink),
                      ),
                    ),
                    _statusPill(look, status),
                  ],
                ),
                if (pickup.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(pickup, maxLines: 1, overflow: TextOverflow.ellipsis, style: look.meta),
                ],
                if (when.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(when, style: ZenjiType.text(size: 12, weight: FontWeight.w500, color: look.mist)),
                ],
                if (amount > 0) ...[
                  const SizedBox(height: 4),
                  Text(formatTzs(amount), style: ZenjiType.text(size: 13, weight: FontWeight.w700, color: look.action)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill(ZenjiTheme look, String status) {
    final s = status.toLowerCase();
    final Color bg;
    final Color fg;
    if (s.contains('complete') || s == 'done' || s.contains('finish')) {
      bg = look.success.withValues(alpha: 0.12);
      fg = look.success;
    } else if (s.contains('cancel')) {
      bg = look.error.withValues(alpha: 0.12);
      fg = look.error;
    } else {
      bg = look.actionWash;
      fg = look.action;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(status, style: ZenjiType.text(size: 11, weight: FontWeight.w700, color: fg)),
    );
  }

  Widget _pickTile(ZenjiTheme look, {required ZenjiIconData icon, required String label, required VoidCallback onTap}) {
    return Material(
      color: look.card,
      borderRadius: BorderRadius.circular(ZenjiMetrics.radiusRow),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ZenjiMetrics.radiusRow),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ZenjiMetrics.radiusRow),
            border: Border.all(color: look.line),
          ),
          child: Row(
            children: [
              ZIcon(icon, color: look.action, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
