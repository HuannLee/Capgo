import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../domain/entities/feed_entities.dart';
import '../controllers/feed_controller.dart';

/// Màn hình Thông báo hoạt động (Paper & Coffee hiện đại: Segmented filter, danh sách full-width, icon phân màu).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(notificationsControllerProvider.notifier).load();
      }
    });
  }

  _NotifBadgeStyle _badgeStyle(String type, bool isDark) {
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    return switch (type) {
      'like' => _NotifBadgeStyle(
          icon: Icons.favorite_rounded,
          background:
              isDark ? const Color(0xFF412826) : const Color(0xFFFDECEB),
          foreground:
              isDark ? const Color(0xFFEE7B76) : const Color(0xFFD9534F),
        ),
      'comment' => _NotifBadgeStyle(
          icon: Icons.mode_comment_outlined,
          background:
              isDark ? const Color(0xFF3A2E24) : const Color(0xFFEFE3D4),
          foreground: isDark ? const Color(0xFFD7A37B) : primary,
        ),
      'friend_request' => _NotifBadgeStyle(
          icon: Icons.person_add_outlined,
          background:
              isDark ? const Color(0xFF263324) : const Color(0xFFE8F0E3),
          foreground:
              isDark ? const Color(0xFF8FB57E) : const Color(0xFF5E7A52),
        ),
      'message' => _NotifBadgeStyle(
          icon: Icons.chat_bubble_outline_rounded,
          background:
              isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0),
          foreground: primary,
        ),
      'deadline' => _NotifBadgeStyle(
          icon: Icons.calendar_today_outlined,
          background:
              isDark ? const Color(0xFF352D24) : const Color(0xFFF3ECE1),
          foreground: isDark ? AppColors.darkPrimary : const Color(0xFF8E6240),
        ),
      'document' => _NotifBadgeStyle(
          icon: Icons.description_outlined,
          background:
              isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
          foreground: primary,
        ),
      'grade' => _NotifBadgeStyle(
          icon: Icons.school_outlined,
          background:
              isDark ? const Color(0xFF263324) : AppColors.successSurface,
          foreground:
              isDark ? const Color(0xFF8FB57E) : AppColors.success,
        ),
      _ => _NotifBadgeStyle(
          icon: Icons.notifications_none_rounded,
          background:
              isDark ? AppColors.darkSurfaceElevated : AppColors.bgSoft,
          foreground: primary,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final state = ref.watch(notificationsControllerProvider);
    final items = state.filteredItems;
    final now = DateTime.now();
    final todayItems = items
        .where((n) => now.difference(n.createdAt).inHours < 24)
        .toList();
    final earlierItems = items
        .where((n) => now.difference(n.createdAt).inHours >= 24)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Thông báo',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (state.unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: () => ref
                    .read(notificationsControllerProvider.notifier)
                    .markAllRead(),
                icon: Icon(Icons.done_all_rounded, size: 17, color: primary),
                label: Text(
                  'Đọc tất cả',
                  style: TextStyle(
                    color: primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: primary,
        onRefresh: () =>
            ref.read(notificationsControllerProvider.notifier).load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: _SegmentedNotifFilterBar(
                currentFilter: state.filter,
                onSelect: (f) => ref
                    .read(notificationsControllerProvider.notifier)
                    .setFilter(f),
              ),
            ),
            if (state.isLoading && items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: EmptyStateView(
                  icon: Icons.notifications_off_outlined,
                  title: 'Không có thông báo',
                  subtitle:
                      'Mọi cập nhật tương tác, kết bạn, tin nhắn và điểm số sẽ hiện tại đây.',
                ),
              )
            else ...[
              if (todayItems.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  child: Text(
                    'HÔM NAY',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                      letterSpacing: 0.6,
                      color: secondaryText,
                    ),
                  ),
                ),
                for (var i = 0; i < todayItems.length; i++) ...[
                  _NotificationRow(
                    item: todayItems[i],
                    style: _badgeStyle(todayItems[i].type, isDark),
                    onTap: () => _handleTap(context, ref, todayItems[i]),
                  ),
                  if (i < todayItems.length - 1)
                    Divider(height: 1, thickness: 0.8, color: borderColor),
                ],
              ],
              if (earlierItems.isNotEmpty) ...[
                if (todayItems.isNotEmpty)
                  Divider(height: 12, thickness: 1, color: borderColor),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(
                    'TRƯỚC ĐÓ',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                      letterSpacing: 0.6,
                      color: secondaryText,
                    ),
                  ),
                ),
                for (var i = 0; i < earlierItems.length; i++) ...[
                  _NotificationRow(
                    item: earlierItems[i],
                    style: _badgeStyle(earlierItems[i].type, isDark),
                    onTap: () => _handleTap(context, ref, earlierItems[i]),
                  ),
                  if (i < earlierItems.length - 1)
                    Divider(height: 1, thickness: 0.8, color: borderColor),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _handleTap(
    BuildContext context,
    WidgetRef ref,
    AppNotification n,
  ) async {
    await ref.read(notificationsControllerProvider.notifier).markRead(n.id);
    if (!context.mounted) return;
    final route = n.targetRoute;
    if (route == null || route.isEmpty) return;
    if (route.startsWith('/feed/') ||
        route.startsWith('/chat/') ||
        route.startsWith('/profile/') ||
        route.startsWith('/community')) {
      context.push(route);
    } else {
      context.go(route);
    }
  }
}

class _SegmentedNotifFilterBar extends StatelessWidget {
  final String currentFilter;
  final ValueChanged<String> onSelect;

  const _SegmentedNotifFilterBar({
    required this.currentFilter,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgSoft;
    final activeColor = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final inactiveText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final activeText =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;

    const items = [
      ('all', 'Tất cả'),
      ('unread', 'Chưa đọc'),
      ('read', 'Đã đọc'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
          width: 0.8,
        ),
      ),
      child: Row(
        children: items.map((entry) {
          final active = currentFilter == entry.$1;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(entry.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active ? activeColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.22 : 0.06),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  entry.$2,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? activeText : inactiveText,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _NotifBadgeStyle {
  final IconData icon;
  final Color background;
  final Color foreground;

  const _NotifBadgeStyle({
    required this.icon,
    required this.background,
    required this.foreground,
  });
}

class _NotificationRow extends StatelessWidget {
  final AppNotification item;
  final _NotifBadgeStyle style;
  final VoidCallback onTap;

  const _NotificationRow({
    required this.item,
    required this.style,
    required this.onTap,
  });

  String _relativeTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    if (diff.inDays == 1) {
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return 'Hôm qua · $hh:$mm';
    }
    return '${diff.inDays} ngày trước';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? AppColors.darkTextSecondary : AppColors.textHint;
    final unreadBg =
        isDark ? const Color(0xFF2E261F) : const Color(0xFFF6EDE3);
    final readBg = isDark ? AppColors.darkBgMain : AppColors.bgMain;

    return Material(
      color: item.isRead ? readBg : unreadBg,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: style.background,
                  shape: BoxShape.circle,
                ),
                child: Icon(style.icon, size: 20, color: style.foreground),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontWeight:
                            item.isRead ? FontWeight.w600 : FontWeight.w700,
                        fontSize: 13.5,
                        height: 1.35,
                      ),
                    ),
                    if (item.body.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: secondaryText,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      _relativeTime(item.createdAt),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: hintText,
                      ),
                    ),
                  ],
                ),
              ),
              if (!item.isRead) ...[
                const SizedBox(width: 10),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    color: primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
