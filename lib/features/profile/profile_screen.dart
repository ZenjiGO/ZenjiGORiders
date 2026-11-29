import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../core/utils/money.dart';
import '../../providers/app_provider.dart';
import '../auth/login_screen.dart';
import '../payments/payment_methods_screen.dart';
import '../wallet/referral_screen.dart';
import '../wallet/transaction_history_screen.dart';
import '../wallet/wallet_setup_screen.dart';
import 'edit_profile_screen.dart';
import 'ride_history_screen.dart';
import 'saved_locations_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = context.read<AppProvider>();
      app.refreshWallet();
      app.refreshAccountCollections();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final user = app.user;
    final isDark = app.isDark;

    return Scaffold(
      backgroundColor: look.paper,
      appBar: AppBar(
        backgroundColor: look.paper,
        elevation: 0,
        centerTitle: true,
        title: Text(
          app.t('My profile', 'Wasifu wangu'),
          style: ZenjiType.text(size: 17, weight: FontWeight.w600, color: look.ink),
        ),
      ),
      body: RefreshIndicator(
        color: look.action,
        onRefresh: () async {
          await Future.wait([
            context.read<AppProvider>().refreshWallet(),
            context.read<AppProvider>().refreshAccountCollections(),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 4, 20, ZenjiMetrics.floatingNavClearance(context) + 16),
          children: [
            _ProfileHeader(
              name: user?.fullName ?? app.t('Guest', 'Mgeni'),
              phone: user?.phone ?? '',
              photoUrl: user?.photoUrl,
              look: look,
            ),
            const SizedBox(height: 20),
            _BalanceCard(
              balance: app.walletBalance,
              accent: look.action,
              label: app.t('zenjigo balance', 'salio la zenjigo'),
              topUpLabel: app.t('Top up', 'Ongeza'),
              onTopUp: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const WalletSetupScreen()),
                );
              },
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TransactionHistoryScreen()),
                );
              },
            ),
            const SizedBox(height: 8),
            _MenuGroup(
              look: look,
              children: [
                _MenuRow(
                  icon: ZenjiIcons.personOutlined,
                  title: app.t('Personal info', 'Taarifa binafsi'),
                  look: look,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                ),
                _MenuRow(
                  icon: ZenjiIcons.locationOutlined,
                  title: app.t('Saved places', 'Mahali uliyohifadhi'),
                  look: look,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SavedLocationsScreen())),
                ),
                _MenuRow(
                  icon: ZenjiIcons.payment,
                  title: app.t('Payment methods', 'Njia za malipo'),
                  look: look,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentMethodsScreen())),
                ),
                _MenuRow(
                  icon: ZenjiIcons.receipt,
                  title: app.t('Transaction history', 'Historia ya malipo'),
                  look: look,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransactionHistoryScreen())),
                ),
                _MenuRow(
                  icon: ZenjiIcons.history,
                  title: app.t('Activity', 'Shughuli'),
                  look: look,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RideHistoryScreen())),
                ),
                _MenuRow(
                  icon: ZenjiIcons.gift,
                  title: app.t('Promotions', 'Ofa'),
                  look: look,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReferralScreen())),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _sectionLabel(app.t('Preferences', 'Mapendeleo'), look),
            _MenuGroup(
              look: look,
              children: [
                _LanguageRow(app: app, look: look),
                _MenuRow(
                  icon: ZenjiIcons.notifications,
                  title: app.t('Notifications', 'Arifa'),
                  look: look,
                  trailing: Switch.adaptive(
                    value: app.notificationsEnabled,
                    activeTrackColor: look.action,
                    onChanged: (v) => app.setNotifications(v),
                  ),
                  onTap: () => app.setNotifications(!app.notificationsEnabled),
                ),
                _MenuRow(
                  icon: isDark ? ZenjiIcons.darkMode : ZenjiIcons.lightMode,
                  title: app.t('Dark mode', 'Hali ya giza'),
                  look: look,
                  trailing: Switch.adaptive(
                    value: isDark,
                    activeTrackColor: look.action,
                    onChanged: (v) => app.setThemeMode(v ? ThemeMode.dark : ThemeMode.light),
                  ),
                  onTap: () => app.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _sectionLabel(app.t('Support', 'Msaada'), look),
            _MenuGroup(
              look: look,
              children: [
                _MenuRow(
                  icon: ZenjiIcons.support,
                  title: app.t('Help and support', 'Msaada'),
                  look: look,
                  onTap: () => _showSupport(context, app, look),
                ),
                _MenuRow(
                  icon: ZenjiIcons.info,
                  title: app.t('About ZenjiGO', 'Kuhusu ZenjiGO'),
                  look: look,
                  onTap: () async {
                    await launchUrl(Uri.parse(AppConstants.termsUrl), mode: LaunchMode.externalApplication);
                  },
                ),
              ],
            ),
            const SizedBox(height: 28),
            Center(
              child: TextButton(
                onPressed: () => _confirmLogout(context, app),
                child: Text(
                  app.t('Sign out', 'Toka'),
                  style: ZenjiType.text(size: 16, weight: FontWeight.w600, color: AppColors.error),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'ZenjiGO v${AppConstants.appVersion}',
                style: ZenjiType.meta(look.mist),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String title, ZenjiTheme look) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        title,
        style: ZenjiType.text(size: 13, weight: FontWeight.w600, color: look.mist),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, AppProvider app) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(app.t('Sign out?', 'Toka?')),
        content: Text(app.t('Are you sure you want to sign out?', 'Una uhakika unataka kutoka?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(app.t('Cancel', 'Ghairi'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(app.t('Sign out', 'Toka'), style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      await app.logout();
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  void _showSupport(BuildContext context, AppProvider app, ZenjiTheme look) {
    showModalBottomSheet(
      context: context,
      backgroundColor: look.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              app.t('Contact ZenjiGO', 'Wasiliana na ZenjiGO'),
              style: ZenjiType.text(size: 18, weight: FontWeight.w700, color: look.ink),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const ZIcon(ZenjiIcons.phone, color: AppColors.brightGreen),
              title: Text(AppConstants.orgPhone),
              onTap: () => launchUrl(Uri.parse('tel:${AppConstants.orgPhone.replaceAll(' ', '')}')),
            ),
            ListTile(
              leading: const ZIcon(ZenjiIcons.email, color: AppColors.skyBlue),
              title: Text(AppConstants.orgEmail),
              onTap: () => launchUrl(Uri.parse('mailto:${AppConstants.orgEmail}')),
            ),
            ListTile(
              leading: const ZIcon(ZenjiIcons.camera, color: Colors.purple),
              title: Text('@${AppConstants.orgInstagram}'),
              onTap: () => launchUrl(Uri.parse('https://instagram.com/${AppConstants.orgInstagram}')),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.phone,
    required this.photoUrl,
    required this.look,
  });

  final String name;
  final String phone;
  final String? photoUrl;
  final ZenjiTheme look;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.trim().isNotEmpty;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: look.subtle,
          ),
          clipBehavior: Clip.antiAlias,
          child: hasPhoto
              ? Image.network(
                  photoUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _initialAvatar(initial),
                )
              : _initialAvatar(initial),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: ZenjiType.text(size: 22, weight: FontWeight.w700, color: look.ink),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  ZIcon(ZenjiIcons.star, size: 14, color: look.sand),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      phone.isEmpty ? 'New' : 'New · $phone',
                      style: ZenjiType.text(size: 13, weight: FontWeight.w400, color: look.mist),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _initialAvatar(String initial) {
    return Center(
      child: Text(
        initial,
        style: ZenjiType.text(size: 26, weight: FontWeight.w700, color: look.mist),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.accent,
    required this.label,
    required this.topUpLabel,
    required this.onTopUp,
    required this.onTap,
  });

  final double balance;
  final Color accent;
  final String label;
  final String topUpLabel;
  final VoidCallback onTopUp;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
          decoration: BoxDecoration(
            color: ZenjiColors.ink,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: ZenjiType.text(
                        size: 13,
                        weight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatTzs(balance),
                      style: ZenjiType.text(size: 28, weight: FontWeight.w700, color: accent),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: onTopUp,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                icon: const ZIcon(ZenjiIcons.add, size: 18, color: Colors.white),
                label: Text(
                  topUpLabel,
                  style: ZenjiType.text(size: 14, weight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.look, required this.children});

  final ZenjiTheme look;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: look.card,
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(height: 1, thickness: 1, indent: 68, color: look.line),
          ],
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.look,
    required this.onTap,
    this.trailing,
  });

  final ZenjiIconData icon;
  final String title;
  final ZenjiTheme look;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: look.subtle,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(child: ZIcon(icon, size: 22, color: look.ink)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: ZenjiType.text(size: 15, weight: FontWeight.w500, color: look.ink),
              ),
            ),
            trailing ?? ZIcon(ZenjiIcons.chevron, size: 18, color: look.mist),
          ],
        ),
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({required this.app, required this.look});

  final AppProvider app;
  final ZenjiTheme look;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: look.subtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: ZIcon(ZenjiIcons.language, size: 22, color: look.ink)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              app.t('Language', 'Lugha'),
              style: ZenjiType.text(size: 15, weight: FontWeight.w500, color: look.ink),
            ),
          ),
          _LanguageToggle(
            isSwahili: app.isSwahili,
            look: look,
            onSelect: (sw) => app.setLocale(Locale(sw ? 'sw' : 'en')),
          ),
        ],
      ),
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({
    required this.isSwahili,
    required this.look,
    required this.onSelect,
  });

  final bool isSwahili;
  final ZenjiTheme look;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: look.subtle,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _chip('Kiswahili', selected: isSwahili, onTap: () => onSelect(true)),
          _chip('English', selected: !isSwahili, onTap: () => onSelect(false)),
        ],
      ),
    );
  }

  Widget _chip(String label, {required bool selected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? look.card : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: selected
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 6, offset: const Offset(0, 1))]
              : null,
        ),
        child: Text(
          label,
          style: ZenjiType.text(
            size: 12,
            weight: FontWeight.w600,
            color: selected ? look.ink : look.mist,
          ),
        ),
      ),
    );
  }
}
