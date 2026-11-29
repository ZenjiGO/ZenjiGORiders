import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:provider/provider.dart';

import '../../core/map/map_style.dart';
import '../../core/theme/zenji_3d_icons.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/tanzania_time.dart';
import '../../models/ride_model.dart';
import '../../providers/app_provider.dart';
import '../ride/ride_history_details_screen.dart';
import 'home_screen.dart';

/// Ride history in the Activity layout (featured trip + list).
/// Used as the Activity tab and from Account → Ride history.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, this.showBackButton = false});

  final bool showBackButton;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String _filter = 'all'; // all | boda | bajaji | taxi

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppProvider>().refreshRideHistory();
    });
  }

  List<RideModel> _filtered(List<RideModel> rides) {
    if (_filter == 'all') return rides;
    return rides.where((r) {
      final t = r.rideType.toLowerCase();
      if (_filter == 'taxi') return t == 'taxi' || t == 'airport';
      return t == _filter;
    }).toList();
  }

  Future<void> _pickFilter(AppProvider app, ZenjiTheme look) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: look.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(ZenjiMetrics.radiusSheet)),
      ),
      builder: (ctx) {
        final options = [
          ('all', app.t('All', 'Zote')),
          ('boda', app.t('Boda', 'Boda')),
          ('bajaji', app.t('Bajaji', 'Bajaji')),
          ('taxi', app.t('Taxi', 'Teksi')),
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: look.line, borderRadius: BorderRadius.circular(99)),
                ),
                const SizedBox(height: 8),
                for (final o in options)
                  ListTile(
                    title: Text(
                      o.$2,
                      style: ZenjiType.text(
                        size: 15,
                        weight: _filter == o.$1 ? FontWeight.w700 : FontWeight.w500,
                        color: look.ink,
                      ),
                    ),
                    trailing: _filter == o.$1
                        ? ZIcon(ZenjiIcons.checkPlain, color: look.action, size: 18)
                        : null,
                    onTap: () => Navigator.pop(ctx, o.$1),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (choice != null && mounted) setState(() => _filter = choice);
  }

  void _rebook(RideModel ride) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HomeScreen(
          destinationAddress: ride.toAddress,
          destinationLat: ride.toLat == 0 ? null : ride.toLat,
          destinationLng: ride.toLng == 0 ? null : ride.toLng,
          focusDestination: true,
        ),
      ),
    );
  }

  void _openDetails(RideModel ride) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RideHistoryDetailsScreen(ride: ride)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final rides = _filtered(app.rideHistory);
    final featured = rides.isEmpty ? null : rides.first;
    final rest = rides.length > 1 ? rides.sublist(1) : const <RideModel>[];
    final bottom = widget.showBackButton
        ? MediaQuery.paddingOf(context).bottom + 24
        : ZenjiMetrics.floatingNavClearance(context);

    return Scaffold(
      backgroundColor: look.paper,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: look.action,
          onRefresh: () => context.read<AppProvider>().refreshRideHistory(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(widget.showBackButton ? 8 : 20, 4, 12, 4),
                  child: Row(
                    children: [
                      if (widget.showBackButton)
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: ZIcon(ZenjiIcons.arrowBack, color: look.ink),
                        ),
                      Expanded(
                        child: Text(
                          app.t('Activity', 'Shughuli'),
                          style: ZenjiType.text(size: 28, weight: FontWeight.w700, color: look.ink),
                        ),
                      ),
                      Material(
                        color: look.subtle,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => _pickFilter(app, look),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: Center(
                              child: ZIcon(ZenjiIcons.checklist, color: look.ink, size: 20),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (rides.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyActivity(app: app, look: look),
                )
              else ...[
                if (featured != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                      child: _FeaturedRideCard(
                        ride: featured,
                        look: look,
                        app: app,
                        onTap: () => _openDetails(featured),
                        onRebook: () => _rebook(featured),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(8, 8, 8, bottom),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final ride = rest[index];
                        return Column(
                          children: [
                            _ActivityRow(
                              ride: ride,
                              look: look,
                              onTap: () => _openDetails(ride),
                            ),
                            if (index < rest.length - 1)
                              Divider(height: 1, thickness: 1, indent: 78, endIndent: 12, color: look.line),
                          ],
                        );
                      },
                      childCount: rest.length,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyActivity extends StatelessWidget {
  const _EmptyActivity({required this.app, required this.look});

  final AppProvider app;
  final ZenjiTheme look;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: look.subtle, borderRadius: BorderRadius.circular(20)),
              child: Center(child: ZIcon(ZenjiIcons.history, size: 36, color: look.mist)),
            ),
            const SizedBox(height: 16),
            Text(
              app.t('No rides yet', 'Hakuna safari bado'),
              style: ZenjiType.text(size: 16, weight: FontWeight.w600, color: look.ink),
            ),
            const SizedBox(height: 6),
            Text(
              app.t(
                'Your ride history will show up here.',
                'Historia ya safari zako itaonekana hapa.',
              ),
              textAlign: TextAlign.center,
              style: ZenjiType.meta(look.mist),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedRideCard extends StatelessWidget {
  const _FeaturedRideCard({
    required this.ride,
    required this.look,
    required this.app,
    required this.onTap,
    required this.onRebook,
  });

  final RideModel ride;
  final ZenjiTheme look;
  final AppProvider app;
  final VoidCallback onTap;
  final VoidCallback onRebook;

  @override
  Widget build(BuildContext context) {
    final price = formatTzs(ride.finalFare ?? ride.estimatedFare);
    final when = _friendlyWhen(ride.createdAt);
    final asset = Zenji3dIcons.forRideType(ride.rideType) ?? Zenji3dIcons.taxi;
    final hasMap = ride.fromLat != 0 && ride.fromLng != 0 && ride.toLat != 0 && ride.toLng != 0;
    final meta = _tripMeta(ride);
    final place = ride.toAddress.isEmpty ? ride.fromAddress : ride.toAddress;

    return Material(
      color: look.card,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: look.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 170,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasMap)
                      _RideMapPreview(ride: ride, look: look)
                    else
                      ColoredBox(color: look.subtle),
                    if (meta.isNotEmpty)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: look.card.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            meta,
                            style: ZenjiType.text(size: 12, weight: FontWeight.w600, color: look.ink),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: look.subtle,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.all(7),
                          child: Image.asset(asset, fit: BoxFit.contain, filterQuality: FilterQuality.high),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                place,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: ZenjiType.text(size: 15, weight: FontWeight.w600, color: look.ink),
                              ),
                              const SizedBox(height: 4),
                              Text(when, style: ZenjiType.meta(look.mist)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          price,
                          style: ZenjiType.text(size: 14, weight: FontWeight.w700, color: look.ink),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: onRebook,
                        style: FilledButton.styleFrom(
                          backgroundColor: look.subtle,
                          foregroundColor: look.ink,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(
                          app.t('Rebook', 'Rudia'),
                          style: ZenjiType.text(size: 15, weight: FontWeight.w600, color: look.ink),
                        ),
                      ),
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
}

class _RideMapPreview extends StatelessWidget {
  const _RideMapPreview({required this.ride, required this.look});

  final RideModel ride;
  final ZenjiTheme look;

  @override
  Widget build(BuildContext context) {
    final from = gmaps.LatLng(ride.fromLat, ride.fromLng);
    final to = gmaps.LatLng(ride.toLat, ride.toLng);
    final mid = gmaps.LatLng(
      (ride.fromLat + ride.toLat) / 2,
      (ride.fromLng + ride.toLng) / 2,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final polylines = MapUi.routeLine(
      id: 'activity-${ride.id}',
      points: [from, to],
      isDark: isDark,
      core: look.action,
    );

    return IgnorePointer(
      child: gmaps.GoogleMap(
        initialCameraPosition: gmaps.CameraPosition(target: mid, zoom: 12.5),
        liteModeEnabled: true,
        zoomControlsEnabled: false,
        myLocationButtonEnabled: false,
        mapToolbarEnabled: false,
        compassEnabled: false,
        rotateGesturesEnabled: false,
        scrollGesturesEnabled: false,
        tiltGesturesEnabled: false,
        zoomGesturesEnabled: false,
        markers: {
          gmaps.Marker(markerId: const gmaps.MarkerId('from'), position: from),
          gmaps.Marker(markerId: const gmaps.MarkerId('to'), position: to),
        },
        polylines: polylines,
        onMapCreated: (ctrl) {
          try {
            ctrl.moveCamera(gmaps.CameraUpdate.newLatLngBounds(_bounds(from, to), 36));
          } catch (_) {}
        },
      ),
    );
  }

  gmaps.LatLngBounds _bounds(gmaps.LatLng a, gmaps.LatLng b) {
    return gmaps.LatLngBounds(
      southwest: gmaps.LatLng(
        math.min(a.latitude, b.latitude),
        math.min(a.longitude, b.longitude),
      ),
      northeast: gmaps.LatLng(
        math.max(a.latitude, b.latitude),
        math.max(a.longitude, b.longitude),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.ride,
    required this.look,
    required this.onTap,
  });

  final RideModel ride;
  final ZenjiTheme look;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final asset = Zenji3dIcons.forRideType(ride.rideType) ?? Zenji3dIcons.taxi;
    final price = formatTzs(ride.finalFare ?? ride.estimatedFare);
    final when = _friendlyWhen(ride.createdAt);
    final title = ride.toAddress.isEmpty ? ride.fromAddress : ride.toAddress;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: look.subtle,
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.all(7),
              child: Image.asset(asset, fit: BoxFit.contain, filterQuality: FilterQuality.high),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ZenjiType.text(size: 15, weight: FontWeight.w600, color: look.ink),
                  ),
                  const SizedBox(height: 4),
                  Text(when, style: ZenjiType.meta(look.mist)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              price,
              style: ZenjiType.text(size: 14, weight: FontWeight.w700, color: look.ink),
            ),
          ],
        ),
      ),
    );
  }
}

String _friendlyWhen(DateTime at) {
  final now = TanzaniaTime.now();
  final local = TanzaniaTime.toEat(at);
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  final time = '$hh:$mm';
  if (day == today) return 'Today, $time';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday, $time';
  return TanzaniaTime.format(at);
}

String _tripMeta(RideModel ride) {
  final parts = <String>[];
  if (ride.fromLat != 0 && ride.toLat != 0) {
    final km = _haversineKm(ride.fromLat, ride.fromLng, ride.toLat, ride.toLng);
    if (km > 0) parts.add('${km.toStringAsFixed(km < 10 ? 1 : 0)} km');
  }
  if (ride.etaMinutes > 0) parts.add('${ride.etaMinutes} min');
  return parts.join(' · ');
}

double _haversineKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  final dLat = _rad(lat2 - lat1);
  final dLng = _rad(lng2 - lng1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.sin(dLng / 2) * math.sin(dLng / 2);
  return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _rad(double deg) => deg * math.pi / 180;
