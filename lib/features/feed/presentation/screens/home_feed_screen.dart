import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/avatar_cache_controller.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../chat/presentation/controllers/chat_controller.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';
import '../../domain/entities/feed_entities.dart';
import '../controllers/feed_controller.dart';

/// Màn hình Home Feed (Paper & Coffee hiện đại: Bento hub gọn, Segmented filter, thẻ editorial).
class HomeFeedScreen extends ConsumerWidget {
  const HomeFeedScreen({super.key});

  String _greetingForHour(int hour) {
    if (hour < 12) return 'Chào buổi sáng';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  String _vietnameseWeekday(int weekday) {
    return switch (weekday) {
      DateTime.monday => 'Thứ 2',
      DateTime.tuesday => 'Thứ 3',
      DateTime.wednesday => 'Thứ 4',
      DateTime.thursday => 'Thứ 5',
      DateTime.friday => 'Thứ 6',
      DateTime.saturday => 'Thứ 7',
      _ => 'Chủ nhật',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(authControllerProvider).user;
    final profileAvatar =
        ref.watch(profileControllerProvider).bundle?.profile.avatarUrl;
    final currentAvatarUrl = profileAvatar ?? user?.avatarUrl;
    final feedState = ref.watch(feedControllerProvider);
    final unreadCount = ref.watch(notificationsControllerProvider).unreadCount;
    final conversations = ref.watch(conversationsControllerProvider).conversations;
    final incomingRequests = ref.watch(friendsControllerProvider).incomingRequests;

    final now = DateTime.now();
    final trimmedName = user?.fullName.trim() ?? '';
    final firstName =
        trimmedName.isEmpty ? 'bạn' : trimmedName.split(' ').last;
    final className = user?.className.trim() ?? '';
    final subtitleText = className.isNotEmpty
        ? '${_vietnameseWeekday(now.weekday)} · Lớp $className'
        : '${_vietnameseWeekday(now.weekday)} · Sinh viên VKU';

    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final warmTint =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF5EDE3);
    final sageTint =
        isDark ? const Color(0xFF252D23) : const Color(0xFFEAF0E4);

    final chatSubtitle = conversations.isNotEmpty
        ? (conversations.first.unreadCount > 0
            ? '${conversations.first.title} · ${conversations.first.unreadCount} mới'
            : conversations.first.title)
        : (incomingRequests.isNotEmpty
            ? '${incomingRequests.length} lời mời mới'
            : 'Kết bạn ngay');

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.coffee_rounded,
                color: isDark ? AppColors.darkBgMain : AppColors.bgWhite,
                size: 19,
              ),
            ),
            const SizedBox(width: 9),
            const Text(
              'CapGo',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: warmTint,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: borderColor, width: 0.8),
              ),
              child: Text(
                'VKU',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          _HeaderIconButton(
            tooltip: 'Tìm kiếm',
            icon: Icons.search_rounded,
            surface: surface,
            borderColor: borderColor,
            onTap: () => context.push('/feed/search'),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _HeaderIconButton(
              tooltip: 'Thông báo',
              icon: Icons.notifications_none_rounded,
              surface: surface,
              borderColor: borderColor,
              badgeCount: unreadCount,
              badgeColor: primary,
              onTap: () => context.push('/feed/notifications'),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: primary,
        onRefresh: () async {
          await Future.wait([
            ref.read(feedControllerProvider.notifier).loadPosts(),
            ref.read(notificationsControllerProvider.notifier).load(),
            ref.read(avatarCacheProvider.notifier).refreshAll(),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
          children: [
            Text(
              '${_greetingForHour(now.hour)}, $firstName',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitleText,
              style: TextStyle(fontSize: 12.5, color: secondaryText),
            ),
            const SizedBox(height: 12),

            // Bento Quick-Hub (gọn chiều cao theo feedback)
            Row(
              children: [
                Expanded(
                  child: _CompactBentoTile(
                    backgroundColor: warmTint,
                    borderColor: borderColor,
                    iconBgColor: surface,
                    iconColor: primary,
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Tin nhắn',
                    subtitle: chatSubtitle,
                    onTap: () => conversations.isNotEmpty
                        ? context.push('/chat/room/${conversations.first.id}')
                        : context.push('/chat/friends'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CompactBentoTile(
                    backgroundColor: sageTint,
                    borderColor: borderColor,
                    iconBgColor: surface,
                    iconColor: AppColors.success,
                    icon: Icons.calendar_today_outlined,
                    title: 'Lịch học',
                    subtitle: 'Lịch · Deadline · GPA',
                    onTap: () => context.go('/utilities'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Hàng 4 phím tắt ngang siêu gọn
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _QuickPill(
                    icon: Icons.public_rounded,
                    label: 'Cộng đồng',
                    surface: surface,
                    borderColor: borderColor,
                    iconColor: primary,
                    onTap: () => context.push('/community'),
                  ),
                  const SizedBox(width: 8),
                  _QuickPill(
                    icon: Icons.qr_code_2_rounded,
                    label: 'Sự kiện QR',
                    surface: surface,
                    borderColor: borderColor,
                    iconColor: primary,
                    onTap: () => context.push('/community/events'),
                  ),
                  const SizedBox(width: 8),
                  _QuickPill(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Tài chính',
                    surface: surface,
                    borderColor: borderColor,
                    iconColor: AppColors.success,
                    onTap: () => context.push('/finance'),
                  ),
                  const SizedBox(width: 8),
                  _QuickPill(
                    icon: Icons.inventory_2_outlined,
                    label: 'Đồ thất lạc',
                    surface: surface,
                    borderColor: borderColor,
                    iconColor: AppColors.warmSand,
                    onTap: () => context.push('/community/lost-found'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Ô soạn bài viết bo tròn hiện đại
            Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.push('/feed/create'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        UserAvatar(
                          avatarUrl: currentAvatarUrl,
                          fallbackName: user?.fullName ?? 'CapGo',
                          radius: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Hôm nay bạn muốn chia sẻ gì?',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textHint,
                            ),
                          ),
                        ),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: warmTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.photo_outlined,
                            color: primary,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Segmented filter bar hiện đại
            _SegmentedFilterBar(
              currentFilter: feedState.filter,
              onSelect: (f) =>
                  ref.read(feedControllerProvider.notifier).loadPosts(filter: f),
            ),
            const SizedBox(height: 12),

            if (feedState.isLoading) ...[
              const LoadingSkeleton(height: 140),
              const SizedBox(height: 12),
              const LoadingSkeleton(height: 140),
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

class _HeaderIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color surface;
  final Color borderColor;
  final int badgeCount;
  final Color? badgeColor;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.surface,
    required this.borderColor,
    required this.onTap,
    this.badgeCount = 0,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: surface,
            shape: CircleBorder(side: BorderSide(color: borderColor)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 38,
                height: 38,
                child: Icon(icon, size: 20),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: badgeColor ?? AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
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
    );
  }
}

class _CompactBentoTile extends StatelessWidget {
  final Color backgroundColor;
  final Color borderColor;
  final Color iconBgColor;
  final Color iconColor;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CompactBentoTile({
    required this.backgroundColor,
    required this.borderColor,
    required this.iconBgColor,
    required this.iconColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final subColor =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Material(
      color: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 17, color: iconColor),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: subColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color surface;
  final Color borderColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _QuickPill({
    required this.icon,
    required this.label,
    required this.surface,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      shape: StadiumBorder(side: BorderSide(color: borderColor)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentedFilterBar extends StatelessWidget {
  final String currentFilter;
  final ValueChanged<String> onSelect;

  const _SegmentedFilterBar({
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
      ('friends', 'Bạn bè'),
      ('group', 'Nhóm'),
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

class _FeedPostCard extends ConsumerWidget {
  final FeedPost post;
  final bool isOwnPost;

  const _FeedPostCard({
    required this.post,
    required this.isOwnPost,
  });

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${diff.inDays} ngày trước';
  }

  (IconData, String) _visibilityMeta(String visibility) {
    return switch (visibility) {
      'public' => (Icons.public_rounded, 'Công khai'),
      'friends' => (Icons.people_outline_rounded, 'Bạn bè'),
      'class' => (Icons.school_outlined, 'Cùng lớp'),
      'group' => (Icons.groups_outlined, 'Nhóm'),
      _ => (Icons.public_rounded, 'Công khai'),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final visMeta = _visibilityMeta(post.visibility);

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.035),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LiveUserAvatar(
                userId: post.authorId,
                fallbackName: post.authorName,
                radius: 19,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_relativeTime(post.createdAt)} · ',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: secondaryText,
                          ),
                        ),
                        Tooltip(
                          message: visMeta.$2,
                          child: Icon(
                            visMeta.$1,
                            size: 13.5,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_horiz_rounded,
                  color: secondaryText,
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
                    child:
                        Text(post.isSaved ? 'Bỏ lưu bài viết' : 'Lưu bài viết'),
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
            const SizedBox(height: 11),
            Text(
              post.content,
              style: const TextStyle(fontSize: 14.5, height: 1.48),
            ),
          ],
          if (post.hashtags.isNotEmpty) ...[
            const SizedBox(height: 7),
            Wrap(
              spacing: 6,
              children: post.hashtags
                  .map(
                    (tag) => Text(
                      tag.startsWith('#') ? tag : '#$tag',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: primary,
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
              borderRadius: BorderRadius.circular(14),
              child: _PostImagePreview(pathOrUrl: post.imageUrls.first),
            ),
          ],
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 0.8, color: borderColor),
          const SizedBox(height: 8),
          Row(
            children: [
              InkWell(
                onTap: () =>
                    ref.read(feedControllerProvider.notifier).toggleLike(post.id),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        post.isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 20,
                        color: post.isLiked
                            ? const Color(0xFFD9534F)
                            : secondaryText,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${post.likesCount}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: post.isLiked
                              ? const Color(0xFFD9534F)
                              : secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 22),
              InkWell(
                onTap: () => context.push('/feed/comments/${post.id}'),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 19,
                        color: secondaryText,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${post.commentsCount}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () =>
                    ref.read(feedControllerProvider.notifier).toggleSave(post.id),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    post.isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 20,
                    color: post.isSaved ? primary : secondaryText,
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
    return capGoImage(
      pathOrUrl,
      height: 200,
      width: double.infinity,
      fit: BoxFit.cover,
      errorWidget: const SizedBox.shrink(),
    );
  }
}
