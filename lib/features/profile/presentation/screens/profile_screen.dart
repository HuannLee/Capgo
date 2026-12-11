import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/profile_entities.dart';
import '../controllers/profile_controller.dart';

/// Màn hình 08.01, 08.16, 08.17 - Trang cá nhân (Hoạt động / Đã lưu / Ảnh).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppStrings.of(context);
    final authUser = ref.watch(authControllerProvider).user;
    final state = ref.watch(profileControllerProvider);
    final bundle = state.bundle;
    final profile = bundle?.profile;

    final fullName = profile?.fullName ?? authUser?.fullName ?? 'Sinh viên CapGo';
    final username = profile?.username ?? authUser?.username ?? 'capgo';
    final bio = profile?.bio ?? authUser?.bio ?? 'Học cùng nhau, tiến bộ mỗi ngày.';
    final studentId = profile?.studentId ?? authUser?.studentId ?? 'SV240001';
    final className = profile?.className ?? authUser?.className ?? 'CNTT 24A';
    final major = profile?.major ?? 'Công nghệ thông tin';
    final university = profile?.university ?? authUser?.university ?? 'VKU';
    final cohort = profile?.cohort ?? '2024 – 2028';
    final avatarUrl = profile?.avatarUrl;

    final stats = bundle?.stats ?? const ProfileStats();
    final posts = bundle?.recentPosts ?? const [];
    final saved = bundle?.savedItems ?? const [];
    final gallery = bundle?.galleryImages ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        actions: [
          IconButton(
            tooltip: l10n.settingsTitle,
            onPressed: () => context.push('/profile/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(profileControllerProvider.notifier).loadBundle(),
        child: NestedScrollView(
          headerSliverBuilder: (_, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: [
                    PaperCard(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => context.push('/profile/edit'),
                                child: _AvatarPreview(
                                  fullName: fullName,
                                  avatarUrl: avatarUrl,
                                  isDark: isDark,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fullName,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '@$username',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.darkSurfaceElevated
                                            : AppColors.bgWarm,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$studentId · $className',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? AppColors.darkPrimary
                                              : AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              bio,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '$university · $major ($cohort)',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _StatColumn(
                                label: l10n.isEnglish ? 'Posts' : 'Bài viết',
                                value: '${stats.postsCount}',
                              ),
                              _StatColumn(
                                label: l10n.isEnglish ? 'Friends' : 'Bạn bè',
                                value: '${stats.friendsCount}',
                              ),
                              _StatColumn(
                                label: l10n.isEnglish ? 'Groups' : 'Nhóm',
                                value: '${stats.groupsCount}',
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => context.push('/profile/edit'),
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  label: Text(l10n.editProfile),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      context.push('/profile/privacy-security'),
                                  icon: const Icon(Icons.shield_outlined,
                                      size: 18),
                                  label: Text(
                                    l10n.isEnglish ? 'Privacy' : 'Bảo mật',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabHeaderDelegate(
                TabBar(
                  controller: _tabController,
                  tabs: [
                    Tab(text: l10n.isEnglish ? 'Activity' : 'Hoạt động'),
                    Tab(text: l10n.isEnglish ? 'Saved' : 'Đã lưu'),
                    Tab(text: l10n.isEnglish ? 'Photos' : 'Ảnh'),
                  ],
                ),
                isDark ? AppColors.darkBgMain : AppColors.bgMain,
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Hoạt động
              posts.isEmpty
                  ? EmptyStateView(
                      icon: Icons.article_outlined,
                      title: l10n.isEnglish
                          ? 'No posts yet'
                          : 'Chưa có bài viết nào',
                      subtitle: l10n.isEnglish
                          ? 'Share study notes on the Home Feed.'
                          : 'Hãy chia sẻ ghi chú học tập đầu tiên trên Bảng tin.',
                      actionLabel:
                          l10n.isEnglish ? 'Create post' : 'Đăng bài mới',
                      onAction: () => context.push('/feed/create'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: posts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final p = posts[i];
                        return PaperCard(
                          onTap: () => context.push('/feed/comments/${p.id}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.topic,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? AppColors.darkPrimary
                                      : AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(p.content),
                              const SizedBox(height: 8),
                              Text(
                                '${p.likesCount} thích · ${p.commentsCount} bình luận',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

              // Tab 2: Đã lưu
              saved.isEmpty
                  ? EmptyStateView(
                      icon: Icons.bookmark_border,
                      title: l10n.isEnglish
                          ? 'Nothing saved yet'
                          : 'Kho lưu trữ đang trống',
                      subtitle: l10n.isEnglish
                          ? 'Open Saved Library to add study links or documents.'
                          : 'Mở kho nội dung đã lưu để ghim tài liệu và liên kết học tập.',
                      actionLabel: l10n.isEnglish ? 'Open library' : 'Mở kho lưu',
                      onAction: () => context.push('/profile/saved'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: saved.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final item = saved[i];
                        return PaperCard(
                          onTap: () => context.push('/profile/saved'),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.bookmark_rounded,
                              color: AppColors.primary,
                            ),
                            title: Text(
                              item.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              item.subtitle.isNotEmpty
                                  ? item.subtitle
                                  : item.itemType,
                            ),
                          ),
                        );
                      },
                    ),

              // Tab 3: Ảnh
              gallery.isEmpty
                  ? EmptyStateView(
                      icon: Icons.photo_library_outlined,
                      title: l10n.isEnglish ? 'No photos yet' : 'Chưa có ảnh nào',
                      subtitle: l10n.isEnglish
                          ? 'Photos from your posts will appear here.'
                          : 'Ảnh đính kèm từ bài viết của bạn sẽ hiển thị tại đây.',
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: gallery.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                      ),
                      itemBuilder: (_, i) {
                        final src = gallery[i];
                        final isLocalFile = !src.startsWith('http') && !kIsWeb;
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: isLocalFile
                              ? Image.file(
                                  File(src),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: AppColors.bgWarm,
                                    child: const Icon(Icons.image_outlined),
                                  ),
                                )
                              : Image.network(
                                  src,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: AppColors.bgWarm,
                                    child: const Icon(Icons.image_outlined),
                                  ),
                                ),
                        );
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarPreview extends StatelessWidget {
  final String fullName;
  final String? avatarUrl;
  final bool isDark;

  const _AvatarPreview({
    required this.fullName,
    required this.avatarUrl,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final initial =
        fullName.trim().isNotEmpty ? fullName.trim()[0].toUpperCase() : 'C';

    if (avatarUrl != null && avatarUrl!.isNotEmpty && !kIsWeb) {
      if (avatarUrl!.startsWith('http')) {
        return CircleAvatar(
          radius: 32,
          backgroundImage: NetworkImage(avatarUrl!),
        );
      }
      return CircleAvatar(
        radius: 32,
        backgroundImage: FileImage(File(avatarUrl!)),
      );
    }

    return CircleAvatar(
      radius: 32,
      backgroundColor: isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: isDark ? AppColors.darkPrimary : AppColors.primary,
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;

  const _StatColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color bgColor;

  _TabHeaderDelegate(this.tabBar, this.bgColor);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(color: bgColor, child: tabBar);
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) =>
      oldDelegate.bgColor != bgColor || oldDelegate.tabBar != tabBar;
}
