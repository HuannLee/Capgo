import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_colors.dart';
import '../di/injection_container.dart';
import '../network/network_info.dart';

/// 5-tab Bottom Navigation khớp Figma (`00. COMPONENT - BOTTOM NAVIGATION`).
class CapGoShell extends StatefulWidget {
  final Widget child;
  const CapGoShell({super.key, required this.child});

  @override
  State<CapGoShell> createState() => _CapGoShellState();
}

class _CapGoShellState extends State<CapGoShell> {
  static const _tabs = ['/home', '/chat', '/utilities', '/games', '/menu'];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    for (var i = 0; i < _tabs.length; i++) {
      if (location.startsWith(_tabs[i])) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _currentIndex(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Column(
        children: [
          StreamBuilder<bool>(
            stream: sl<NetworkInfo>().onStatusChange,
            initialData: true,
            builder: (context, snapshot) {
              if (snapshot.data == true) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                color: AppColors.bgWarm,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: const SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off, size: 15, color: AppColors.primary),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Đang hoạt động Offline — Thay đổi được lưu vào SQLite & tự đồng bộ khi có mạng.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Expanded(child: widget.child),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.bgWhite,
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.border,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: idx,
          backgroundColor: Colors.transparent,
          elevation: 0,
          indicatorColor: AppColors.bgWarm,
          height: 66,
          onDestinationSelected: (i) => context.go(_tabs[i]),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: AppColors.primary),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline),
              selectedIcon: Icon(Icons.chat_bubble, color: AppColors.primary),
              label: 'Chat',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view, color: AppColors.primary),
              label: 'Tiện ích',
            ),
            NavigationDestination(
              icon: Icon(Icons.sports_esports_outlined),
              selectedIcon:
                  Icon(Icons.sports_esports, color: AppColors.primary),
              label: 'Giải trí',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu),
              selectedIcon: Icon(Icons.menu, color: AppColors.primary),
              label: 'Menu',
            ),
          ],
        ),
      ),
    );
  }
}
