import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../providers/app_provider.dart';
import 'home_screen.dart';
import '../wallet/wallet_screen.dart';
import '../chat/chat_list_screen.dart';
import '../profile/profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final _pages = const [
    HomeScreen(),
    WalletScreen(),
    ChatListScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: look.card,
          border: Border(top: BorderSide(color: look.line)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(0, ZenjiIcons.home, ZenjiIcons.homeOutlined, app.t('Home', 'Nyumbani'), look),
                _navItem(1, ZenjiIcons.wallet, ZenjiIcons.walletOutlined, app.t('Wallet', 'Pochi'), look),
                _navItem(2, ZenjiZenjiIcons.chat, ZenjiZenjiIcons.chatOutlined, app.t('Chat', 'Mazungumzo'), look),
                _navItem(3, ZenjiIcons.profile, ZenjiIcons.profileOutlined, app.t('Profile', 'Wasifu'), look),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, ZenjiIconData active, ZenjiIconData inactive, String label, ZenjiTheme look) {
    final selected = _currentIndex == index;
    final color = selected ? look.action : look.mist;

    return GestureDetector(
      onTap: () {
        setState(() => _currentIndex = index);
        // Always load fresh data when a tab opens (IndexedStack builds tabs only once).
        final p = context.read<AppProvider>();
        if (index == 2) p.refreshConversations();
        if (index == 1) p.refreshWallet();
        if (index == 3) p.refreshAccountCollections();
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? look.actionWash : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Builder(builder: (ctx) {
              final unread = index == 2 ? ctx.watch<AppProvider>().totalUnreadChats : 0;
              final icon = ZIcon(selected ? active : inactive, color: color, size: 24);
              if (unread <= 0) return icon;
              return Badge(label: Text(unread > 9 ? '9+' : '$unread'), child: icon);
            }),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}
