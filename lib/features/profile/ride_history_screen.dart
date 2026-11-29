import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/tanzania_time.dart';
import '../../providers/app_provider.dart';
import '../ride/ride_history_details_screen.dart';

class RideHistoryScreen extends StatefulWidget {
  const RideHistoryScreen({super.key});

  @override
  State<RideHistoryScreen> createState() => _RideHistoryScreenState();
}

class _RideHistoryScreenState extends State<RideHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppProvider>().refreshRideHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final rides = app.rideHistory;

    return Scaffold(
      backgroundColor: look.paper,
      appBar: AppBar(
        backgroundColor: look.paper,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: ZIcon(ZenjiIcons.arrowBack, color: look.ink),
        ),
        title: Text(
          app.t('Ride history', 'Historia ya safari'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
      ),
      body: RefreshIndicator(
        color: look.action,
        onRefresh: () => context.read<AppProvider>().refreshRideHistory(),
        child: rides.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.22),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: look.subtle,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Center(
                              child: ZIcon(ZenjiIcons.history, size: 36, color: look.mist),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            app.t('No rides yet', 'Hakuna safari bado'),
                            style: ZenjiType.text(size: 16, weight: FontWeight.w600, color: look.ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            app.t(
                              'Your completed and cancelled trips will appear here.',
                              'Safari zako zilizokamilika au kufutwa zitaonekana hapa.',
                            ),
                            textAlign: TextAlign.center,
                            style: ZenjiType.meta(look.mist),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                itemCount: rides.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final ride = rides[index];
                  final isCancelled = ride.status == 'cancelled';
                  final statusColor = isCancelled ? AppColors.error : AppColors.success;
                  final typeIcon = ride.rideType == 'boda'
                      ? ZenjiIcons.boda
                      : ride.rideType == 'bajaji'
                          ? ZenjiIcons.bajaji
                          : ZenjiIcons.taxi;

                  return Material(
                    color: look.card,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => RideHistoryDetailsScreen(ride: ride)),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: look.line),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: ZIcon(typeIcon, size: 22, color: statusColor),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${ride.fromAddress} → ${ride.toAddress}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: ZenjiType.text(size: 15, weight: FontWeight.w600, color: look.ink),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${ride.status.toUpperCase()} · ${formatTzs(ride.finalFare ?? ride.estimatedFare)}',
                                    style: ZenjiType.text(size: 12, weight: FontWeight.w600, color: statusColor),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    TanzaniaTime.format(ride.createdAt),
                                    style: ZenjiType.meta(look.mist),
                                  ),
                                ],
                              ),
                            ),
                            ZIcon(ZenjiIcons.chevron, size: 18, color: look.mist),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
