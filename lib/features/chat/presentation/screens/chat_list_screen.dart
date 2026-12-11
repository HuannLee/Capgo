import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/avatar_cache_controller.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../controllers/chat_controller.dart';

/// Màn hình 03.01 - Danh sách tin nhắn & 09.05 Empty state (khớp 100% Figma).
class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(conversationsControllerProvider);
    final friends = ref.watch(friendsControllerProvider);
    final activePeers =
        friends.acceptedFriends.where((p) => p.isOnline).toList();
    final incomingCount = friends.incomingRequests.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tin nhắn'),
        actions: [
          IconButton(
            tooltip: 'Tìm kiếm tin nhắn',
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/chat/search'),
          ),
          IconButton(
            tooltip: 'Bạn bè & Khám phá',
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.group_outlined),
                if (incomingCount > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$incomingCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () => context.push('/chat/friends'),
          ),
          IconButton(
            tooltip: 'Tin nhắn mới',
            icon: const Icon(Icons.edit_square),
            onPressed: () => context.push('/chat/new'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await ref.read(conversationsControllerProvider.notifier).load();
          await ref.read(friendsControllerProvider.notifier).load();
          await ref.read(avatarCacheProvider.notifier).refreshAll();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Những cuộc trò chuyện gần gũi.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            PaperCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              onTap: () => context.push('/chat/search'),
              child: const Row(
                children: [
                  Icon(Icons.search, size: 18, color: AppColors.textHint),
                  SizedBox(width: 8),
                  Text(
                    'Tìm người hoặc cuộc trò chuyện',
                    style: TextStyle(color: AppColors.textHint, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ('all', 'Tất cả'),
                ('unread', 'Chưa đọc'),
                ('group', 'Nhóm'),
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
                        .read(conversationsControllerProvider.notifier)
                        .load(filter: entry.$1),
                  ),
                );
              }).toList(),
            ),
            if (activePeers.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Đang hoạt động',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 72,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: activePeers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (_, idx) {
                    final peer = activePeers[idx];
                    final shortName = peer.fullName.split(' ').last;
                    return GestureDetector(
                      onTap: () => context.push('/chat/peer/${peer.peerId}'),
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              LiveUserAvatar(
                                userId: peer.peerId,
                                fallbackName: peer.fullName,
                                radius: 22,
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: AppColors.success,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(shortName, style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Cuộc trò chuyện',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: () => context.push('/chat/scheduled'),
                  child: const Text(
                    'Tin hẹn giờ',
                    style: TextStyle(fontSize: 12, color: AppColors.primary),
                  ),
                ),
              ],
            ),
            if (state.isLoading) ...[
              const LoadingSkeleton(height: 72),
              const SizedBox(height: 10),
              const LoadingSkeleton(height: 72),
            ] else if (state.conversations.isEmpty) ...[
              EmptyStateView(
                icon: Icons.chat_bubble_outline,
                title: 'Chưa có cuộc trò chuyện nào',
                subtitle:
                    'Hãy kết bạn với bạn học VKU để bắt đầu nhắn tin hoặc tạo nhóm học tập mới.',
                actionLabel: 'Tìm bạn & Kết bạn',
                onAction: () => context.push('/chat/friends'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => context.push('/chat/new'),
                icon: const Icon(Icons.edit_square, size: 18),
                label: const Text('Tạo tin nhắn mới'),
              ),
            ] else
              for (final conv in state.conversations) ...[
                PaperCard(
                  onTap: () => context.push('/chat/room/${conv.id}'),
                  child: Row(
                    children: [
                      if (!conv.isGroup && conv.peerId != null)
                        LiveUserAvatar(
                          userId: conv.peerId,
                          fallbackName: conv.title,
                          radius: 22,
                        )
                      else
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: conv.isGroup
                              ? AppColors.bgWarm
                              : AppColors.successSurface,
                          child: Icon(
                            conv.isGroup
                                ? Icons.groups_outlined
                                : Icons.person_outline,
                            color: conv.isGroup
                                ? AppColors.primary
                                : AppColors.success,
                          ),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              conv.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              conv.lastMessageText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _formatTime(conv.lastMessageAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textHint,
                            ),
                          ),
                          if (conv.unreadCount > 0) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${conv.unreadCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}
