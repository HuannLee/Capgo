import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../domain/entities/community_entities.dart';
import '../controllers/community_controller.dart';

/// Khám phá cộng đồng & Lối tắt Đời sống học đường.
class CommunityHubScreen extends ConsumerWidget {
  const CommunityHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final successFg = isDark ? const Color(0xFFAEC493) : AppColors.success;

    final state = ref.watch(communityControllerProvider);
    final ctrl = ref.read(communityControllerProvider.notifier);

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 16,
        title: Text(
          'Cộng đồng & Đời sống',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: primary,
        onRefresh: () => ctrl.load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Text(
              'Bạn muốn cùng ai học điều mới?',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Kết nối CLB học thuật, săn vé sự kiện QR và tiện ích khuôn viên VKU.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: secondaryText,
              ),
            ),
            const SizedBox(height: 16),

            // 4 lối tắt tiện ích khuôn viên VKU
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.25,
              children: [
                _ShortcutTile(
                  icon: Icons.qr_code_2_rounded,
                  title: 'Sự kiện QR',
                  subtitle: 'Đăng ký & Check-in',
                  surface: surface,
                  borderColor: borderColor,
                  iconBg: primary.withValues(alpha: isDark ? 0.2 : 0.14),
                  iconColor: primary,
                  textPrimary: textPrimary,
                  secondaryText: secondaryText,
                  onTap: () => context.push('/community/events'),
                ),
                _ShortcutTile(
                  icon: Icons.map_outlined,
                  title: 'Bản đồ VKU',
                  subtitle: 'Tòa nhà & Khu vực',
                  surface: surface,
                  borderColor: borderColor,
                  iconBg: AppColors.success.withValues(
                    alpha: isDark ? 0.22 : 0.14,
                  ),
                  iconColor: successFg,
                  textPrimary: textPrimary,
                  secondaryText: secondaryText,
                  onTap: () => context.push('/community/map'),
                ),
                _ShortcutTile(
                  icon: Icons.meeting_room_outlined,
                  title: 'Phòng tự học',
                  subtitle: 'Đặt phòng nhóm',
                  surface: surface,
                  borderColor: borderColor,
                  iconBg: softFill,
                  iconColor: primary,
                  textPrimary: textPrimary,
                  secondaryText: secondaryText,
                  onTap: () => context.push('/community/rooms'),
                ),
                _ShortcutTile(
                  icon: Icons.find_in_page_outlined,
                  title: 'Đồ thất lạc',
                  subtitle: 'Tìm & Trả lại bạn',
                  surface: surface,
                  borderColor: borderColor,
                  iconBg: AppColors.warmSand.withValues(
                    alpha: isDark ? 0.22 : 0.24,
                  ),
                  iconColor: primary,
                  textPrimary: textPrimary,
                  secondaryText: secondaryText,
                  onTap: () => context.push('/community/lost-found'),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Pill Search Bar
            TextField(
              style: TextStyle(fontSize: 13.5, color: textPrimary),
              decoration: InputDecoration(
                hintText: 'Tìm cộng đồng hoặc câu lạc bộ...',
                hintStyle: TextStyle(color: hintText, fontSize: 13),
                filled: true,
                fillColor: softFill,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 19,
                  color: hintText,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(
                    color: primary.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                ),
              ),
              onChanged: (v) => ctrl.load(query: v),
            ),

            const SizedBox(height: 12),

            // Segmented Category Filter Bar
            _CategorySegmentedBar(
              currentCategory: state.category,
              trackColor: softFill,
              activeColor: surface,
              borderColor: borderColor,
              activeText: textPrimary,
              inactiveText: secondaryText,
              isDark: isDark,
              onSelect: (cat) => ctrl.load(category: cat),
            ),

            const SizedBox(height: 16),

            if (state.isLoading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: CircularProgressIndicator(color: primary),
                ),
              )
            else if (state.communities.isEmpty)
              const EmptyStateView(
                icon: Icons.groups_outlined,
                title: 'Chưa có cộng đồng phù hợp',
                subtitle: 'Thử đổi từ khóa hoặc chọn danh mục khác nhé.',
              )
            else
              for (final c in state.communities)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _CommunityCard(
                    community: c,
                    isDark: isDark,
                    surface: surface,
                    softFill: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    textPrimary: textPrimary,
                    secondaryText: secondaryText,
                    onTap: () => context.push('/community/${c.id}'),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color surface;
  final Color borderColor;
  final Color iconBg;
  final Color iconColor;
  final Color textPrimary;
  final Color secondaryText;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.surface,
    required this.borderColor,
    required this.iconBg,
    required this.iconColor,
    required this.textPrimary,
    required this.secondaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: secondaryText,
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

class _CategorySegmentedBar extends StatelessWidget {
  final String currentCategory;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<String> onSelect;

  const _CategorySegmentedBar({
    required this.currentCategory,
    required this.trackColor,
    required this.activeColor,
    required this.borderColor,
    required this.activeText,
    required this.inactiveText,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      ('recommended', 'Dành cho bạn'),
      ('academic', 'Học thuật'),
      ('hobby', 'Sở thích'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        children: items.map((entry) {
          final active = currentCategory == entry.$1;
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
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.28 : 0.07),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  entry.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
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

class _CommunityCard extends StatelessWidget {
  final CommunityEntity community;
  final bool isDark;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color textPrimary;
  final Color secondaryText;
  final VoidCallback onTap;

  const _CommunityCard({
    required this.community,
    required this.isDark,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.textPrimary,
    required this.secondaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final successBg = isDark
        ? AppColors.success.withValues(alpha: 0.22)
        : AppColors.successSurface;
    final successFg = isDark ? const Color(0xFFAEC493) : AppColors.success;

    final (badgeText, badgeBg, badgeColor) =
        switch (community.membershipStatus) {
      'approved' => ('Đã tham gia', successBg, successFg),
      'pending' => (
          'Chờ duyệt',
          primary.withValues(alpha: isDark ? 0.2 : 0.14),
          primary,
        ),
      _ => ('Xét duyệt', softFill, secondaryText),
    };

    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      community.name.isNotEmpty
                          ? community.name[0].toUpperCase()
                          : 'C',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          community.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${community.membersCount} thành viên · ${community.weeklyPostsCount} bài tuần này',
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                community.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}