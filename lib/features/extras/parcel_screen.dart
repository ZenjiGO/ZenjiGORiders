import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/api/rider_api.dart';
import '../../core/theme/zenji_3d_icons.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/utils/tanzania_time.dart';
import '../../core/widgets/beach_atmosphere.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/places_autocomplete_field.dart';
import '../../providers/app_provider.dart';
import '../tracking/tracking_screen.dart';

/// Delivery booking: route → package → schedule → done.
class ParcelScreen extends StatefulWidget {
  const ParcelScreen({super.key});

  @override
  State<ParcelScreen> createState() => _ParcelScreenState();
}

class _ParcelScreenState extends State<ParcelScreen> {
  static const _steps = 3;

  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _receiverCtrl = TextEditingController();
  final _page = PageController();

  double? _fromLat, _fromLng, _toLat, _toLng;
  double _weight = 2;
  DateTime? _pickupDate;
  TimeOfDay? _pickupTime;
  bool _loading = false;
  bool _showHistory = false;
  int _step = 0;
  Map<String, dynamic>? _success;
  List<Map<String, dynamic>> _myParcels = [];

  @override
  void initState() {
    super.initState();
    _loadParcels();
    WidgetsBinding.instance.addPostFrameCallback((_) => _useCurrentPickup());
  }

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _descCtrl.dispose();
    _phoneCtrl.dispose();
    _receiverCtrl.dispose();
    _page.dispose();
    super.dispose();
  }

  Future<void> _loadParcels() async {
    try {
      final list = await RiderApi.parcels();
      if (!mounted) return;
      setState(() {
        _myParcels = list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      });
    } catch (_) {}
  }

  Future<void> _useCurrentPickup() async {
    final app = context.read<AppProvider>();
    try {
      if (app.currentLat != 0 && app.currentAddress.isNotEmpty) {
        setState(() {
          _fromCtrl.text = app.currentAddress;
          _fromLat = app.currentLat;
          _fromLng = app.currentLng;
        });
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _fromCtrl.text = app.t('Current location', 'Eneo langu sasa');
        _fromLat = pos.latitude;
        _fromLng = pos.longitude;
      });
    } catch (_) {}
  }

  Future<void> _pickDate() async {
    final now = TanzaniaTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _pickupDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (d != null) setState(() => _pickupDate = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _pickupTime ?? TimeOfDay.now(),
    );
    if (t != null) setState(() => _pickupTime = t);
  }

  bool get _routeReady =>
      _fromLat != null &&
      _toLat != null &&
      _fromCtrl.text.trim().isNotEmpty &&
      _toCtrl.text.trim().isNotEmpty;

  bool get _packageReady =>
      _descCtrl.text.trim().isNotEmpty && _phoneCtrl.text.trim().length >= 9;

  bool get _scheduleReady => _pickupDate != null && _pickupTime != null;

  void _goTo(int step) {
    setState(() => _step = step);
    _page.animateToPage(step, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
  }

  void _next() {
    final app = context.read<AppProvider>();
    if (_step == 0 && !_routeReady) {
      _toast(app.t('Choose pickup and delivery places.', 'Chagua mahali pa kuchukua na kupeleka.'));
      return;
    }
    if (_step == 1 && !_packageReady) {
      _toast(app.t('Add what you are sending and a receiver phone.', 'Andika unachotuma na simu ya mpokeaji.'));
      return;
    }
    if (_step >= _steps - 1) {
      _book();
      return;
    }
    _goTo(_step + 1);
  }

  void _back() {
    if (_step == 0) {
      Navigator.pop(context);
      return;
    }
    _goTo(_step - 1);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _resetForm() {
    _toCtrl.clear();
    _descCtrl.clear();
    _phoneCtrl.clear();
    _receiverCtrl.clear();
    _toLat = _toLng = null;
    _pickupDate = null;
    _pickupTime = null;
    _weight = 2;
    _useCurrentPickup();
  }

  Future<void> _book() async {
    final app = context.read<AppProvider>();
    if (!_routeReady || !_packageReady || !_scheduleReady) {
      _toast(app.t(
        'Finish pickup, package details, date and time first.',
        'Kamilisha mahali, kifurushi, tarehe na saa kwanza.',
      ));
      return;
    }

    final pickupAt = DateTime(
      _pickupDate!.year,
      _pickupDate!.month,
      _pickupDate!.day,
      _pickupTime!.hour,
      _pickupTime!.minute,
    );
    final fromLabel = _fromCtrl.text.trim();
    final toLabel = _toCtrl.text.trim();

    setState(() => _loading = true);
    try {
      final result = await RiderApi.createParcel({
        'pickupAddress': fromLabel,
        'pickupLat': _fromLat,
        'pickupLng': _fromLng,
        'deliveryAddress': toLabel,
        'deliveryLat': _toLat,
        'deliveryLng': _toLng,
        'description': _descCtrl.text.trim(),
        'weightKg': _weight,
        'pickupAt': pickupAt.toIso8601String().replaceFirst('T', ' ').substring(0, 19),
        'receiverPhone': _phoneCtrl.text.trim(),
        'receiverName': _receiverCtrl.text.trim(),
      });
      if (!mounted) return;
      await context.read<AppProvider>().markServiceUsed('delivery');
      _resetForm();
      setState(() {
        _success = {
          'code': (result['code'] ?? result['parcel_code'] ?? result['id'] ?? '').toString(),
          'from': fromLabel,
          'to': toLabel,
          'when': TanzaniaTime.format(pickupAt),
        };
        _loading = false;
        _step = 0;
        _showHistory = false;
      });
      await _loadParcels();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);

    if (_success != null) return _successView(app, look);
    if (_showHistory) return _historyView(app, look);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: BeachAtmosphere(
        showImage: false,
        child: SafeArea(
          child: Column(
            children: [
              _appBar(app, look),
              _stepHeader(app, look),
              Expanded(
                child: PageView(
                  controller: _page,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (i) => setState(() => _step = i),
                  children: [
                    _routeStep(app, look),
                    _packageStep(app, look),
                    _scheduleStep(app, look),
                  ],
                ),
              ),
              _footer(app, look),
            ],
          ),
        ),
      ),
    );
  }

  Widget _appBar(AppProvider app, ZenjiTheme look) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: _back,
            icon: ZIcon(ZenjiIcons.arrowBack, color: look.ink),
          ),
          Expanded(
            child: Text(
              app.t('Delivery', 'Usafirishaji'),
              style: look.screenTitle,
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _showHistory = true),
            child: Text(
              app.t('My deliveries', 'Usafirishaji wangu'),
              style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.action),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepHeader(AppProvider app, ZenjiTheme look) {
    final labels = [
      app.t('Route', 'Njia'),
      app.t('Package', 'Kifurushi'),
      app.t('Schedule', 'Ratiba'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < _steps; i++) ...[
                if (i > 0)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: i <= _step ? look.action : look.line,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                _stepDot(look, i),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            labels[_step],
            style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.mist),
          ),
        ],
      ),
    );
  }

  Widget _stepDot(ZenjiTheme look, int i) {
    final done = i < _step;
    final active = i == _step;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: active ? 28 : 22,
      height: active ? 28 : 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done || active ? look.action : look.subtle,
        shape: BoxShape.circle,
        border: Border.all(color: done || active ? look.action : look.line, width: 1.4),
      ),
      child: done
          ? ZIcon(ZenjiIcons.checkPlain, size: 14, color: look.onAction)
          : Text(
              '${i + 1}',
              style: ZenjiType.text(
                size: 12,
                weight: FontWeight.w700,
                color: active ? look.onAction : look.mist,
              ),
            ),
    );
  }

  Widget _footer(AppProvider app, ZenjiTheme look) {
    final isLast = _step == _steps - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: LoadingButton(
        text: isLast
            ? app.t('Book delivery', 'Weka usafirishaji')
            : app.t('Continue', 'Endelea'),
        icon: isLast ? ZenjiIcons.parcel : ZenjiIcons.arrowForward,
        isLoading: _loading,
        onPressed: _loading ? null : _next,
      ),
    );
  }

  // --------------------------------------------------------------------------- route
  Widget _routeStep(AppProvider app, ZenjiTheme look) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        _heroCard(
          look,
          title: app.t('Where should we pick up and deliver?', 'Tuchukue wapi na tupeleke wapi?'),
          subtitle: app.t('Same places you use for rides.', 'Maeneo yale yale unayotumia kwa safari.'),
        ),
        const SizedBox(height: 16),
        _sectionLabel(app.t('Pickup', 'Mahali pa kuchukua'), look),
        const SizedBox(height: 8),
        PlacesAutocompleteField(
          controller: _fromCtrl,
          hint: app.t('Search pickup…', 'Tafuta mahali pa kuchukua…'),
          icon: ZenjiIcons.myLocation,
          onUseCurrentLocation: _useCurrentPickup,
          onSelected: (s) => setState(() {
            _fromCtrl.text = s.displayName;
            _fromLat = s.lat;
            _fromLng = s.lng;
          }),
        ),
        const SizedBox(height: 16),
        _sectionLabel(app.t('Delivery', 'Mahali pa kupeleka'), look),
        const SizedBox(height: 8),
        PlacesAutocompleteField(
          controller: _toCtrl,
          hint: app.t('Search delivery…', 'Tafuta mahali pa kupeleka…'),
          icon: ZenjiIcons.destination,
          onSelected: (s) => setState(() {
            _toCtrl.text = s.displayName;
            _toLat = s.lat;
            _toLng = s.lng;
          }),
        ),
        if (_routeReady) ...[
          const SizedBox(height: 16),
          _summaryChip(
            look,
            icon: ZenjiIcons.route,
            text: '${_fromCtrl.text.trim()}  →  ${_toCtrl.text.trim()}',
          ),
        ],
      ],
    );
  }

  // --------------------------------------------------------------------------- package
  Widget _packageStep(AppProvider app, ZenjiTheme look) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        _heroCard(
          look,
          title: app.t('What are you sending?', 'Unatuma nini?'),
          subtitle: app.t('Tell the rider what to expect and who receives it.', 'Mwambie dereva anachotuma na nani atapokea.'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _descCtrl,
          maxLines: 2,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: app.t('Package description', 'Maelezo ya kifurushi'),
            hintText: app.t('Documents, food, small box…', 'Nyaraka, chakula, sanduku dogo…'),
            prefixIcon: const ZIcon.field(ZenjiIcons.parcel),
            prefixIconConstraints: ZIcon.fieldConstraints,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _receiverCtrl,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: app.t('Receiver name (optional)', 'Jina la mpokeaji (si lazima)'),
            prefixIcon: const ZIcon.field(ZenjiIcons.person),
            prefixIconConstraints: ZIcon.fieldConstraints,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s]'))],
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: app.t('Receiver phone', 'Simu ya mpokeaji'),
            hintText: '+255…',
            prefixIcon: const ZIcon.field(ZenjiIcons.phone),
            prefixIconConstraints: ZIcon.fieldConstraints,
          ),
        ),
        const SizedBox(height: 20),
        _sectionLabel(app.t('Weight', 'Uzito'), look),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(
              '${_weight.toStringAsFixed(_weight < 10 ? 1 : 0)} kg',
              style: ZenjiType.text(size: 18, weight: FontWeight.w800, color: look.ink),
            ),
            const Spacer(),
            Text(
              app.t('Up to 30 kg', 'Had 30 kg'),
              style: look.meta,
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: look.action,
            inactiveTrackColor: look.line,
            thumbColor: look.action,
            overlayColor: look.actionWash,
          ),
          child: Slider(
            value: _weight,
            min: 0.5,
            max: 30,
            divisions: 59,
            onChanged: (v) => setState(() => _weight = v),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------- schedule
  Widget _scheduleStep(AppProvider app, ZenjiTheme look) {
    final whenLabel = _scheduleReady
        ? '${TanzaniaTime.format(_pickupDate, withTime: false)} · ${_pickupTime!.format(context)}'
        : app.t('Choose when to pick up', 'Chagua wakati wa kuchukua');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        _heroCard(
          look,
          title: app.t('When should we collect it?', 'Tuchukue lini?'),
          subtitle: app.t('Online drivers can accept once it is booked.', 'Madereva walio online wanaweza kukubali baada ya kuwekwa.'),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _pickTile(
                look,
                icon: ZenjiIcons.calendar,
                label: _pickupDate == null
                    ? app.t('Date', 'Tarehe')
                    : TanzaniaTime.format(_pickupDate, withTime: false),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _pickTile(
                look,
                icon: ZenjiIcons.accessTime,
                label: _pickupTime == null
                    ? app.t('Time', 'Saa')
                    : _pickupTime!.format(context),
                onTap: _pickTime,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _reviewCard(app, look, whenLabel),
      ],
    );
  }

  Widget _reviewCard(AppProvider app, ZenjiTheme look, String whenLabel) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: look.card,
        borderRadius: BorderRadius.circular(ZenjiMetrics.radiusCard),
        border: Border.all(color: look.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(app.t('Review', 'Hakiki'), style: ZenjiType.rideName(look.ink)),
          const SizedBox(height: 12),
          _reviewRow(look, ZenjiIcons.myLocation, app.t('Pickup', 'Kuchukua'), _fromCtrl.text.trim()),
          const SizedBox(height: 10),
          _reviewRow(look, ZenjiIcons.destination, app.t('Drop-off', 'Kupeleka'), _toCtrl.text.trim()),
          const SizedBox(height: 10),
          _reviewRow(look, ZenjiIcons.parcel, app.t('Package', 'Kifurushi'), _descCtrl.text.trim()),
          const SizedBox(height: 10),
          _reviewRow(
            look,
            ZenjiIcons.phone,
            app.t('Receiver', 'Mpokeaji'),
            [
              if (_receiverCtrl.text.trim().isNotEmpty) _receiverCtrl.text.trim(),
              _phoneCtrl.text.trim(),
              '${_weight.toStringAsFixed(_weight < 10 ? 1 : 0)} kg',
            ].where((e) => e.isNotEmpty).join(' · '),
          ),
          const SizedBox(height: 10),
          _reviewRow(look, ZenjiIcons.calendar, app.t('Pickup time', 'Wakati wa kuchukua'), whenLabel),
        ],
      ),
    );
  }

  Widget _reviewRow(ZenjiTheme look, ZenjiIconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: look.actionWash, borderRadius: BorderRadius.circular(10)),
          child: Center(child: ZIcon(icon, size: 18, color: look.action)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: look.meta),
              const SizedBox(height: 2),
              Text(value.isEmpty ? '—' : value, style: ZenjiType.body(look.ink)),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------- success
  Widget _successView(AppProvider app, ZenjiTheme look) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: BeachAtmosphere(
        showImage: false,
        child: SafeArea(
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
                  app.t('Delivery booked', 'Usafirishaji umewekwa'),
                  textAlign: TextAlign.center,
                  style: ZenjiType.text(size: 22, weight: FontWeight.w800, color: look.ink),
                ),
                const SizedBox(height: 10),
                Text(
                  app.t(
                    'Reference ${_success!['code']}\nPickup ${_success!['when']}\n\n${_success!['from']} → ${_success!['to']}',
                    'Nambari ${_success!['code']}\nKuchukuliwa ${_success!['when']}\n\n${_success!['from']} → ${_success!['to']}',
                  ),
                  textAlign: TextAlign.center,
                  style: ZenjiType.body(look.mist).copyWith(height: 1.45),
                ),
                const Spacer(),
                LoadingButton(
                  text: app.t('Book another delivery', 'Weka usafirishaji mwingine'),
                  icon: ZenjiIcons.parcel,
                  onPressed: () {
                    setState(() {
                      _success = null;
                      _step = 0;
                    });
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (_page.hasClients) _page.jumpToPage(0);
                    });
                  },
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
      ),
    );
  }

  // --------------------------------------------------------------------------- history
  Widget _historyView(AppProvider app, ZenjiTheme look) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: BeachAtmosphere(
        showImage: false,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(() => _showHistory = false),
                      icon: ZIcon(ZenjiIcons.arrowBack, color: look.ink),
                    ),
                    Expanded(
                      child: Text(app.t('My deliveries', 'Usafirishaji wangu'), style: look.screenTitle),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _myParcels.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(Zenji3dIcons.parcel, width: 88, height: 88),
                              const SizedBox(height: 16),
                              Text(
                                app.t('No deliveries yet', 'Bado hakuna usafirishaji'),
                                style: ZenjiType.rideName(look.ink),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                app.t('Book one and it will show up here.', 'Weka moja na litaonekana hapa.'),
                                textAlign: TextAlign.center,
                                style: look.meta,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: _myParcels.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _parcelTile(app, look, _myParcels[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _parcelTile(AppProvider app, ZenjiTheme look, Map<String, dynamic> p) {
    final status = (p['status'] ?? 'pending').toString();
    final when = TanzaniaTime.formatString((p['pickup_at'] ?? p['pickupAt'] ?? '').toString());
    final code = (p['parcel_code'] ?? p['code'] ?? app.t('Delivery', 'Usafirishaji')).toString();
    final from = (p['pickup_address'] ?? p['pickupAddress'] ?? '').toString();
    final to = (p['delivery_address'] ?? p['deliveryAddress'] ?? '').toString();
    final canTrack = from.isNotEmpty && to.isNotEmpty && !_isTerminalStatus(status);

    return Material(
      color: look.card,
      borderRadius: BorderRadius.circular(ZenjiMetrics.radiusRow),
      child: InkWell(
        borderRadius: BorderRadius.circular(ZenjiMetrics.radiusRow),
        onTap: canTrack
            ? () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TrackingScreen(
                      title: code,
                      from: from,
                      to: to,
                      type: 'parcel',
                      statusLabel: status,
                    ),
                  ),
                )
            : null,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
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
                child: Center(child: ZIcon(ZenjiIcons.parcel, color: look.action, size: 22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(code, style: ZenjiType.rideName(look.ink))),
                        _statusPill(look, status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      from.isEmpty && to.isEmpty ? '—' : '$from → $to',
                      style: look.meta,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (when.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(when, style: ZenjiType.text(size: 12, weight: FontWeight.w500, color: look.mist)),
                    ],
                    if (canTrack) ...[
                      const SizedBox(height: 6),
                      Text(
                        app.t('Tap to track', 'Gusa kufuatilia'),
                        style: ZenjiType.text(size: 12, weight: FontWeight.w600, color: look.action),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isTerminalStatus(String status) {
    final s = status.toLowerCase();
    return s.contains('deliver') || s.contains('complete') || s == 'done' || s.contains('cancel');
  }

  Widget _statusPill(ZenjiTheme look, String status) {
    final s = status.toLowerCase();
    final Color bg;
    final Color fg;
    if (s.contains('deliver') || s.contains('complete') || s == 'done') {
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

  // --------------------------------------------------------------------------- shared chrome
  Widget _heroCard(ZenjiTheme look, {required String title, required String subtitle}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: look.card,
        borderRadius: BorderRadius.circular(ZenjiMetrics.radiusCard),
        border: Border.all(color: look.line),
      ),
      child: Row(
        children: [
          Image.asset(Zenji3dIcons.parcel, width: 64, height: 64),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ZenjiType.rideName(look.ink)),
                const SizedBox(height: 4),
                Text(subtitle, style: look.meta),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text, ZenjiTheme look) {
    return Text(text, style: ZenjiType.text(size: 13, weight: FontWeight.w700, color: look.ink));
  }

  Widget _summaryChip(ZenjiTheme look, {required ZenjiIconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: look.actionWash,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          ZIcon(icon, size: 18, color: look.action),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ZenjiType.text(size: 12, weight: FontWeight.w600, color: look.ink),
            ),
          ),
        ],
      ),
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ZenjiMetrics.radiusRow),
            border: Border.all(color: look.line),
          ),
          child: Row(
            children: [
              ZIcon(icon, color: look.action, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZenjiType.text(size: 14, weight: FontWeight.w600, color: look.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
