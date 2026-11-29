import 'package:flutter/material.dart';

/// Every icon the rider app shows.
///
/// The glyphs come from Flutter Material Icons (`Icons`), the set already
/// drawn on screen. Change a glyph here and the screens that use [ZenjiIcons]
/// follow. Do not add a second icon font.
class ZenjiIcons {
  // Rides
  static const IconData boda = Icons.two_wheeler_rounded;
  static const IconData bajaji = Icons.electric_rickshaw_rounded;
  static const IconData taxi = Icons.local_taxi_rounded;
  static const IconData activeRide = Icons.directions_car_filled_rounded;

  // Map and search
  static const IconData destination = Icons.location_on_rounded;
  static const IconData place = Icons.place_outlined;
  static const IconData myLocation = Icons.my_location_rounded;
  static const IconData gps = Icons.gps_fixed_rounded;
  static const IconData route = Icons.route_rounded;
  static const IconData routeApproximate = Icons.near_me_disabled_rounded;
  static const IconData fitRoute = Icons.zoom_out_map_rounded;
  static const IconData waiting = Icons.hourglass_top_rounded;
  static const IconData close = Icons.close_rounded;

  // Home shortcuts
  static const IconData parcel = Icons.inventory_2_rounded;
  static const IconData tours = Icons.beach_access_rounded;
  static const IconData offers = Icons.local_offer_rounded;
  static const IconData offerApplied = Icons.local_offer;

  // Payment
  static const IconData cash = Icons.payments_rounded;
  static const IconData mobileMoney = Icons.phone_android_rounded;
  static const IconData card = Icons.credit_card_rounded;
  static const IconData addCard = Icons.add_card_rounded;
  static const IconData wallet = Icons.account_balance_wallet_rounded;
  static const IconData walletOutlined = Icons.account_balance_wallet_outlined;

  // Navigation
  static const IconData home = Icons.home_rounded;
  static const IconData homeOutlined = Icons.home_outlined;
  static const IconData chat = Icons.chat_bubble_rounded;
  static const IconData chatOutlined = Icons.chat_bubble_outline_rounded;
  static const IconData profile = Icons.person_rounded;
  static const IconData profileOutlined = Icons.person_outline_rounded;

  // Small actions
  static const IconData saved = Icons.bookmark_border_rounded;
  static const IconData savedFilled = Icons.bookmark_rounded;
  static const IconData check = Icons.check_circle_rounded;
  static const IconData chevron = Icons.chevron_right_rounded;
}
