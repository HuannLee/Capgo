import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

/// Màn hình 02.01 - Bảng tin trang chủ (khớp Figma Paper & Coffee).
class HomeFeedScreen extends ConsumerStatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  ConsumerState<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends ConsumerState<HomeFeedScreen> {
  int _selectedFilter = 0;
  final _filters = const ['Tất cả', 'Bạn bè', 'Nhóm'];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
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
            tooltip: 'Tìm kiếm',
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/community'),
          ),
          IconButton(
            tooltip: 'Thông báo',
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('5 thông báo mới từ lớp CNTT 24A')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Chào buổi sáng, $firstName',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Một ngày mới, thêm một bước tiến.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          PaperCard(
            onTap: () => context.push('/testing-states'),
            child: const Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.bgWarm,
                  child: Icon(Icons.edit_outlined, color: AppColors.primary),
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
                  onTap: () => context.go('/chat'),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nhóm UI/UX',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      SizedBox(height: 4),
                      Text('5 thành viên · 2 tin mới',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textSecondary)),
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
                      Text('Hẹn ở thư viện',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      SizedBox(height: 4),
                      Text('14:00 · Tầng 2',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(_filters.length, (i) {
              final active = i == _selectedFilter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(_filters[i]),
                  selected: active,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: active ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _selectedFilter = i),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          const PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.bgWarm,
                      child: Text('MA',
                          style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12)),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Minh Anh',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          Text('20 phút trước · Nhóm UI/UX',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Icon(Icons.more_horiz, color: AppColors.textSecondary),
                  ],
                ),
                SizedBox(height: 12),
                Text(
                  'Một góc học tập, một chút bình yên.\nMình vừa hoàn thành prototype đầu tiên.\nCảm giác thật thích khi mọi thứ dần rõ hơn!',
                  style: TextStyle(fontSize: 14, height: 1.45),
                ),
                SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.favorite, size: 18, color: AppColors.danger),
                    SizedBox(width: 4),
                    Text('24', style: TextStyle(fontSize: 12)),
                    SizedBox(width: 16),
                    Icon(Icons.chat_bubble_outline,
                        size: 17, color: AppColors.textSecondary),
                    SizedBox(width: 4),
                    Text('6 bình luận',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
