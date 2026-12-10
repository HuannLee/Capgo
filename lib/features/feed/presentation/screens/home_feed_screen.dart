import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../chat/presentation/controllers/chat_controller.dart';
import '../../domain/entities/feed_entities.dart';
import '../controllers/feed_controller.dart';

/// Màn hình 02.01 - Bảng tin trang chủ (khớp 100% Figma Paper & Coffee).
class HomeFeedScreen extends ConsumerWidget {
  const HomeFeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final feedState = ref.watch(feedControllerProvider);
    final unreadCount = ref.watch(notificationsControllerProvider).unreadCount;
    final conversations = ref.watch(conversationsControllerProvider).conversations;
    final incomingRequests = ref.watch(friendsControllerProvider).incomingRequests;
    final firstName = (user?.fullName.split(' ').last) ?? 'An';

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.coffee_outlined, color: AppColors.primary, size: 22),
            SizedBox(width: 8),
            Text('CapGo'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Cộng đồng & Đời sống',
            icon: const Icon(Icons.groups_2_outlined),
            onPressed: () => context.push('/community'),
          ),
          IconButton(
            tooltip: 'Tìm kiếm',
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/feed/search'),
          ),
          IconButton(
            tooltip: 'Thông báo',
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none),
                if (unreadCount > 0)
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
                        '$unreadCount',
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
            onPressed: () => context.push('/feed/notifications'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () =>
            ref.read(feedControllerProvider.notifier).loadPosts(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Chào buổi sáng, $firstName',
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Một ngày mới, thêm một bước tiến.',
              style:
                  TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            PaperCard(
              onTap: () => context.push('/feed/create'),
              child: const Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.bgWarm,
                    child:
                        Icon(Icons.edit_outlined, color: AppColors.primary),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Hôm nay bạn muốn chia sẻ gì?',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  Icon(Icons.image_outlined, color: AppColors.primary),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PaperCard(
                    backgroundColor: AppColors.bgWarm,
                    onTap: () => conversations.isNotEmpty
                        ? context.push('/chat/room/${conversations.first.id}')
                        : context.push('/chat/friends'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          conversations.isNotEmpty
                              ? conversations.first.title
                              : 'Kết bạn & Nhắn tin',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          conversations.isNotEmpty
                              ? (conversations.first.lastMessageText.isEmpty
                                  ? 'Mở cuộc trò chuyện'
                                  : conversations.first.lastMessageText)
                              : (incomingRequests.isNotEmpty
                                  ? '${incomingRequests.length} lời mời kết bạn'
                                  : 'Tìm bạn học VKU ngay'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PaperCard(
                    backgroundColor: AppColors.successSurface,
                    onTap: () => context.go('/utilities'),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tiện ích học tập',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Lịch học · Deadline · GPA',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PaperCard(
              backgroundColor: AppColors.bgSoft,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => context.push('/community'),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.bgWhite,
                    child: Icon(
                      Icons.apartment_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cộng đồng & Đời sống VKU',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'CLB · Sự kiện QR · Bản đồ · Phòng tự học · Đồ thất lạc',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: AppColors.textSecondary),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _FilterBar(
              currentFilter: feedState.filter,
              onSelect: (f) =>
                  ref.read(feedControllerProvider.notifier).loadPosts(filter: f),
            ),
            const SizedBox(height: 12),
            if (feedState.isLoading) ...[
              const LoadingSkeleton(height: 130),
              const SizedBox(height: 12),
              const LoadingSkeleton(height: 130),
            ] else if (feedState.posts.isEmpty) ...[
              EmptyStateView(
                icon: Icons.article_outlined,
                title: 'Chưa có bài viết nào trên bảng tin',
                subtitle:
                    'Hãy kết bạn với bạn học VKU hoặc đăng bài viết đầu tiên của bạn.',
                actionLabel: 'Đăng bài mới',
                onAction: () => context.push('/feed/create'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => context.push('/chat/friends'),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Tìm & Kết bạn học ngay'),
              ),
            ] else ...[
              for (final post in feedState.posts) ...[
                _FeedPostCard(
                  post: post,
                  isOwnPost: post.authorId == (user?.id ?? ''),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final String currentFilter;
  final ValueChanged<String> onSelect;

  const _FilterBar({required this.currentFilter, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    const items = [
      ('all', 'Tất cả'),
      ('friends', 'Bạn bè'),
      ('group', 'Nhóm'),
    ];
    return Row(
      children: items.map((entry) {
        final active = currentFilter == entry.$1;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(entry.$2),
            selected: active,
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.bgSoft,
            side: const BorderSide(color: AppColors.border),
            labelStyle: TextStyle(
              color: active ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            onSelected: (_) => onSelect(entry.$1),
          ),
        );
      }).toList(),
    );
  }
}

class _FeedPostCard extends ConsumerWidget {
  final FeedPost post;
  final bool isOwnPost;

  const _FeedPostCard({required this.post, required this.isOwnPost});

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${diff.inDays} ngày trước';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initials = post.authorName
        .split(' ')
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();

    return PaperCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.bgWarm,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.authorName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${_relativeTime(post.createdAt)} · ${post.authorSubtitle}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_horiz,
                  color: AppColors.textSecondary,
                ),
                onSelected: (value) async {
                  if (value == 'save') {
                    await ref
                        .read(feedControllerProvider.notifier)
                        .toggleSave(post.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            post.isSaved
                                ? 'Đã bỏ khỏi danh sách lưu'
                                : 'Đã lưu bài viết',
                          ),
                        ),
                      );
                    }
                  } else if (value == 'delete') {
                    await ref
                        .read(feedControllerProvider.notifier)
                        .deletePost(post.id);
                  } else if (value == 'report') {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Đã ghi nhận báo cáo để quản trị viên xem xét.'),
                      ),
                    );
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'save',
                    child: Text(post.isSaved ? 'Bỏ lưu bài viết' : 'Lưu bài viết'),
                  ),
                  if (isOwnPost)
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Xóa bài viết',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'report',
                    child: Text('Báo cáo nội dung'),
                  ),
                ],
              ),
            ],
          ),
          if (post.content.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              post.content,
              style: const TextStyle(fontSize: 14, height: 1.45),
            ),
          ],
          if (post.hashtags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: post.hashtags
                  .map(
                    (tag) => Text(
                      tag.startsWith('#') ? tag : '#$tag',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (post.imageUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _PostImagePreview(pathOrUrl: post.imageUrls.first),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                onTap: () => ref
                    .read(feedControllerProvider.notifier)
                    .toggleLike(post.id),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        post.isLiked
                            ? Icons.favorite
                            : Icons.favorite_border,
                        size: 18,
                        color: post.isLiked
                            ? AppColors.danger
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${post.likesCount}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              InkWell(
                onTap: () => context.push('/feed/comments/${post.id}'),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline,
                        size: 17,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${post.commentsCount} bình luận',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PostImagePreview extends StatelessWidget {
  final String pathOrUrl;
  const _PostImagePreview({required this.pathOrUrl});

  @override
  Widget build(BuildContext context) {
    if (pathOrUrl.startsWith('http')) {
      return Image.network(
        pathOrUrl,
        height: 180,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }
    final file = File(pathOrUrl);
    if (!file.existsSync()) return const SizedBox.shrink();
    return Image.file(
      file,
      height: 180,
      width: double.infinity,
      fit: BoxFit.cover,
    );
  }
}
