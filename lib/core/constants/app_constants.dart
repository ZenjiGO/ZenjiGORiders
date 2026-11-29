import '../theme/zenji_3d_icons.dart';
import '../theme/zenji_icons.dart';

class AppConstants {
  static const String appName = 'ZenjiGO';
  static const String appVersion = '1.0.0+1';
  static const String orgPhone = '+255 676 891 227';
  static const String orgEmail = 'support@zenjigo.online';
  static const String orgInstagram = 'zenjigo';
  static const String privacyUrl = 'https://zenjigo.com/privacy';
  static const String termsUrl = 'https://zenjigo.com/terms';

  // Ride types
  static const List<Map<String, dynamic>> rideTypes = [
    {
      'id': 'boda',
      'name': 'Boda',
      'nameSw': 'Boda',
      'icon': ZenjiIcons.boda,
      'icon3d': Zenji3dIcons.boda,
      'seats': 1,
    },
    {
      'id': 'bajaji',
      'name': 'Bajaji',
      'nameSw': 'Bajaji',
      'icon': ZenjiIcons.bajaji,
      'icon3d': Zenji3dIcons.bajaji,
      'seats': 3,
    },
    {
      'id': 'taxi',
      'name': 'Taxi',
      'nameSw': 'Teksi',
      'icon': ZenjiIcons.taxi,
      'icon3d': Zenji3dIcons.taxi,
      'seats': 4,
    },
  ];

  // Payment methods
  static const List<Map<String, dynamic>> paymentMethods = [
    {
      'id': 'cash',
      'name': 'Cash',
      'nameSw': 'Fedha Taslimu',
      'icon': ZenjiIcons.cash,
      'icon3d': Zenji3dIcons.cash,
    },
    {
      'id': 'momo',
      'name': 'Mobile Money',
      'nameSw': 'Pesa za Simu',
      'icon': ZenjiIcons.mobileMoney,
      'icon3d': Zenji3dIcons.mobileMoney,
    },
    {'id': 'bank', 'name': 'Bank Card', 'nameSw': 'Kadi ya Benki', 'icon': ZenjiIcons.card},
    {
      'id': 'wallet',
      'name': 'ZenjiGO Wallet',
      'nameSw': 'Pochi ya ZenjiGO',
      'icon': ZenjiIcons.wallet,
      'icon3d': Zenji3dIcons.wallet,
    },
  ];

  static const List<Map<String, String>> mobileProviders = [
    {'id': 'mpesa', 'name': 'M-Pesa', 'code': 'MPESA'},
    {'id': 'tigo', 'name': 'Mix by Yas (Tigo)', 'code': 'TIGO'},
    {'id': 'airtel', 'name': 'Airtel Money', 'code': 'AIRTEL'},
    {'id': 'halopesa', 'name': 'HaloPesa', 'code': 'HALO'},
  ];
}
