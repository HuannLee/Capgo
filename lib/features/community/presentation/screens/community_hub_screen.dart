import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/entities/community_entities.dart';
import '../controllers/community_controller.dart';

/// Màn hình 04.01 - Khám phá cộng đồng & Lối tắt Đời sống học đường (Figma Paper & Coffee).
class CommunityHubScreen extends ConsumerWidget {
  const CommunityHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(communityControllerProvider);
    final ctrl = ref.read(communityControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Cộng đồng & Đời sống')),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => ctrl.load(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Bạn muốn cùng ai học điều mới?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Kết nối CLB học thuật, săn vé sự kiện QR và tiện ích khuôn viên VKU.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            // 4 lối tắt Phân hệ 04 (04.05, 04.09, 04.10, 04.11)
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
                  bgColor: AppColors.bgWarm,
                  onTap: () => context.push('/community/events'),
                ),
                _ShortcutTile(
                  icon: Icons.map_outlined,
                  title: 'Bản đồ VKU',
                  subtitle: 'Tòa nhà & Khu vực',
                  bgColor: AppColors.successSurface,
                  onTap: () => context.push('/community/map'),
                ),
                _ShortcutTile(
                  icon: Icons.meeting_room_outlined,
                  title: 'Phòng tự học',
                  subtitle: 'Đặt phòng nhóm',
                  bgColor: AppColors.bgSoft,
                  onTap: () => context.push('/community/rooms'),
                ),
                _ShortcutTile(
                  icon: Icons.find_in_page_outlined,
                  title: 'Đồ thất lạc',
                  subtitle: 'Tìm & Trả lại bạn',
                  bgColor: AppColors.creamHighlight,
                  onTap: () => context.push('/community/lost-found'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Tìm cộng đồng hoặc câu lạc bộ...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => ctrl.load(query: v),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Dành cho bạn'),
                    selected: state.category == 'recommended',
                    onSelected: (_) => ctrl.load(category: 'recommended'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Học thuật'),
                    selected: state.category == 'academic',
                    onSelected: (_) => ctrl.load(category: 'academic'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Sở thích'),
                    selected: state.category == 'hobby',
                    onSelected: (_) => ctrl.load(category: 'hobby'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (state.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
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
  final Color bgColor;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      backgroundColor: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.bgWhite.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AppColors.primary),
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
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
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
        ],
      ),
    );
  }
}

class _CommunityCard extends StatelessWidget {
  final CommunityEntity community;
  final VoidCallback onTap;

  const _CommunityCard({required this.community, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (badgeText, badgeBg, badgeColor) = switch (community.membershipStatus) {
      'approved' => ('Đã tham gia', AppColors.successSurface, AppColors.success),
      'pending' => ('Chờ duyệt', AppColors.bgWarm, AppColors.primary),
      _ => ('Xét duyệt', AppColors.bgSoft, AppColors.textSecondary),
    };

    return PaperCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.bgWarm,
                child: Text(
                  community.name.isNotEmpty ? community.name[0] : 'C',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      community.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${community.membersCount} thành viên · ${community.weeklyPostsCount} bài tuần này',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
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
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }
}
