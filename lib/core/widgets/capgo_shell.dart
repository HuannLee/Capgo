import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_colors.dart';
import '../di/injection_container.dart';
import '../l10n/app_strings.dart';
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
    final l10n = AppStrings.of(context);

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
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_off,
                          size: 15, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.offlineBanner,
                          style: const TextStyle(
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
              width: 0.8,
            ),
          ),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            indicatorColor:
                isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? (isDark ? AppColors.darkPrimary : AppColors.primary)
                    : (isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary),
              );
            }),
          ),
          child: NavigationBar(
            selectedIndex: idx,
            backgroundColor: Colors.transparent,
            elevation: 0,
            height: 64,
            onDestinationSelected: (i) => context.go(_tabs[i]),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: Icon(
                  Icons.home_rounded,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
                label: l10n.tabHome,
              ),
              NavigationDestination(
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                selectedIcon: Icon(
                  Icons.chat_bubble_rounded,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
                label: l10n.tabChat,
              ),
              NavigationDestination(
                icon: const Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(
                  Icons.grid_view_rounded,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
                label: l10n.tabUtilities,
              ),
              NavigationDestination(
                icon: const Icon(Icons.sports_esports_outlined),
                selectedIcon: Icon(
                  Icons.sports_esports_rounded,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
                label: l10n.tabGames,
              ),
              NavigationDestination(
                icon: const Icon(Icons.menu_rounded),
                selectedIcon: Icon(
                  Icons.menu_rounded,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
                label: l10n.tabMenu,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
