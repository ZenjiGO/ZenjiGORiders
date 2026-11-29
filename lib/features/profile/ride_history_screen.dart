import 'package:flutter/material.dart';

import '../home/activity_screen.dart';

/// Same as Activity — ride history in the featured-card + list layout.
class RideHistoryScreen extends StatelessWidget {
  const RideHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ActivityScreen(showBackButton: true);
  }
}
