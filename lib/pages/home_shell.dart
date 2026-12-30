import 'package:flutter/material.dart';

import '../core/nav/home_tabs.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/tv_mode.dart';
import '../widgets/focus_ring.dart';
import '../widgets/mini_player.dart';
import '../widgets/shelf_resume_button.dart';
import 'bookshelf_page.dart';
import 'discover_page.dart';
import 'listening_page.dart';
import 'my_page.dart';
import 'search_page.dart';

/// 主框架：收听 / 书架 / 发现 / 我的 + 底部迷你播放条
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = HomeTabs.index.value;

  @override
  void initState() {
    super.initState();
    HomeTabs.index.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    HomeTabs.index.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted) return;
    setState(() => _tab = HomeTabs.index.value);
  }

  @override
  Widget build(BuildContext context) {
    final wide = TvMode.useWideLayout(context);

    final content = Column(
      children: [
        Expanded(
          child: IndexedStack(
            index: _tab,
            children: const [
              ListeningPage(),
              BookshelfPage(),
              DiscoverPage(),
              MyPage(),
            ],
          ),
        ),
        const MiniPlayer(),
      ],
    );

    const railDestinations = [
      NavigationRailDestination(
        icon: Icon(Icons.headphones_outlined),
        selectedIcon: Icon(Icons.headphones_rounded),
        label: Text('收听', style: TextStyle(fontSize: 12)),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.collections_bookmark_outlined),
        selectedIcon: Icon(Icons.collections_bookmark_rounded),
        label: Text('书架', style: TextStyle(fontSize: 12)),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.explore_outlined),
        selectedIcon: Icon(Icons.explore_rounded),
        label: Text('发现', style: TextStyle(fontSize: 12)),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.person_outline_rounded),
        selectedIcon: Icon(Icons.person_rounded),
        label: Text('我的', style: TextStyle(fontSize: 12)),
      ),
    ];

    if (wide) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Row(
            children: [
              SizedBox(
                width: 76,
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    const SizedBox(
                      height: 48,
                      child: Center(child: ShelfResumeButton(size: 40)),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: NavigationRail(
                        selectedIndex: _tab,
                        onDestinationSelected: (i) => HomeTabs.switchTo(i),
                        labelType: NavigationRailLabelType.all,
                        groupAlignment: -0.9,
                        destinations: railDestinations,
                      ),
                    ),
                    _RailSearchButton(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const SearchPage()),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              VerticalDivider(
                  width: 1, thickness: 0.6, color: AppTheme.divider),
              Expanded(child: content),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: content,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => HomeTabs.switchTo(i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.headphones_outlined),
            selectedIcon: Icon(Icons.headphones_rounded),
            label: '收听',
          ),
          NavigationDestination(
            icon: Icon(Icons.collections_bookmark_outlined),
            selectedIcon: Icon(Icons.collections_bookmark_rounded),
            label: '书架',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: '发现',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: '我的',
          ),
        ],
      ),
    );
  }
}

class _RailSearchButton extends StatefulWidget {
  final VoidCallback onTap;

  const _RailSearchButton({required this.onTap});

  @override
  State<_RailSearchButton> createState() => _RailSearchButtonState();
}

class _RailSearchButtonState extends State<_RailSearchButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: InkWell(
        onTap: widget.onTap,
        onFocusChange: (v) {
          if (mounted && v != _focused) setState(() => _focused = v);
        },
        borderRadius: BorderRadius.circular(14),
        child: FocusRing(
          focused: _focused,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.search_rounded, size: 24, color: AppTheme.textSub),
                const SizedBox(height: 3),
                Text(
                  '搜索',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSub),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
