import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/zenji_3d_icons.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/utils/money.dart';
import '../../models/ride_model.dart';
import '../../models/user_model.dart';
import '../../providers/app_provider.dart';
import '../chat/chat_list_screen.dart';
import '../extras/parcel_screen.dart';
import '../extras/promotions_screen.dart';
import '../extras/tour_packages_screen.dart';
import '../profile/saved_locations_screen.dart';
import '../ride/ride_details_screen.dart';
import '../wallet/wallet_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';

/// The rider's front door. No map: services, balance, and where they are going.
/// The map opens only when they start a ride.
class HomeHubScreen extends StatefulWidget {
  const HomeHubScreen({super.key});

  @override
  State<HomeHubScreen> createState() => _HomeHubScreenState();
}

class _HomeHubScreenState extends State<HomeHubScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = context.read<AppProvider>();
      app.refreshWallet();
      app.refreshRideHistory();
      app.refreshAccountCollections();
      app.refreshActiveRide();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final name = _firstName(app.user?.fullName ?? '');
    final home = _labeled(app.user?.savedLocations ?? const [], 'home');
    final work = _labeled(app.user?.savedLocations ?? const [], 'work');
    final last = _lastTrip(app.rideHistory);
    final bottom = ZenjiMetrics.floatingNavClearance(context);

    return Scaffold(
      backgroundColor: look.card,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 12, 16, bottom + 16),
          children: [
            _header(app, look, name),
            const SizedBox(height: 20),
            _balanceCard(app, look),
            const SizedBox(height: 20),
            _services(app, look),
            const SizedBox(height: 16),
            _whereTo(app, look),
            const SizedBox(height: 8),
            _placeRow(
              look,
              icon: ZenjiIcons.home,
              title: app.t('Home', 'Nyumbani'),
              subtitle: home?.address.isNotEmpty == true
                  ? home!.address
                  : app.t('Add home address', 'Ongeza anwani ya nyumbani'),
              filled: home != null,
              onTap: () => home == null ? _addPlace() : _openSaved(home),
              onAdd: home == null ? _addPlace : null,
            ),
            Divider(height: 1, thickness: 1, color: look.line, indent: 52),
            _placeRow(
              look,
              icon: ZenjiIcons.work,
              title: app.t('Work', 'Kazi'),
              subtitle: work?.address.isNotEmpty == true
                  ? work!.address
                  : app.t('Add work address', 'Ongeza anwani ya kazi'),
              filled: work != null,
              onTap: () => work == null ? _addPlace() : _openSaved(work),
              onAdd: work == null ? _addPlace : null,
            ),
            if (last != null) ...[
              Divider(height: 1, thickness: 1, color: look.line, indent: 52),
              _placeRow(
                look,
                icon: ZenjiIcons.history,
                title: last.toAddress,
                subtitle: app.t('Last trip', 'Safari ya mwisho'),
                filled: true,
                onTap: () => _openRide(
                  address: last.toAddress,
                  lat: last.toLat,
                  lng: last.toLng,
                ),
              ),
            ],
            if (app.activeRide != null && app.activeRide!.isActive) ...[
              const SizedBox(height: 12),
              _activeRide(app, look),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header(AppProvider app, ZenjiTheme look, String name) {
    final hello = name.isEmpty
        ? app.t('Hello', 'Habari')
        : app.t('Hello, $name', 'Habari, $name');
    final helloStyle = ZenjiType.text(size: 24, weight: FontWeight.w600, height: 1.15, color: look.ink);
    final unread = app.totalUnreadChats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(hello, maxLines: 1, overflow: TextOverflow.ellipsis, style: helloStyle),
            ),
            const SizedBox(width: 4),
            _headerIcon(
              look,
              icon: ZenjiIcons.chat,
              onTap: () {
                app.refreshConversations();
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatListScreen()));
              },
              badge: unread,
            ),
            const SizedBox(width: 4),
            _headerIcon(
              look,
              icon: ZenjiIcons.notifications,
              onTap: _openNotifications,
            ),
          ],
        ),
        Text(
          app.t('Let’s get moving', 'Twende pamoja'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ZenjiType.text(size: 14, weight: FontWeight.w500, height: 1.2, color: look.mist),
        ),
      ],
    );
  }

  Widget _headerIcon(
    ZenjiTheme look, {
    required ZenjiIconData icon,
    required VoidCallback onTap,
    int badge = 0,
  }) {
    Widget child = SizedBox(
      width: 28,
      height: 28,
      child: Center(child: ZIcon(icon, color: look.ink, size: 18)),
    );
    if (badge > 0) {
      child = Badge(
        label: Text(badge > 9 ? '9+' : '$badge'),
        child: child,
      );
    }
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: child,
        ),
      ),
    );
  }

  Widget _balanceCard(AppProvider app, ZenjiTheme look) {
    final trips = app.rideHistory.length;
    final onBrand = look.onAction;
    final soft = onBrand.withValues(alpha: 0.78);
    final divider = onBrand.withValues(alpha: 0.28);
    return Material(
      color: look.action,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen())),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Image.asset(Zenji3dIcons.wallet, width: 48, height: 48, fit: BoxFit.contain, filterQuality: FilterQuality.high),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatTzs(app.walletBalance),
                      style: ZenjiType.text(size: 18, weight: FontWeight.w700, color: onBrand),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      app.t('View my balance', 'Angalia salio'),
                      style: ZenjiType.text(size: 12, weight: FontWeight.w500, color: soft),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 36, color: divider),
              const SizedBox(width: 16),
              SizedBox(
                width: 64,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$trips',
                      style: ZenjiType.text(size: 18, weight: FontWeight.w700, color: onBrand),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      app.t('trips', 'safari'),
                      style: ZenjiType.text(size: 12, weight: FontWeight.w500, color: soft),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _services(AppProvider app, ZenjiTheme look) {
    final byId = <String, _Service>{
      'delivery': _Service(
        asset: Zenji3dIcons.parcel,
        title: app.t('Delivery', 'Usafirishaji'),
        subtitle: app.t('Send or receive', 'Tuma au pokea'),
        onTap: () {
          app.markServiceUsed('delivery');
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ParcelScreen()));
        },
      ),
      'rides': _rideService(app),
      'tours': _Service(
        asset: Zenji3dIcons.tours,
        title: app.t('Tours', 'Ziara'),
        subtitle: app.t('Island trips', 'Ziara za kisiwa'),
        onTap: () {
          app.markServiceUsed('tours');
          Navigator.push(context, MaterialPageRoute(builder: (_) => const TourPackagesScreen()));
        },
      ),
      'offers': _Service(
        asset: Zenji3dIcons.offers,
        title: app.t('Offers', 'Ofa'),
        subtitle: app.t('Deals for you', 'Ofa zako'),
        onTap: () {
          app.markServiceUsed('offers');
          Navigator.push(context, MaterialPageRoute(builder: (_) => const PromotionsScreen()));
        },
      ),
    };
    final tiles = [
      for (final id in app.orderedServices())
        if (byId[id] != null) byId[id]!,
    ];
    while (tiles.length < 4) {
      for (final id in AppProvider.defaultServiceOrder) {
        if (tiles.length >= 4) break;
        final tile = byId[id];
        if (tile != null && !tiles.contains(tile)) tiles.add(tile);
      }
      break;
    }

    Widget row(_Service left, _Service right) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _serviceCard(look, left)),
          const SizedBox(width: 12),
          Expanded(child: _serviceCard(look, right)),
        ],
      );
    }

    return Column(
      children: [
        row(tiles[0], tiles[1]),
        const SizedBox(height: 12),
        row(tiles[2], tiles[3]),
      ],
    );
  }

  _Service _rideService(AppProvider app) {
    final type = app.lastRideType;
    final asset = Zenji3dIcons.forRideType(type) ?? Zenji3dIcons.taxi;
    final title = switch (type) {
      'boda' => app.t('Boda', 'Boda'),
      'bajaji' => app.t('Bajaji', 'Bajaji'),
      'taxi' || 'airport' => app.t('Taxi', 'Teksi'),
      _ => app.t('Rides', 'Safari'),
    };
    final subtitle = switch (type) {
      'boda' => app.t('Quick ride', 'Safari ya haraka'),
      'bajaji' => app.t('Easy trip', 'Safari rahisi'),
      'taxi' || 'airport' => app.t('Comfort ride', 'Safari ya starehe'),
      _ => app.t('Let’s get moving', 'Twende sasa'),
    };
    return _Service(
      asset: asset,
      title: title,
      subtitle: subtitle,
      onTap: () {
        app.markServiceUsed('rides', rideType: type);
        _openRide();
      },
    );
  }

  Widget _serviceCard(ZenjiTheme look, _Service tile) {
    return Material(
      color: look.subtle,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: tile.onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          child: Column(
            children: [
              Image.asset(
                tile.asset,
                height: 72,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
              const SizedBox(height: 8),
              Text(
                tile.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: ZenjiType.text(size: 16, weight: FontWeight.w600, color: look.ink),
              ),
              const SizedBox(height: 2),
              Text(
                tile.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: ZenjiType.text(size: 13, weight: FontWeight.w400, color: look.mist),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _whereTo(AppProvider app, ZenjiTheme look) {
    return Material(
      color: look.subtle,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => _openRide(focusDestination: true),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              ZIcon(ZenjiIcons.search, color: look.ink, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  app.t('Where are you going?', 'Unakwenda wapi?'),
                  style: ZenjiType.text(size: 16, weight: FontWeight.w500, color: look.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeRow(
    ZenjiTheme look, {
    required ZenjiIconData icon,
    required String title,
    required String subtitle,
    required bool filled,
    required VoidCallback onTap,
    VoidCallback? onAdd,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: look.subtle, shape: BoxShape.circle),
              child: Center(child: ZIcon(icon, color: look.ink, size: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZenjiType.text(size: 15, weight: FontWeight.w500, color: look.ink)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZenjiType.text(size: 13, weight: FontWeight.w400, color: look.mist),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 40,
              height: 40,
              child: Center(
                child: onAdd != null
                    ? ZIcon(ZenjiIcons.add, color: look.ink, size: 22)
                    : ZIcon(ZenjiIcons.chevron, color: look.mist, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activeRide(AppProvider app, ZenjiTheme look) {
    final ride = app.activeRide!;
    return Material(
      color: look.ink,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RideDetailsScreen(existingRide: ride))),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  app.t('Ride in progress', 'Safari inaendelea'),
                  style: ZenjiType.text(size: 15, weight: FontWeight.w700, color: look.card),
                ),
              ),
              ZIcon(ZenjiIcons.chevron, color: look.card, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _openRide({String? address, double? lat, double? lng, bool focusDestination = false}) {
    context.read<AppProvider>().markServiceUsed('rides');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HomeScreen(
          destinationAddress: address,
          destinationLat: lat,
          destinationLng: lng,
          focusDestination: focusDestination,
        ),
      ),
    );
  }

  void _openSaved(SavedLocationModel place) {
    final lat = place.lat;
    final lng = place.lng;
    if (lat == null || lng == null || place.address.isEmpty) {
      _addPlace();
      return;
    }
    _openRide(address: place.address, lat: lat, lng: lng);
  }

  void _addPlace() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const SavedLocationsScreen()));
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }
}

class _Service {
  const _Service({required this.asset, required this.title, required this.subtitle, required this.onTap});
  final String asset;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

String _firstName(String fullName) {
  final parts = fullName.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '';
  return parts.first;
}

SavedLocationModel? _labeled(List<SavedLocationModel> places, String label) {
  for (final place in places) {
    if (place.label.trim().toLowerCase() == label) return place;
  }
  return null;
}

RideModel? _lastTrip(List<RideModel> history) {
  for (final ride in history) {
    if (ride.toAddress.trim().isEmpty || ride.toLat == 0 || ride.toLng == 0) continue;
    return ride;
  }
  return null;
}
