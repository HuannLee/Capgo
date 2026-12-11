import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/entities/feed_entities.dart';
import '../controllers/feed_controller.dart';

/// Màn hình 02.06 - Thông báo hoạt động (lọc Tất cả / Chưa đọc / Đã đọc + deep-link).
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

  IconData _iconForType(String type) {
    return switch (type) {
      'deadline' => Icons.assignment_late_outlined,
      'message' => Icons.chat_bubble_outline,
      'like' => Icons.favorite_outline,
      'comment' => Icons.mode_comment_outlined,
      'friend_request' => Icons.person_add_outlined,
      'document' => Icons.description_outlined,
      'grade' => Icons.school_outlined,
      _ => Icons.notifications_none,
    };
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Text('Thông báo'),
        actions: [
          if (state.unreadCount > 0)
            TextButton(
              onPressed: () => ref
                  .read(notificationsControllerProvider.notifier)
                  .markAllRead(),
              child: const Text(
                'Đọc tất cả',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () =>
            ref.read(notificationsControllerProvider.notifier).load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                ('all', 'Tất cả'),
                ('unread', 'Chưa đọc'),
                ('read', 'Đã đọc'),
              ].map((entry) {
                final active = state.filter == entry.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.$2),
                    selected: active,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.bgSoft,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    onSelected: (_) => ref
                        .read(notificationsControllerProvider.notifier)
                        .setFilter(entry.$1),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            if (state.isLoading && items.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (items.isEmpty)
              const EmptyStateView(
                icon: Icons.notifications_off_outlined,
                title: 'Không có thông báo',
                subtitle:
                    'Mọi cập nhật tương tác, kết bạn, tin nhắn và điểm số sẽ hiện tại đây.',
              )
            else ...[
              if (todayItems.isNotEmpty) ...[
                const Text('Hôm nay',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 8),
                for (final n in todayItems)
                  _NotificationTile(
                    item: n,
                    icon: _iconForType(n.type),
                    onTap: () => _handleTap(context, ref, n),
                  ),
                const SizedBox(height: 12),
              ],
              if (earlierItems.isNotEmpty) ...[
                const Text('Trước đó',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 8),
                for (final n in earlierItems)
                  _NotificationTile(
                    item: n,
                    icon: _iconForType(n.type),
                    onTap: () => _handleTap(context, ref, n),
                  ),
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

class _NotificationTile extends StatelessWidget {
  final AppNotification item;
  final IconData icon;
  final VoidCallback onTap;

  const _NotificationTile({
    required this.item,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hh = item.createdAt.hour.toString().padLeft(2, '0');
    final mm = item.createdAt.minute.toString().padLeft(2, '0');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PaperCard(
        backgroundColor: item.isRead ? null : AppColors.bgWarm,
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.bgWhite,
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (!item.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.body,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$hh:$mm',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
