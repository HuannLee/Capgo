import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/profile_entities.dart';
import '../controllers/profile_controller.dart';

/// Trang cá nhân (Hoạt động / Đã lưu / Ảnh).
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
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final l10n = AppStrings.of(context);
    final authUser = ref.watch(authControllerProvider).user;
    final state = ref.watch(profileControllerProvider);
    final bundle = state.bundle;
    final profile = bundle?.profile;

    final fullName =
        profile?.fullName ?? authUser?.fullName ?? 'Sinh viên CapGo';
    final username = profile?.username ?? authUser?.username ?? 'capgo';
    final bio =
        profile?.bio ?? authUser?.bio ?? 'Học cùng nhau, tiến bộ mỗi ngày.';
    final studentId = profile?.studentId ?? authUser?.studentId ?? 'SV240001';
    final className = profile?.className ?? authUser?.className ?? 'CNTT 24A';
    final major = profile?.major ?? 'Công nghệ thông tin';
    final university = profile?.university ?? authUser?.university ?? 'VKU';
    final cohort = profile?.cohort ?? '2024 – 2028';
    final avatarUrl = profile?.avatarUrl ?? authUser?.avatarUrl;

    final stats = bundle?.stats ?? const ProfileStats();
    final posts = bundle?.recentPosts ?? const [];
    final saved = bundle?.savedItems ?? const [];
    final gallery = bundle?.galleryImages ?? const [];

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n.profileTitle,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
        actions: [
          _HeaderCircleButton(
            tooltip: l10n.settingsTitle,
            icon: Icons.settings_outlined,
            surface: surface,
            borderColor: borderColor,
            iconColor: textPrimary,
            onTap: () => context.push('/profile/settings'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: RefreshIndicator(
        color: primary,
        onRefresh: () =>
            ref.read(profileControllerProvider.notifier).loadBundle(),
        child: NestedScrollView(
          headerSliverBuilder: (_, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => context.push('/profile/edit'),
                            child: UserAvatar(
                              avatarUrl: avatarUrl,
                              fallbackName: fullName,
                              radius: 33,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '@$username',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: secondaryText,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primary.withValues(
                                      alpha: isDark ? 0.18 : 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$studentId · $className',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        bio,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.school_outlined,
                            size: 15,
                            color: secondaryText,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '$university · $major ($cohort)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: softFill,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _StatColumn(
                                label: l10n.isEnglish ? 'Posts' : 'Bài viết',
                                value: '${stats.postsCount}',
                                textPrimary: textPrimary,
                                secondaryText: secondaryText,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 26,
                              color: borderColor,
                            ),
                            Expanded(
                              child: _StatColumn(
                                label: l10n.isEnglish ? 'Friends' : 'Bạn bè',
                                value: '${stats.friendsCount}',
                                textPrimary: textPrimary,
                                secondaryText: secondaryText,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 26,
                              color: borderColor,
                            ),
                            Expanded(
                              child: _StatColumn(
                                label: l10n.isEnglish ? 'Groups' : 'Nhóm',
                                value: '${stats.groupsCount}',
                                textPrimary: textPrimary,
                                secondaryText: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => context.push('/profile/edit'),
                              style: FilledButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: primaryOnFill,
                                minimumSize: const Size(0, 42),
                                shape: const StadiumBorder(),
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 17),
                              label: Text(
                                l10n.editProfile,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  context.push('/profile/privacy-security'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: textPrimary,
                                side: BorderSide(color: borderColor),
                                minimumSize: const Size(0, 42),
                                shape: const StadiumBorder(),
                              ),
                              icon:
                                  const Icon(Icons.shield_outlined, size: 17),
                              label: Text(
                                l10n.isEnglish ? 'Privacy' : 'Bảo mật',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabHeaderDelegate(
                TabBar(
                  controller: _tabController,
                  labelColor: primary,
                  unselectedLabelColor: secondaryText,
                  indicatorColor: primary,
                  indicatorWeight: 2.5,
                  dividerColor: Colors.transparent,
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: [
                    Tab(text: l10n.isEnglish ? 'Activity' : 'Hoạt động'),
                    Tab(text: l10n.isEnglish ? 'Saved' : 'Đã lưu'),
                    Tab(text: l10n.isEnglish ? 'Photos' : 'Ảnh'),
                  ],
                ),
                canvas,
                borderColor,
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
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      itemCount: posts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final p = posts[i];
                        return Material(
                          color: surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: borderColor),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => context.push('/feed/comments/${p.id}'),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: primary.withValues(
                                        alpha: isDark ? 0.18 : 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      p.topic,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    p.content,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.45,
                                      color: textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    '${p.likesCount} thích · ${p.commentsCount} bình luận',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
                      actionLabel:
                          l10n.isEnglish ? 'Open library' : 'Mở kho lưu',
                      onAction: () => context.push('/profile/saved'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: saved.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        thickness: 1,
                        indent: 68,
                        endIndent: 16,
                        color: dividerColor,
                      ),
                      itemBuilder: (_, i) {
                        final item = saved[i];
                        return InkWell(
                          onTap: () => context.push('/profile/saved'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: softFill,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.bookmark_rounded,
                                    size: 20,
                                    color: primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.subtitle.isNotEmpty
                                            ? item.subtitle
                                            : item.itemType,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                  color: secondaryText,
                                ),
                              ],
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
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: capGoImage(
                            src,
                            fit: BoxFit.cover,
                            errorWidget: Container(
                              color: softFill,
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.image_outlined,
                                color: secondaryText,
                              ),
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

class _HeaderCircleButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color surface;
  final Color borderColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _HeaderCircleButton({
    required this.tooltip,
    required this.icon,
    required this.surface,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: surface,
        shape: CircleBorder(
          side: BorderSide(color: borderColor, width: 1),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color textPrimary;
  final Color secondaryText;

  const _StatColumn({
    required this.label,
    required this.value,
    required this.textPrimary,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: secondaryText,
          ),
        ),
      ],
    );
  }
}

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color bgColor;
  final Color borderColor;

  _TabHeaderDelegate(this.tabBar, this.bgColor, this.borderColor);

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
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          bottom: BorderSide(color: borderColor, width: 0.8),
        ),
      ),
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) =>
      oldDelegate.bgColor != bgColor ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.tabBar != tabBar;
}