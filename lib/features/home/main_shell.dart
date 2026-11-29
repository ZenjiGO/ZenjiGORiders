import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/zenji_icons.dart';
import '../../core/theme/zenji_theme.dart';
import '../../providers/app_provider.dart';
import 'home_hub_screen.dart';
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
    HomeHubScreen(),
    ChatListScreen(),
    ProfileScreen(),
  ];

  static const double _iconSize = 22;
  static const double _labelSize = 11;
  static const double _itemGap = 4;
  static const double _dockInset = 6;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final look = ZenjiTheme.of(context);
    final clearance = ZenjiMetrics.floatingNavClearance(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          for (var i = 0; i < _pages.length; i++)
            i == 0 ? _pages[i] : Padding(padding: EdgeInsets.only(bottom: clearance), child: _pages[i]),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, ZenjiMetrics.navPillBottomGap),
          // Fixed height so the dock sits on the bottom — not vertically centered.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final pillWidth = constraints.maxWidth.clamp(0.0, ZenjiMetrics.navPillMaxWidth);
              return SizedBox(
                height: ZenjiMetrics.navPillHeight,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    width: pillWidth,
                    height: ZenjiMetrics.navPillHeight,
                    child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: look.card,
                    borderRadius: BorderRadius.circular(ZenjiMetrics.navPillRadius),
                    border: Border.all(color: look.line.withValues(alpha: 0.9)),
                    boxShadow: [
                      BoxShadow(
                        color: (isDark ? Colors.black : const Color(0xFF9CA3AF)).withValues(alpha: isDark ? 0.35 : 0.45),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                      child: Padding(
                        padding: const EdgeInsets.all(_dockInset),
                        child: Row(
                          children: [
                            _navItem(0, ZenjiIcons.home, ZenjiIcons.homeOutlined, app.t('Home', 'Nyumbani'), look),
                            const SizedBox(width: _itemGap),
                            _navItem(1, ZenjiIcons.chat, ZenjiIcons.chatOutlined, app.t('Chat', 'Mazungumzo'), look),
                            const SizedBox(width: _itemGap),
                            _navItem(2, ZenjiIcons.profile, ZenjiIcons.profileOutlined, app.t('Account', 'Akaunti'), look),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _navItem(
    int index,
    ZenjiIconData active,
    ZenjiIconData inactive,
    String label,
    ZenjiTheme look,
  ) {
    final selected = _currentIndex == index;
    final fg = selected ? look.ink : look.mist;
    final bg = selected ? look.subtle : Colors.transparent;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() => _currentIndex = index);
            final p = context.read<AppProvider>();
            if (index == 1) p.refreshConversations();
            if (index == 2) {
              p.refreshWallet();
              p.refreshAccountCollections();
            }
          },
          borderRadius: BorderRadius.circular(ZenjiMetrics.navPillRadius - _dockInset),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(ZenjiMetrics.navPillRadius - _dockInset),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Builder(builder: (ctx) {
                  final unread = index == 1 ? ctx.watch<AppProvider>().totalUnreadChats : 0;
                  final icon = ZIcon(
                    selected ? active : inactive,
                    color: fg,
                    size: _iconSize,
                    strokeWidth: selected ? 2.2 : 1.8,
                  );
                  if (unread <= 0) return SizedBox(height: _iconSize, width: _iconSize, child: icon);
                  return Badge(
                    label: Text(unread > 9 ? '9+' : '$unread'),
                    child: SizedBox(height: _iconSize, width: _iconSize, child: icon),
                  );
                }),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: ZenjiType.text(
                    size: _labelSize,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
