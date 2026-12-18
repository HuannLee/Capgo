import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_colors.dart';
import '../di/injection_container.dart';
import '../l10n/app_strings.dart';
import '../network/network_info.dart';

/// 5-tab Bottom Navigation tối giản (top indicator bar + outlined icons, hỗ trợ Light/Dark).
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

    final barBg = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final activeColor = isDark ? AppColors.darkPrimary : AppColors.primary;
    final inactiveColor =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final items = <(IconData, String)>[
      (Icons.home_outlined, l10n.tabHome),
      (Icons.chat_outlined, l10n.tabChat),
      (Icons.calendar_month_outlined, l10n.tabUtilities),
      (Icons.sports_esports_outlined, l10n.tabGames),
      (Icons.menu_rounded, l10n.tabMenu),
    ];

    final indicatorAlignmentX =
        items.length > 1 ? -1.0 + (2.0 * idx) / (items.length - 1) : 0.0;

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
                color:
                    isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off, size: 15, color: activeColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.offlineBanner,
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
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
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: barBg,
          border: Border(
            top: BorderSide(color: borderColor, width: 0.8),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Stack(
              children: [
                // Thanh gạch chỉ báo mảnh trượt mượt theo tab đang chọn
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment(indicatorAlignmentX, -1),
                    child: FractionallySizedBox(
                      widthFactor: 1 / items.length,
                      child: Center(
                        child: Container(
                          width: 26,
                          height: 2.5,
                          decoration: BoxDecoration(
                            color: activeColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: _BottomNavItem(
                          icon: items[i].$1,
                          label: items[i].$2,
                          selected: i == idx,
                          activeColor: activeColor,
                          inactiveColor: inactiveColor,
                          onTap: () => context.go(_tabs[i]),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        splashColor: activeColor.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.only(top: 9, bottom: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                scale: selected ? 1.05 : 1.0,
                child: Icon(icon, size: 23, color: color),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.15,
                  letterSpacing: -0.1,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}