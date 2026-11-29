import 'package:flutter/material.dart';

/// 3D icon assets tinted with ZenjiGO teal.
///
/// Ride types use realistic vehicle product renders. Shortcuts/payments keep a
/// softer illustrative look. Prefer these for service tiles; keep [ZenjiIcons]
/// Hugeicons glyphs for dense chrome (nav, fields, trailing actions).
class Zenji3dIcons {
  static const String _root = 'assets/icons/3d';

  static const String boda = '$_root/boda.png';
  static const String bajaji = '$_root/bajaji.png';
  static const String taxi = '$_root/taxi.png';
  static const String parcel = '$_root/parcel.png';
  static const String tours = '$_root/tours.png';
  static const String offers = '$_root/offers.png';
  static const String wallet = '$_root/wallet.png';
  static const String destination = '$_root/destination.png';
  static const String home = '$_root/home.png';
  static const String chat = '$_root/chat.png';
  static const String profile = '$_root/profile.png';
  static const String cash = '$_root/cash.png';
  static const String mobileMoney = '$_root/mobile_money.png';

  /// Asset path for a ride type id (`boda` / `bajaji` / `taxi`), or null.
  static String? forRideType(String? id) {
    switch ((id ?? '').toLowerCase()) {
      case 'boda':
        return boda;
      case 'bajaji':
        return bajaji;
      case 'taxi':
      case 'airport':
        return taxi;
      default:
        return null;
    }
  }

  /// Asset path for a payment method id, or null.
  static String? forPaymentMethod(String? id) {
    switch ((id ?? '').toLowerCase()) {
      case 'cash':
        return cash;
      case 'momo':
      case 'mobile_money':
      case 'mobilemoney':
        return mobileMoney;
      case 'wallet':
        return wallet;
      default:
        return null;
    }
  }
}

/// Rounded tile that shows a ZenjiGO 3D icon asset.
class Zenji3dIcon extends StatelessWidget {
  const Zenji3dIcon({
    super.key,
    required this.asset,
    this.size = 40,
    this.padding = 4,
    this.backgroundColor,
    this.borderRadius = 13,
  });

  final String asset;
  final double size;
  final double padding;
  final Color? backgroundColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
    );
  }
}
