import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_google_places_sdk/flutter_google_places_sdk.dart' as places;
import '../../core/map/map_markers.dart';
import '../../core/map/map_style.dart';
import '../../core/map/map_widgets.dart';
import '../../core/map/route_utils.dart';
import '../../core/theme/zenji_3d_icons.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/money.dart';
import '../../core/utils/directions_service.dart';
import '../../core/utils/location_access.dart';
import '../../core/api/rider_api.dart';
import '../../core/widgets/loading_button.dart';
import '../../providers/app_provider.dart';
import '../../models/ride_model.dart';
import '../../models/user_model.dart';
import '../ride/ride_details_screen.dart';
import '../payments/payment_methods_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.destinationAddress,
    this.destinationLat,
    this.destinationLng,
    this.focusDestination = false,
  });

  /// Opens the map already aimed at a place chosen on the home hub.
  final String? destinationAddress;
  final double? destinationLat;
  final double? destinationLng;

  /// Puts the cursor in Where to? when the rider tapped the search field.
  final bool focusDestination;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// A nearby driver shown on the map.
class _NearbyDriver {
  final String id;
  final gmaps.LatLng position;
  final String type;
  const _NearbyDriver(this.id, this.position, this.type);
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  /// Soft charcoal chrome — matches login/signup overlays.
  static const Color _text = Color(0xFF3A3A3A);
  static const Color _textSoft = Color(0xFF6F6F6F);
  static const Color _line = Color(0xFFE8E8E8);

  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  String? _selectedRideType = 'boda';
  /// Street-level zoom used when the camera moves to the rider. Uber-like, not an island view.
  static const double _riderZoom = 16.5;
  /// Automatic zooms only: once when GPS arrives, once more after the sheet padding exists.
  int _autoZooms = 0;
  bool _searching = false;
  double? _estimatedFare;
  int? _eta;
  String _paymentMethod = 'cash';
  double? _toLat;
  double? _toLng;

  final List<_NearbyDriver> _nearbyDrivers = [];
  final _fromFocus = FocusNode();
  final _toFocus = FocusNode();
  gmaps.GoogleMapController? _googleMapController;
  Timer? _nearbyTimer;
  bool _locationLoading = false;
  bool _placesLoading = false;
  int _placesRequest = 0;
  List<Map<String, dynamic>> _placeSuggestions = [];
  bool _searchingPickup = false;
  Map<String, double?> _fares = {}; // rideType -> price after both locations set
  List<gmaps.LatLng> _routePoints = []; // what is drawn (grows during the reveal animation)
  RouteResult? _route; // full road route + distance / duration
  final RouteReveal _reveal = RouteReveal();
  int _routeSeq = 0;
  MapMarkerSet? _markerSet;
  double _topH = 0;
  double _sheetH = 0;
  static String get _placesApiKey => DirectionsService.defaultKey;
  late final places.FlutterGooglePlacesSdk _placesClient =
      places.FlutterGooglePlacesSdk(_placesApiKey, useNewApi: true);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nearbyTimer?.cancel();
    _reveal.cancel();
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _fromFocus.dispose();
    _toFocus.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // No point polling drivers while the app is in the background.
    if (state == AppLifecycleState.resumed) {
      context.read<AppProvider>().refreshActiveRide();
      if (_nearbyTimer == null && context.read<AppProvider>().currentLat != 0) {
        _refreshNearbyDrivers();
        _nearbyTimer = Timer.periodic(const Duration(seconds: 15), (_) => _refreshNearbyDrivers());
      }
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _nearbyTimer?.cancel();
      _nearbyTimer = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_markerSet == null) {
      final ratio = View.of(context).devicePixelRatio;
      MapMarkers.load(ratio).then((set) {
        if (mounted) setState(() => _markerSet = set);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fromFocus.addListener(_onFocusChanged);
    _toFocus.addListener(_onFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = context.read<AppProvider>();
      if (app.currentAddress.isNotEmpty) _fromCtrl.text = app.currentAddress;
      final dest = widget.destinationAddress;
      final destLat = widget.destinationLat;
      final destLng = widget.destinationLng;
      if (dest != null && dest.isNotEmpty && destLat != null && destLng != null) {
        _toCtrl.text = dest;
        _toLat = destLat;
        _toLng = destLng;
      }
      if (widget.focusDestination) _toFocus.requestFocus();
      final def = app.defaultPaymentMethod;
      if (def != null) {
        setState(() => _paymentMethod = def.type == 'card' ? 'bank' : def.type);
      }
      app.refreshAccountCollections();
      _loadCurrentLocation();
      _resumeUnfinishedRide();
    });
  }

  bool _resumeOpen = false;

  /// If the server says this rider still has an unfinished ride (app was closed / reinstalled / second phone),
  /// take them straight back to it. Otherwise offer the rating for a trip that finished while the app was closed.
  Future<void> _resumeUnfinishedRide() async {
    if (_resumeOpen || !mounted) return;
    _resumeOpen = true;
    try {
      final app = context.read<AppProvider>();
      final active = await app.refreshActiveRide();
      if (!mounted) return;
      if (active != null && active.isActive) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => RideDetailsScreen(existingRide: active)));
        if (mounted) _resetAfterRide();
        return;
      }
      final unrated = await app.unratedRide();
      if (!mounted || unrated == null) return;
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => RideDetailsScreen(existingRide: unrated)));
      if (mounted) _resetAfterRide();
    } finally {
      _resumeOpen = false;
    }
  }

  Future<void> _loadCurrentLocation() async {
    if (_locationLoading) return;
    setState(() => _locationLoading = true);
    try {
      final pos = await requestPickupPosition(context);
      if (!mounted || pos == null) return;
      var pickupAddress = 'Current Location (${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)})';
      try {
        // Use the platform geocoder; this avoids calling the Geocoding REST API
        // with a website HTTP-referrer key (mobile REST requests have no Referer).
        final placemarks = await placemarkFromCoordinates(pos.latitude, pos.longitude)
            .timeout(const Duration(seconds: 6));
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final address = [
            p.street, p.subLocality, p.locality, p.administrativeArea, p.country,
          ].whereType<String>().map((v) => v.trim()).where((v) => v.isNotEmpty).toSet().join(', ');
          if (address.isNotEmpty) pickupAddress = address;
        }
      } catch (_) {
        // GPS coordinates remain valid even if reverse geocoding is temporarily unavailable.
      }
      if (!mounted) return;
      context.read<AppProvider>().setCurrentLocation(lat: pos.latitude, lng: pos.longitude, address: pickupAddress);
      _fromCtrl.text = pickupAddress;
      await _autoZoomToRider();
      await _refreshNearbyDrivers();
      _nearbyTimer ??= Timer.periodic(const Duration(seconds: 15), (_) => _refreshNearbyDrivers());
      // If destination was chosen before GPS fixed, load quotes + road route now
      if (_toLat != null && _toLng != null) {
        await _loadAllQuotes();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    } finally { if (mounted) setState(() => _locationLoading = false); }
  }

  Future<void> _refreshNearbyDrivers() async {
    final app = context.read<AppProvider>();
    if (app.currentLat == 0 || app.currentLng == 0) return;
    try {
      final drivers = await RiderApi.nearbyDrivers(app.currentLat, app.currentLng);
      if (!mounted) return;
      final points = <_NearbyDriver>[];
      var n = 0;
      for (final item in drivers) {
        if (item is! Map) continue;
        final data = Map<String, dynamic>.from(item);
        final lat = double.tryParse((data['lat'] ?? data['latitude'] ?? '').toString());
        final lng = double.tryParse((data['lng'] ?? data['longitude'] ?? '').toString());
        if (lat != null && lng != null && lat != 0 && lng != 0) {
          final type = (data['vehicleType'] ?? data['rideType'] ?? data['type'] ?? 'taxi').toString().toLowerCase();
          final id = (data['id'] ?? data['_id'] ?? data['driverId'] ?? 'n$n').toString();
          points.add(_NearbyDriver(id, gmaps.LatLng(lat, lng), type));
          n++;
        }
      }
      setState(() {
        _nearbyDrivers
          ..clear()
          ..addAll(points);
      });
    } catch (_) {
      // Keep last server-provided driver locations during transient network errors.
    }
  }

  Future<void> _searchPlaces(String query, {bool forPickup = false}) async {
    final q = query.trim();
    final requestId = ++_placesRequest;
    setState(() {
      _searchingPickup = forPickup;
      if (!forPickup) {
        _toLat = null;
        _toLng = null;
      }
      _clearRouteState();
      _estimatedFare = null;
      _eta = null;
      _fares = {};
      _placesLoading = false;
      _placeSuggestions = [];
    });
    if (q.length < 3) return;
    if (_placesApiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Google Places key is missing. Configure a native Android/iOS Places API key.'),
      ));
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted || requestId != _placesRequest) return;
    setState(() => _placesLoading = true);
    try {
      // Native SDK requests carry the app identity, unlike REST calls that
      // send an empty HTTP Referer and are rejected by website-restricted keys.
      final response = await _placesClient.findAutocompletePredictions(
        q,
        countries: const ['tz'],
      );
      final normalized = <Map<String, dynamic>>[];
      for (final prediction in response.predictions) {
        if (prediction.placeId.isEmpty || prediction.fullText.isEmpty) continue;
        normalized.add({
          'place_id': prediction.placeId,
          'description': prediction.fullText,
          'structured_formatting': {
            'main_text': prediction.primaryText,
            'secondary_text': prediction.secondaryText,
          },
        });
      }
      if (!mounted || requestId != _placesRequest) return;
      if (normalized.isEmpty) {
        final fallback = await _searchPlacesFallback(q);
        if (!mounted || requestId != _placesRequest) return;
        setState(() => _placeSuggestions = fallback);
        return;
      }
      setState(() => _placeSuggestions = normalized);
    } catch (e) {
      final fallback = await _searchPlacesFallback(q);
      if (!mounted || requestId != _placesRequest) return;
      if (fallback.isNotEmpty) {
        setState(() => _placeSuggestions = fallback);
        return;
      }
      final raw = e.toString();
      final clean = raw.contains('API_ERROR') || raw.contains('403') || raw.contains('PERMISSION_DENIED')
          ? 'Place search is unavailable right now. Try again in a moment.'
          : raw.replaceFirst('Exception: ', '').replaceFirst('PlatformException', 'Search failed');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(clean.length > 140 ? '${clean.substring(0, 140)}…' : clean)));
    } finally {
      if (mounted && requestId == _placesRequest) setState(() => _placesLoading = false);
    }
  }

  Future<List<Map<String, dynamic>>> _searchPlacesFallback(String query) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'jsonv2',
        'limit': '6',
        'countrycodes': 'tz',
      });
      final res = await http.get(uri, headers: {
        'Accept': 'application/json',
        'User-Agent': 'ZenjiGORiders/1.0 (com.zenjigo.riders)',
      }).timeout(const Duration(seconds: 8));
      if (res.statusCode < 200 || res.statusCode >= 300) return [];
      final decoded = jsonDecode(res.body);
      if (decoded is! List) return [];
      final results = <Map<String, dynamic>>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final lat = double.tryParse((item['lat'] ?? '').toString());
        final lng = double.tryParse((item['lon'] ?? '').toString());
        final name = (item['name'] ?? item['display_name'] ?? '').toString().trim();
        final display = (item['display_name'] ?? name).toString().trim();
        if (lat == null || lng == null || display.isEmpty) continue;
        results.add({
          'place_id': 'osm:${item['place_id'] ?? display}',
          'description': display,
          'lat': lat,
          'lng': lng,
          'structured_formatting': {
            'main_text': name.isEmpty ? display.split(',').first.trim() : name,
            'secondary_text': display,
          },
        });
      }
      return results;
    } catch (_) {
      return [];
    }
  }

  Future<void> _commitPlace({
    required double lat,
    required double lng,
    required String address,
  }) async {
    if (!mounted) return;
    final app = context.read<AppProvider>();
    setState(() {
      if (_searchingPickup) {
        _fromCtrl.text = address;
        app.setCurrentLocation(lat: lat, lng: lng, address: address);
      } else {
        _toCtrl.text = address;
        _toLat = lat;
        _toLng = lng;
      }
      _placeSuggestions = [];
      _placesLoading = false;
      _estimatedFare = null;
      _eta = null;
      _fares = {};
      _clearRouteState();
    });
    FocusScope.of(context).unfocus();
    final hasPickup = context.read<AppProvider>().currentLat != 0;
    final hasDest = _toLat != null && _toLng != null;
    if (hasPickup && hasDest) {
      await _loadAllQuotes();
    } else {
      await _updateRoadRoute();
    }
  }

  Future<void> _selectPlace(Map<String, dynamic> place) async {
    final presetLat = double.tryParse((place['lat'] ?? '').toString());
    final presetLng = double.tryParse((place['lng'] ?? '').toString());
    if (presetLat != null && presetLng != null) {
      final main = (place['structured_formatting'] is Map ? (place['structured_formatting']['main_text'] ?? '') : '').toString();
      await _commitPlace(
        lat: presetLat,
        lng: presetLng,
        address: (place['description'] ?? main).toString(),
      );
      return;
    }
    final placeId = (place['place_id'] ?? '').toString();
    if (placeId.isEmpty) return;
    setState(() { _placesLoading = true; _placeSuggestions = []; });
    try {
      if (_placesApiKey.isEmpty) {
        throw Exception('Google Places key is missing. Configure a native Android/iOS Places API key.');
      }
      final response = await _placesClient.fetchPlace(
        placeId,
        fields: const [places.PlaceField.Id, places.PlaceField.Address, places.PlaceField.Location, places.PlaceField.Name],
      );
      final result = response.place;
      final location = result?.latLng;
      if (result == null || location == null) {
        throw Exception('Google Places returned no coordinates for this destination.');
      }
      final lat = location.lat;
      final lng = location.lng;
      if (!mounted) return;
      // Prefer human-readable suggestion name (e.g. "Fuoni Kibondeni"), not Plus Codes
      final main = (place['structured_formatting'] is Map
              ? (place['structured_formatting']['main_text'] ?? '')
              : '')
          .toString();
      final secondary = (place['structured_formatting'] is Map
              ? (place['structured_formatting']['secondary_text'] ?? '')
              : '')
          .toString();
      final suggestedAddress = [main, secondary]
          .where((part) => part.trim().isNotEmpty)
          .join(', ');
      final address = suggestedAddress.isNotEmpty
          ? suggestedAddress
          : (place['description']?.toString() ?? result.address ?? '');
      await _commitPlace(lat: lat, lng: lng, address: address);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    } finally {
      if (mounted) setState(() => _placesLoading = false);
    }
  }

  void _clearRouteState() {
    _routeSeq++;
    _reveal.cancel();
    _routePoints = [];
    _route = null;
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadAllQuotes() async {
    final app = context.read<AppProvider>();
    if (_toLat == null || _toLng == null || app.currentLat == 0) return;
    // Road route and the three fare quotes are independent: run them together.
    final routeFuture = _updateRoadRoute();
    final pickupLat = app.currentLat, pickupLng = app.currentLng;
    final destLat = _toLat!, destLng = _toLng!;
    final selected = _selectedRideType;

    final results = await Future.wait(AppConstants.rideTypes.map((r) async {
      final id = (r['id'] ?? '').toString();
      try {
        final q = await RiderApi.quote(
          rideType: id,
          pickupLat: pickupLat,
          pickupLng: pickupLng,
          destinationLat: destLat,
          destinationLng: destLng,
        );
        final fare = double.tryParse((q['fare'] ?? q['estimatedFare'] ?? q['price'] ?? q['total'] ?? '').toString());
        final dur = int.tryParse((q['durationMin'] ?? q['estimatedDurationMin'] ?? q['eta'] ?? '').toString());
        return MapEntry(id, (fare, dur));
      } catch (_) {
        return MapEntry<String, (double?, int?)>(id, (null, null));
      }
    }));
    if (!mounted) return;
    // Ignore the answer if the user changed the destination meanwhile.
    if (_toLat != destLat || _toLng != destLng) return;

    final fares = <String, double?>{};
    int? eta = _eta;
    for (final e in results) {
      fares[e.key] = e.value.$1;
      final dur = e.value.$2;
      if (dur != null && (eta == null || e.key == selected)) eta = dur;
    }
    setState(() {
      _fares = fares;
      _eta = eta;
      final sel = _selectedRideType;
      if (sel != null && fares[sel] != null) _estimatedFare = fares[sel];
    });
    await routeFuture;
  }

  Future<void> _updateRoadRoute() async {
    final app = context.read<AppProvider>();
    if (app.currentLat == 0 || app.currentLng == 0 || _toLat == null || _toLng == null) {
      if (mounted) setState(_clearRouteState);
      return;
    }
    final seq = ++_routeSeq;
    final result = await DirectionsService.fetch(
      originLat: app.currentLat,
      originLng: app.currentLng,
      destLat: _toLat!,
      destLng: _toLng!,
      apiKey: _placesApiKey,
    );
    // A newer request (or a cleared destination) supersedes this one.
    if (!mounted || seq != _routeSeq) return;
    setState(() {
      _route = result;
      _eta ??= result.durationMinutes;
    });
    _fitRouteOnMap();
    if (result.followsRoads) {
      // Draw the road route in (cheap: ~14 discrete frames).
      _reveal.start(result.points, (visible) {
        if (!mounted || seq != _routeSeq) return;
        setState(() => _routePoints = visible);
      });
    } else {
      setState(() => _routePoints = result.points);
    }
  }

  Future<void> _fitRouteOnMap() async {
    final ctrl = _googleMapController;
    if (ctrl == null) return;
    final app = context.read<AppProvider>();
    final pts = <gmaps.LatLng>[
      ...?_route?.points,
      if (app.currentLat != 0) gmaps.LatLng(app.currentLat, app.currentLng),
      if (_toLat != null && _toLng != null) gmaps.LatLng(_toLat!, _toLng!),
    ];
    final bounds = GeoUtils.boundsOf(pts);
    if (bounds == null) return;
    try {
      await ctrl.animateCamera(gmaps.CameraUpdate.newLatLngBounds(bounds, 56));
    } catch (_) {
      // Map not laid out yet (can happen right after navigation): centre instead.
      try {
        await ctrl.animateCamera(gmaps.CameraUpdate.newLatLngZoom(
          gmaps.LatLng((bounds.southwest.latitude + bounds.northeast.latitude) / 2,
              (bounds.southwest.longitude + bounds.northeast.longitude) / 2),
          13,
        ));
      } catch (_) {}
    }
  }

  Future<void> _recenterOnMe() async {
    final app = context.read<AppProvider>();
    if (app.currentLat == 0 || app.currentLng == 0) {
      await _loadCurrentLocation();
      return;
    }
    await _moveCameraToRider();
  }

  /// Moves the camera onto the rider at street zoom. Map padding keeps the pin
  /// in the gap between the search card and the ride sheet.
  Future<void> _moveCameraToRider() async {
    final app = context.read<AppProvider>();
    final ctrl = _googleMapController;
    if (ctrl == null || app.currentLat == 0 || app.currentLng == 0) return;
    try {
      await ctrl.animateCamera(
        gmaps.CameraUpdate.newLatLngZoom(gmaps.LatLng(app.currentLat, app.currentLng), _riderZoom),
      );
    } catch (_) {}
  }

  Future<void> _autoZoomToRider() async {
    if (_route != null || _autoZooms >= 2) return;
    final app = context.read<AppProvider>();
    if (_googleMapController == null || app.currentLat == 0 || app.currentLng == 0) return;
    _autoZooms++;
    await _moveCameraToRider();
  }

  void _clearDestination() {
    setState(() {
      _toCtrl.clear();
      _toLat = null;
      _toLng = null;
      _estimatedFare = null;
      _eta = null;
      _fares = {};
      _placeSuggestions = [];
      _clearRouteState();
    });
    _recenterOnMe();
  }

  String _bookLabel(AppProvider app) {
    Map<String, dynamic>? ride;
    for (final item in AppConstants.rideTypes) {
      if (item['id'] == _selectedRideType) ride = item;
    }
    final name = ride == null ? '' : (app.isSwahili ? ride['nameSw'] : ride['name']).toString();
    if (name.isEmpty) return app.t('Choose a ride', 'Chagua usafiri');
    return app.t('Select $name', 'Chagua $name');
  }

  Future<void> _applyDestination({
    required String address,
    required double lat,
    required double lng,
  }) async {
    setState(() {
      _toCtrl.text = address;
      _toLat = lat;
      _toLng = lng;
      _estimatedFare = null;
      _eta = null;
      _fares = {};
      _placeSuggestions = [];
      _clearRouteState();
    });
    FocusScope.of(context).unfocus();
    if (context.read<AppProvider>().currentLat != 0) await _loadAllQuotes();
  }

  String _shortAddress(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final first = trimmed.split(',').first.trim();
    return first.isEmpty ? trimmed : first;
  }

  void _selectRide(String rideType) {
    setState(() {
      _selectedRideType = rideType;
      _estimatedFare = _fares[rideType];
      // keep eta if we already have one from quotes
    });
    // Retry quote for this type if missing
    if (_fares[rideType] == null && _toLat != null) {
      _loadAllQuotes();
    }
  }

  Future<void> _requestRide() async {
    final app = context.read<AppProvider>();
    if (_toCtrl.text.isEmpty || _selectedRideType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t('Select destination and ride type', 'Chagua mahali na aina ya usafiri'))),
      );
      return;
    }
    // Wallet balance check
    if (_paymentMethod == 'wallet') {
      if (_estimatedFare == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Get a live quote before booking with your wallet.')));
        return;
      }
      final fare = (_estimatedFare! - app.pendingDiscount).clamp(0, double.infinity).toDouble();
      if (!app.hasSufficientWallet(fare)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(app.t('Insufficient wallet balance', 'Salio la pochi haitoshi'))),
        );
        return;
      }
    }
    // Never let a rider start a booking that the server will refuse: send them to their unfinished ride instead.
    final unfinished = await app.refreshActiveRide();
    if (!mounted) return;
    if (unfinished != null && unfinished.isActive) {
      final open = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(app.t('You have a ride in progress', 'Una safari inayoendelea')),
          content: Text(app.t(
            'Finish or cancel your current ride before booking a new one.',
            'Maliza au ghairi safari yako ya sasa kabla ya kuomba nyingine.',
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(app.t('Not now', 'Baadaye'))),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(app.t('Open my ride', 'Fungua safari yangu'))),
          ],
        ),
      );
      if (open == true && mounted) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => RideDetailsScreen(existingRide: unfinished)));
        if (mounted) _resetAfterRide();
      }
      return;
    }
    if (app.currentLat == 0 || app.currentLng == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('A real pickup location is required. Enable location services and retry.')));
      return;
    }
    if (_toLat == null || _toLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a destination from Google Places suggestions so real map coordinates can be used.')));
      return;
    }

    setState(() => _searching = true);
    // Optional live quote for better fare display
    try {
      final q = await RiderApi.quote(
        rideType: _selectedRideType == 'airport' ? 'taxi' : (_selectedRideType ?? 'boda'),
        pickupLat: app.currentLat,
        pickupLng: app.currentLng,
        destinationLat: _toLat!,
        destinationLng: _toLng!,
      );
      final quoteFare = q['fare'] ?? q['estimatedFare'] ?? q['total'] ?? q['amount'];
      if (quoteFare != null) _estimatedFare = double.tryParse(quoteFare.toString()) ?? _estimatedFare;
      final quoteDuration = q['durationMin'] ?? q['estimatedDurationMin'];
      if (quoteDuration != null) _eta = int.tryParse(quoteDuration.toString()) ?? _eta;
    } catch (e) {
      if (_estimatedFare == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not get a live fare quote: ${e.toString().replaceFirst('Exception: ', '')}')));
          setState(() => _searching = false);
        }
        return;
      }
    }
    if (!mounted) return;
    setState(() => _searching = false);

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RideDetailsScreen(
          rideType: _selectedRideType!,
          from: _fromCtrl.text,
          to: _toCtrl.text,
          fare: _estimatedFare,
          eta: _eta,
          fromLat: app.currentLat,
          fromLng: app.currentLng,
          toLat: _toLat,
          toLng: _toLng,
          paymentMethod: _paymentMethod,
          promoCode: app.pendingPromoCode,
          discount: app.pendingDiscount,
        ),
      ),
    );
    // Back from the ride screen (completed, cancelled or dismissed): wipe the previous trip from the
    // booking form and the map so the next booking starts clean.
    if (!mounted) return;
    _resetAfterRide();
  }

  void _resetAfterRide() {
    setState(() {
      _toCtrl.clear();
      _toLat = null;
      _toLng = null;
      _estimatedFare = null;
      _eta = null;
      _fares = {};
      _placeSuggestions = [];
      _searching = false;
      _clearRouteState();
    });
    context.read<AppProvider>().refreshWallet();
    _recenterOnMe();
  }

  void _pickPaymentMethod() async {
    final app = context.read<AppProvider>();
    final look = ZenjiTheme.of(context);
    final methods = app.user?.paymentMethods ?? const <PaymentMethodModel>[];
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(ZenjiMetrics.radiusSheet)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(height: 14),
                Text(
                  app.t('Choose payment method', 'Chagua njia ya malipo'),
                  style: ZenjiType.text(size: 18, weight: FontWeight.w700, color: _text),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Zenji3dIcon(asset: Zenji3dIcons.cash, size: 40, padding: 2),
                  title: Text(app.t('Cash', 'Fedha taslimu'), style: ZenjiType.body(_text)),
                  subtitle: Text(
                    app.t('Pay the driver after the ride', 'Lipa dereva baada ya safari'),
                    style: ZenjiType.meta(_textSoft),
                  ),
                  trailing: _paymentMethod == 'cash'
                      ? ZIcon(ZenjiIcons.check, color: look.action, size: 20, strokeWidth: ZIcon.fieldStroke)
                      : null,
                  onTap: () => Navigator.pop(ctx, 'cash'),
                ),
                if (app.walletBalance > 0)
                  ListTile(
                    leading: const Zenji3dIcon(asset: Zenji3dIcons.wallet, size: 40, padding: 2),
                    title: Text(app.t('ZenjiGO Wallet', 'Pochi ya ZenjiGO'), style: ZenjiType.body(_text)),
                    subtitle: Text('${formatTzs(app.walletBalance)} available', style: ZenjiType.meta(_textSoft)),
                    trailing: _paymentMethod == 'wallet'
                        ? ZIcon(ZenjiIcons.check, color: look.action, size: 20, strokeWidth: ZIcon.fieldStroke)
                        : null,
                    onTap: () => Navigator.pop(ctx, 'wallet'),
                  ),
                ...methods.map((m) {
                  final isCard = m.type == 'bank';
                  final label = isCard
                      ? app.t('Bank Card', 'Kadi ya benki')
                      : (m.provider ?? app.t('Mobile Money', 'Pesa ya simu'));
                  final detail = isCard ? '•••• ${m.cardLast4 ?? ''}' : (m.accountNumber ?? '');
                  return ListTile(
                    leading: isCard
                        ? ZIcon(ZenjiIcons.card, color: look.action, size: 22, strokeWidth: ZIcon.fieldStroke)
                        : const Zenji3dIcon(asset: Zenji3dIcons.mobileMoney, size: 40, padding: 2),
                    title: Text(label, style: ZenjiType.body(_text)),
                    subtitle: Text(detail, style: ZenjiType.meta(_textSoft)),
                    trailing: _paymentMethod == m.type
                        ? ZIcon(ZenjiIcons.check, color: look.action, size: 20, strokeWidth: ZIcon.fieldStroke)
                        : null,
                    onTap: () => Navigator.pop(ctx, m.type),
                  );
                }),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentMethodsScreen()));
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: look.action,
                    side: const BorderSide(color: _line),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: ZIcon(ZenjiIcons.addCard, size: 18, color: look.action, strokeWidth: ZIcon.fieldStroke),
                  label: Text(
                    app.t('Add / manage payment methods', 'Ongeza / simamia njia za malipo'),
                    style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.action),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected != null) setState(() => _paymentMethod = selected);
  }

  void _pickSavedDestination() async {
    final app = context.read<AppProvider>();
    final look = ZenjiTheme.of(context);
    final locs = app.user?.savedLocations ?? [];
    if (locs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t('No saved locations', 'Hakuna maeneo yaliyohifadhiwa'))),
      );
      return;
    }
    final picked = await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(ZenjiMetrics.radiusSheet)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                app.t('Saved places', 'Maeneo yaliyohifadhiwa'),
                style: ZenjiType.text(size: 18, weight: FontWeight.w700, color: _text),
              ),
            ),
            ...locs.map(
              (l) => ListTile(
                leading: ZIcon(
                  ZenjiIcons.savedFilled,
                  size: 20,
                  color: look.action,
                  strokeWidth: ZIcon.fieldStroke,
                ),
                title: Text(l.label, style: ZenjiType.body(_text)),
                subtitle: Text(l.address, style: ZenjiType.meta(_textSoft)),
                onTap: () => Navigator.pop(ctx, l),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _toCtrl.text = picked.address;
        _toLat = picked.lat;
        _toLng = picked.lng;
        _estimatedFare = null;
        _eta = null;
        _fares = {};
        _placeSuggestions = [];
        _clearRouteState();
      });
      if (context.read<AppProvider>().currentLat != 0) await _loadAllQuotes();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final isDark = app.isDark;
    final mq = MediaQuery.of(context);
    final hasPickup = app.currentLat != 0 && app.currentLng != 0;
    final searchActive = _fromFocus.hasFocus || _toFocus.hasFocus;
    final route = _route;
    final markers = _markerSet;
    final accent = MapUi.accent(isDark);

    return MediaQuery(
      // Large system font sizes must not break the layout on small phones.
      data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2)),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: LayoutBuilder(builder: (context, box) {
          final compact = box.maxHeight < 640 || box.maxWidth < 360;
          final panelWidth = box.maxWidth > 600 ? 520.0 : box.maxWidth;
          final sideGap = box.maxWidth > 600 ? 0.0 : (compact ? 10.0 : 14.0);
          final safeTop = mq.padding.top;
          final mapTopPad = safeTop + 8 + _topH;

          final polylines = <gmaps.Polyline>{
            if (_routePoints.length >= 2 && route != null && route.followsRoads)
              ...MapUi.routeLine(
                id: 'trip',
                points: _routePoints,
                isDark: isDark,
                width: 6,
                core: MapUi.accent(isDark),
              ),
            if (_routePoints.length >= 2 && route != null && !route.followsRoads)
              ...MapUi.secondaryLine(id: 'trip', points: _routePoints, isDark: isDark),
          };

          final mapMarkers = <gmaps.Marker>{
            if (hasPickup)
              gmaps.Marker(
                markerId: const gmaps.MarkerId('rider-pickup'),
                position: gmaps.LatLng(app.currentLat, app.currentLng),
                icon: markers?.pickup ?? gmaps.BitmapDescriptor.defaultMarker,
                anchor: const Offset(0.5, 0.5),
                zIndexInt: 3,
                consumeTapEvents: true,
              ),
            if (markers != null)
              for (final d in _nearbyDrivers)
                gmaps.Marker(
                  markerId: gmaps.MarkerId('driver-${d.id}'),
                  position: d.position,
                  icon: markers.nearbyFor(d.type),
                  anchor: const Offset(0.5, 0.5),
                  zIndexInt: 1,
                  consumeTapEvents: true,
                ),
            if (_toLat != null && _toLng != null)
              gmaps.Marker(
                markerId: const gmaps.MarkerId('destination'),
                position: gmaps.LatLng(_toLat!, _toLng!),
                icon: markers?.destination ??
                    gmaps.BitmapDescriptor.defaultMarkerWithHue(gmaps.BitmapDescriptor.hueOrange),
                anchor: const Offset(0.5, 0.95),
                zIndexInt: 4,
                consumeTapEvents: true,
              ),
          };

          return Stack(
            children: [
              gmaps.GoogleMap(
                style: MapStyles.light,
                padding: EdgeInsets.only(top: mapTopPad, bottom: _sheetH, left: 0, right: 0),
                onMapCreated: (controller) {
                  _googleMapController = controller;
                  if (_route != null) {
                    _fitRouteOnMap();
                  } else {
                    _autoZoomToRider();
                  }
                },
                initialCameraPosition: gmaps.CameraPosition(
                  target: hasPickup
                      ? gmaps.LatLng(app.currentLat, app.currentLng)
                      : const gmaps.LatLng(-6.1659, 39.2026),
                  zoom: hasPickup ? _riderZoom : 14,
                ),
                myLocationEnabled: hasPickup,
                myLocationButtonEnabled: false, // replaced by our own button below
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                compassEnabled: false,
                rotateGesturesEnabled: false,
                tiltGesturesEnabled: false,
                buildingsEnabled: false,
                trafficEnabled: false,
                minMaxZoomPreference: const gmaps.MinMaxZoomPreference(8, 20),
                polylines: polylines,
                markers: mapMarkers,
              ),

              // ---------------------------------------------------------- top: route pill OR search card
              if (!searchActive)
                Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: panelWidth),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(sideGap, 8, sideGap, 0),
                        child: SizeReporter(
                          onHeight: (h) {
                            if ((h - _topH).abs() > 1 && mounted) setState(() => _topH = h);
                          },
                          child: _toLat != null
                              ? _buildRoutePill(app)
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (Navigator.canPop(context)) ...[
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: MapCircleButton(
                                          icon: ZenjiIcons.arrowBack,
                                          isDark: isDark,
                                          tooltip: app.t('Back', 'Rudi'),
                                          onTap: () => Navigator.pop(context),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    _buildSearchCard(app, compact: compact, accentBorder: false),
                                  ],
                                ),
                        ),
                      ),
                    ).animate().fadeIn(duration: 250.ms).slideY(begin: -0.12, end: 0, duration: 250.ms),
                  ),
                ),

              // Full-screen Route composer (inspiration: search / keyboard mode)
              if (searchActive)
                Positioned.fill(
                  child: Material(
                    color: Colors.white,
                    child: SafeArea(
                      child: SizeReporter(
                        onHeight: (h) {
                          if ((h - _topH).abs() > 1 && mounted) setState(() => _topH = h);
                        },
                        child: _buildRouteComposer(app, compact, box.maxHeight),
                      ),
                    ),
                  ),
                ),

              // ---------------------------------------------------------- map buttons
              Positioned(
                right: sideGap + 2,
                bottom: (_sheetH > 0 ? _sheetH : ZenjiMetrics.floatingNavClearance(context)) + 12,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: searchActive ? 0 : 1,
                  child: IgnorePointer(
                    ignoring: searchActive,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (route != null) ...[
                          MapCircleButton(
                            icon: ZenjiIcons.fitRoute,
                            isDark: isDark,
                            tooltip: app.t('Show whole trip', 'Onyesha safari nzima'),
                            onTap: _fitRouteOnMap,
                          ),
                          const SizedBox(height: 10),
                        ],
                        MapCircleButton(
                          icon: _locationLoading ? ZenjiIcons.waiting : ZenjiIcons.myLocation,
                          isDark: isDark,
                          tooltip: app.t('My location', 'Eneo langu'),
                          onTap: _recenterOnMe,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Honest hint if Google *and* OSRM were unreachable.
              if (route != null && !route.followsRoads && !searchActive)
                Positioned(
                  left: sideGap + 2,
                  bottom: (_sheetH > 0 ? _sheetH : ZenjiMetrics.floatingNavClearance(context)) + 14,
                  child: RouteInfoChip(
                    duration: route.durationLabel,
                    distance: route.distanceLabel,
                    isDark: isDark,
                    approximate: true,
                  ),
                ),

              // ---------------------------------------------------------- bottom sheet
              Align(
                alignment: Alignment.bottomCenter,
                child: IgnorePointer(
                  ignoring: searchActive,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: ZenjiMetrics.floatingNavClearance(context)),
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      offset: searchActive ? const Offset(0, 1) : Offset.zero,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: searchActive ? 0 : 1,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: panelWidth,
                            maxHeight: box.maxHeight * (compact ? 0.55 : 0.48),
                          ),
                          child: SizeReporter(
                            onHeight: (h) {
                              final total = h + ZenjiMetrics.floatingNavClearance(context);
                              final sheetJustLanded = _sheetH < 40 && total > 40;
                              if ((total - _sheetH).abs() > 1 && mounted) setState(() => _sheetH = total);
                              if (sheetJustLanded) _autoZoomToRider();
                            },
                            child: _buildRideSheet(app, isDark, compact, accent),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // ------------------------------------------------------------------ search / route composer

  Widget _buildRoutePill(AppProvider app) {
    final look = ZenjiTheme.of(context);
    final from = _shortAddress(_fromCtrl.text.isEmpty
        ? app.t('Pickup', 'Kuondoka')
        : _fromCtrl.text);
    final to = _shortAddress(_toCtrl.text.isEmpty
        ? app.t('Dropoff', 'Kufika')
        : _toCtrl.text);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => _toFocus.requestFocus(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _line),
          ),
          child: Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: app.t('Close', 'Funga'),
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    _clearDestination();
                  }
                },
                icon: const ZIcon(
                  ZenjiIcons.close,
                  size: ZIcon.fieldSize,
                  color: _text,
                  strokeWidth: ZIcon.fieldStroke,
                ),
              ),
              Expanded(
                child: Text(
                  '$from → $to',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: ZenjiType.text(size: 14, weight: FontWeight.w700, color: look.ink),
                ),
              ),
              const SizedBox(width: 44),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRouteComposer(AppProvider app, bool compact, double availableHeight) {
    final look = ZenjiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 8, 8),
          child: Row(
            children: [
              IconButton(
                onPressed: () => FocusScope.of(context).unfocus(),
                icon: const ZIcon(
                  ZenjiIcons.close,
                  size: 20,
                  color: _text,
                  strokeWidth: ZIcon.fieldStroke,
                ),
              ),
              Expanded(
                child: Text(
                  app.t('Route', 'Njia'),
                  textAlign: TextAlign.center,
                  style: ZenjiType.text(size: 17, weight: FontWeight.w700, color: _text),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildSearchCard(app, compact: compact, accentBorder: true),
        ),
        if (_placesLoading)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                minHeight: 2,
                color: look.action,
                backgroundColor: look.actionWash,
              ),
            ),
          ),
        Expanded(
          child: _placeSuggestions.isNotEmpty
              ? _buildSuggestionList(availableHeight)
              : _buildQuickPlaces(app),
        ),
      ],
    );
  }

  Widget _buildSearchCard(
    AppProvider app, {
    required bool compact,
    required bool accentBorder,
  }) {
    final look = ZenjiTheme.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(12, compact ? 6 : 8, 6, compact ? 6 : 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentBorder ? look.action : _line, width: accentBorder ? 1.5 : 1),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: look.action, width: 2.5),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: _line,
                    ),
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: _text,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _searchRow(
                    hint: app.t('Pickup location', 'Eneo la kuchukuliwa'),
                    ctrl: _fromCtrl,
                    focus: _fromFocus,
                    onChanged: (v) => _searchPlaces(v, forPickup: true),
                    trailing: IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: app.t('Use my location', 'Tumia eneo langu'),
                      icon: ZIcon(
                        ZenjiIcons.gps,
                        size: ZIcon.fieldSize,
                        color: _textSoft,
                        strokeWidth: ZIcon.fieldStroke,
                      ),
                      onPressed: () {
                        FocusScope.of(context).unfocus();
                        _loadCurrentLocation();
                      },
                    ),
                  ),
                  const Divider(height: 1, color: _line),
                  _searchRow(
                    hint: app.t('Dropoff location', 'Mahali pa kushuka'),
                    ctrl: _toCtrl,
                    focus: _toFocus,
                    emphasize: true,
                    onChanged: (v) => _searchPlaces(v, forPickup: false),
                    trailing: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _toCtrl,
                      builder: (_, v, __) => v.text.isEmpty
                          ? const SizedBox(width: 40, height: 40)
                          : IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: app.t('Clear', 'Futa'),
                              icon: const ZIcon(
                                ZenjiIcons.close,
                                size: ZIcon.fieldSize,
                                color: _textSoft,
                                strokeWidth: ZIcon.fieldStroke,
                              ),
                              onPressed: _clearDestination,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionList(double availableHeight) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: _placeSuggestions.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 52, color: _line),
      itemBuilder: (context, index) {
        final place = _placeSuggestions[index];
        final fmt = place['structured_formatting'];
        final mainText =
            (fmt is Map ? (fmt['main_text'] ?? place['description']) : place['description']).toString();
        final secondary = (fmt is Map ? (fmt['secondary_text'] ?? '') : '').toString();
        return ListTile(
          leading: const ZIcon(
            ZenjiIcons.place,
            size: ZIcon.fieldSize,
            color: _textSoft,
            strokeWidth: ZIcon.fieldStroke,
          ),
          title: Text(
            mainText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ZenjiType.text(size: 14, weight: FontWeight.w600, color: _text),
          ),
          subtitle: secondary.isEmpty
              ? null
              : Text(secondary, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZenjiType.meta(_textSoft)),
          onTap: () => _selectPlace(place),
        );
      },
    );
  }

  Widget _buildQuickPlaces(AppProvider app) {
    final saved = app.user?.savedLocations ?? const <SavedLocationModel>[];
    SavedLocationModel? home;
    for (final loc in saved) {
      if (loc.label.toLowerCase() == 'home') {
        home = loc;
        break;
      }
    }
    final recents = <RideModel>[];
    for (final ride in app.rideHistory) {
      if (ride.toAddress.trim().isEmpty || ride.toLat == 0 || ride.toLng == 0) continue;
      recents.add(ride);
      if (recents.length >= 6) break;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (home != null && home.lat != null && home.lng != null) ...[
          _quickPlaceTile(
            icon: ZenjiIcons.home,
            title: app.t('Home', 'Nyumbani'),
            subtitle: home.address,
            onTap: () {
              final place = home!;
              _applyDestination(address: place.address, lat: place.lat!, lng: place.lng!);
            },
          ),
          if (recents.isNotEmpty) const Divider(height: 1, indent: 52, color: _line),
        ],
        for (var i = 0; i < recents.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: 52, color: _line),
          Builder(builder: (_) {
            final ride = recents[i];
            return _quickPlaceTile(
              icon: ZenjiIcons.history,
              title: _shortAddress(ride.toAddress),
              subtitle: ride.toAddress,
              onTap: () => _applyDestination(
                address: ride.toAddress,
                lat: ride.toLat,
                lng: ride.toLng,
              ),
            );
          }),
        ],
        if (home == null && recents.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              app.t('Search for a dropoff location', 'Tafuta mahali pa kushuka'),
              textAlign: TextAlign.center,
              style: ZenjiType.meta(_textSoft),
            ),
          ),
      ],
    );
  }

  Widget _quickPlaceTile({
    required ZenjiIconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: ZIcon(icon, size: ZIcon.fieldSize, color: _textSoft, strokeWidth: ZIcon.fieldStroke),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZenjiType.text(size: 14, weight: FontWeight.w600, color: _text)),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZenjiType.meta(_textSoft)),
      onTap: onTap,
    );
  }

  Widget _searchRow({
    required String hint,
    required TextEditingController ctrl,
    required FocusNode focus,
    required ValueChanged<String> onChanged,
    required Widget trailing,
    bool emphasize = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: ctrl,
            focusNode: focus,
            onChanged: onChanged,
            maxLines: 1,
            textInputAction: TextInputAction.search,
            style: emphasize ? ZenjiType.whereTo(_text) : ZenjiType.body(_text),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: emphasize ? ZenjiType.whereTo(_textSoft) : ZenjiType.body(_textSoft),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        trailing,
      ],
    );
  }

  // ------------------------------------------------------------------ bottom sheet

  Widget _buildRideSheet(AppProvider app, bool isDark, bool compact, Color accent) {
    final look = ZenjiTheme.of(context);
    final hPad = compact ? 14.0 : 18.0;
    final paymentName = AppConstants.paymentMethods
        .firstWhere(
          (m) => m['id'] == _paymentMethod,
          orElse: () => AppConstants.paymentMethods[0],
        )['name']
        .toString();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(ZenjiMetrics.radiusSheet)),
        border: Border(top: BorderSide(color: _line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(2)),
          ),
          Flexible(
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 4),
              shrinkWrap: true,
              itemCount: AppConstants.rideTypes.length,
              separatorBuilder: (_, __) => const Divider(height: 1, color: _line),
              itemBuilder: (_, i) => _rideTile(app, AppConstants.rideTypes[i], compact),
            ),
          ),
          if (app.pendingPromoCode != null)
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 4),
              child: Row(
                children: [
                  ZIcon(ZenjiIcons.offerApplied, size: 16, color: look.success, strokeWidth: ZIcon.fieldStroke),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Promo ${app.pendingPromoCode} (-${formatTzs(app.pendingDiscount, withCurrency: false)})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ZenjiType.text(size: 12, weight: FontWeight.w600, color: look.success),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      app.clearPromo();
                      setState(() {});
                    },
                    child: Text(app.t('Clear', 'Futa'), style: ZenjiType.text(size: 12, weight: FontWeight.w600, color: _textSoft)),
                  ),
                ],
              ),
            ),
          if (app.activeRide != null && app.activeRide!.isActive)
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 6),
              child: Material(
                color: look.actionWash,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => RideDetailsScreen(existingRide: app.activeRide)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    child: Row(
                      children: [
                        ZIcon(ZenjiIcons.activeRide, color: look.action, size: 20, strokeWidth: ZIcon.fieldStroke),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            app.t('Active ride · ${app.activeRide!.status}', 'Safari hai · ${app.activeRide!.status}'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ZenjiType.text(size: 14, weight: FontWeight.w700, color: _text),
                          ),
                        ),
                        const ZIcon(ZenjiIcons.chevron, size: 18, color: _textSoft, strokeWidth: ZIcon.fieldStroke),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 6, hPad, compact ? 12 : 16),
            child: Row(
              children: [
                InkWell(
                  onTap: _pickPaymentMethod,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          paymentName,
                          style: ZenjiType.text(size: 14, weight: FontWeight.w600, color: _text),
                        ),
                        const SizedBox(width: 2),
                        const ZIcon(
                          ZenjiIcons.arrowDown,
                          size: 16,
                          color: _textSoft,
                          strokeWidth: ZIcon.fieldStroke,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LoadingButton(
                    text: _bookLabel(app),
                    isLoading: _searching,
                    onPressed: _requestRide,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rideTile(AppProvider app, Map<String, dynamic> r, bool compact) {
    final look = ZenjiTheme.of(context);
    final id = (r['id'] ?? '').toString();
    final selected = _selectedRideType == id;
    final recommended = id == 'boda';
    final fare = _fares[id];
    final hasQuoteContext = _toLat != null && context.read<AppProvider>().currentLat != 0;
    final seats = (r['seats'] as int?) ?? 1;
    final seatLabel = seats == 1 ? app.t('1 seat', 'Kiti 1') : app.t('$seats seats', 'Viti $seats');
    final String subtitle;
    if (_fares.containsKey(id) && fare == null) {
      subtitle = app.t('Tap to retry quote', 'Gusa kujaribu tena');
    } else if (!_fares.containsKey(id) && hasQuoteContext) {
      subtitle = app.t('Getting quote…', 'Inapata bei…');
    } else if (fare != null && _eta != null) {
      subtitle = '$_eta min · $seatLabel';
    } else {
      subtitle = seatLabel;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _selectRide(id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: EdgeInsets.symmetric(vertical: selected ? 4 : 0),
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: compact ? 10 : 12),
          decoration: BoxDecoration(
            color: selected ? look.actionWash : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: selected ? Border.all(color: look.action, width: 1.5) : null,
          ),
          child: Row(
            children: [
              Builder(builder: (_) {
                final icon3d = r['icon3d'] as String?;
                const tileSize = 42.0;
                if (icon3d != null) {
                  return Zenji3dIcon(asset: icon3d, size: tileSize, padding: 2, backgroundColor: Colors.transparent, borderRadius: 12);
                }
                return ZIcon(
                  r['icon'] as ZenjiIconData,
                  size: 24,
                  color: look.action,
                  strokeWidth: ZIcon.fieldStroke,
                );
              }),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            (app.isSwahili ? r['nameSw'] : r['name']).toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ZenjiType.rideName(_text),
                          ),
                        ),
                        if (recommended) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: look.action,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              app.t('RECOMMENDED', 'IMEPENDEKEZWA'),
                              style: ZenjiType.text(size: 9, weight: FontWeight.w700, color: Colors.white),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZenjiType.meta(_textSoft)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (fare != null)
                Text(formatTzs(fare), style: ZenjiType.price(_text))
              else if (_fares.isEmpty && hasQuoteContext)
                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: look.action)),
            ],
          ),
        ),
      ),
    );
  }
}
