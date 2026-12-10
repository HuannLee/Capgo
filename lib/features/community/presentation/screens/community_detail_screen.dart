import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_entities.dart';
import '../controllers/community_controller.dart';

/// Màn hình 04.02 (Chi tiết cộng đồng) + 04.03/04.03a (Đăng ký xét duyệt) + 04.04/04.04a (Báo cáo vi phạm).
class CommunityDetailScreen extends ConsumerStatefulWidget {
  final String communityId;
  const CommunityDetailScreen({super.key, required this.communityId});

  @override
  ConsumerState<CommunityDetailScreen> createState() =>
      _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends ConsumerState<CommunityDetailScreen> {
  final _postCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(communityControllerProvider.notifier)
          .loadPosts(widget.communityId),
    );
  }

  @override
  void dispose() {
    _postCtrl.dispose();
    super.dispose();
  }

  void _openJoinSheet(CommunityEntity community) {
    final goalCtrl = TextEditingController();
    final expCtrl = TextEditingController();
    var role = 'learner';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgMain,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Đăng ký tham gia ${community.name}',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Cộng đồng xét duyệt để giữ chất lượng thảo luận học thuật.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              const Text(
                'Vai trò mong muốn',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Thành viên học tập'),
                    selected: role == 'learner',
                    onSelected: (_) => setModalState(() => role = 'learner'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Người chia sẻ'),
                    selected: role == 'contributor',
                    onSelected: (_) =>
                        setModalState(() => role = 'contributor'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: goalCtrl,
                decoration: const InputDecoration(
                  labelText: 'Mục tiêu học tập *',
                  hintText: 'Ví dụ: Luyện Figma và học kiến trúc Clean Code',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: expCtrl,
                decoration: const InputDecoration(
                  labelText: 'Kinh nghiệm / Giới thiệu ngắn',
                  hintText: 'Sinh viên năm 3 ngành CNTT...',
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final user = ref.read(authControllerProvider).user;
                  final err = await ref
                      .read(communityControllerProvider.notifier)
                      .joinCommunity(
                        communityId: community.id,
                        userId: user?.id ?? 'local-user',
                        role: role,
                        learningGoal: goalCtrl.text,
                        experience: expCtrl.text,
                      );
                  if (!ctx.mounted) return;
                  if (err != null) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(err),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                    }
                    return;
                  }
                  Navigator.of(ctx).pop();
                  _showConfirmationDialog(
                    title: 'Đã gửi yêu cầu xét duyệt',
                    body:
                        'Quản trị viên ${community.name} sẽ duyệt yêu cầu của bạn trong thời gian sớm nhất.',
                  );
                },
                child: const Text('Gửi đơn đăng ký'),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() {
      goalCtrl.dispose();
      expCtrl.dispose();
    });
  }

  void _openReportSheet(CommunityPostEntity post) {
    final descCtrl = TextEditingController();
    var reason = 'spam';
    var hidePost = true;
    String? evidencePath;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgMain,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Báo cáo nội dung vi phạm',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Spam / Quảng cáo'),
                    selected: reason == 'spam',
                    onSelected: (_) => setModalState(() => reason = 'spam'),
                  ),
                  ChoiceChip(
                    label: const Text('Quấy rối'),
                    selected: reason == 'harassment',
                    onSelected: (_) =>
                        setModalState(() => reason = 'harassment'),
                  ),
                  ChoiceChip(
                    label: const Text('Gian lận học thuật'),
                    selected: reason == 'academic_dishonesty',
                    onSelected: (_) =>
                        setModalState(() => reason = 'academic_dishonesty'),
                  ),
                  ChoiceChip(
                    label: const Text('Khác'),
                    selected: reason == 'other',
                    onSelected: (_) => setModalState(() => reason = 'other'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Mô tả chi tiết lý do báo cáo...',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final img = await ImagePicker()
                      .pickImage(source: ImageSource.gallery);
                  if (img != null) {
                    setModalState(() => evidencePath = img.path);
                  }
                },
                icon: const Icon(Icons.attach_file, size: 18),
                label: Text(
                  evidencePath == null
                      ? 'Thêm ảnh bằng chứng'
                      : 'Đã đính kèm 1 ảnh bằng chứng',
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: hidePost,
                activeColor: AppColors.primary,
                title: const Text(
                  'Ẩn bài viết này khỏi bảng tin của tôi',
                  style: TextStyle(fontSize: 13),
                ),
                onChanged: (v) => setModalState(() => hidePost = v ?? true),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () async {
                  final user = ref.read(authControllerProvider).user;
                  final err = await ref
                      .read(communityControllerProvider.notifier)
                      .reportPost(
                        reporterId: user?.id ?? 'local-user',
                        communityId: widget.communityId,
                        postId: post.id,
                        reason: reason,
                        description: descCtrl.text,
                        evidencePath: evidencePath,
                        hideFromReporter: hidePost,
                      );
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  if (err == null) {
                    _showConfirmationDialog(
                      title: 'Đã ghi nhận báo cáo',
                      body:
                          'Cảm ơn bạn đã góp phần giữ môi trường học tập VKU lành mạnh.',
                    );
                  }
                },
                child: const Text('Gửi báo cáo'),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(descCtrl.dispose);
  }

  void _showConfirmationDialog({required String title, required String body}) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgMain,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: AppColors.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Text(
          body,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(communityControllerProvider);
    final events = ref.watch(campusEventsControllerProvider).events;
    final community = state.communities.firstWhere(
      (c) => c.id == widget.communityId,
      orElse: () => const CommunityEntity(
        id: 'comm',
        name: 'Cộng đồng CapGo',
        category: 'academic',
        description: 'Cộng đồng học tập sinh viên VKU.',
        rules: 'Tôn trọng lẫn nhau và chia sẻ kiến thức chuẩn mực.',
        membersCount: 120,
        weeklyPostsCount: 5,
      ),
    );
    final posts =
        state.postsByCommunity[widget.communityId] ?? const <CommunityPostEntity>[];

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(community.name),
          bottom: const TabBar(
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Bảng tin'),
              Tab(text: 'Hoạt động'),
              Tab(text: 'Giới thiệu'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Bảng tin cộng đồng + Đăng thảo luận + Báo cáo 04.04
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                PaperCard(
                  backgroundColor: AppColors.bgWarm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        community.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${community.membersCount} thành viên · ${community.weeklyPostsCount} bài tuần này',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (community.membershipStatus == 'approved')
                        const Text(
                          'Bạn đã là thành viên chính thức của cộng đồng này.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        )
                      else if (community.membershipStatus == 'pending')
                        const Text(
                          'Yêu cầu tham gia của bạn đang chờ quản trị viên xét duyệt.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        )
                      else
                        ElevatedButton(
                          onPressed: () => _openJoinSheet(community),
                          child: const Text('Đăng ký tham gia cộng đồng'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                PaperCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _postCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Đặt câu hỏi hoặc chia sẻ kinh nghiệm...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Đăng thảo luận',
                        onPressed: () async {
                          final user = ref.read(authControllerProvider).user;
                          final err = await ref
                              .read(communityControllerProvider.notifier)
                              .createPost(
                                communityId: widget.communityId,
                                authorName: user?.fullName ?? 'Nguyễn An',
                                content: _postCtrl.text,
                              );
                          if (!context.mounted) return;
                          if (err != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err)),
                            );
                          } else {
                            _postCtrl.clear();
                          }
                        },
                        icon: const Icon(
                          Icons.send_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (posts.isEmpty)
                  const EmptyStateView(
                    icon: Icons.forum_outlined,
                    title: 'Chưa có bài viết trong cộng đồng',
                    subtitle: 'Hãy là người đầu tiên mở đầu chủ đề thảo luận!',
                  )
                else
                  for (final p in posts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PaperCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (p.isPinned) ...[
                                  const Icon(
                                    Icons.push_pin,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Expanded(
                                  child: Text(
                                    p.authorName,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Báo cáo nội dung',
                                  icon: const Icon(Icons.flag_outlined, size: 18),
                                  onPressed: () => _openReportSheet(p),
                                ),
                              ],
                            ),
                            Text(
                              p.content,
                              style: const TextStyle(fontSize: 13, height: 1.45),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${p.likesCount} hữu ích · ${p.commentsCount} phản hồi',
                              style: const TextStyle(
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

            // Tab 2: Hoạt động sắp tới (liên kết Sự kiện QR)
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final e in events)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PaperCard(
                      onTap: () => context.push('/community/events/${e.id}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.category,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            e.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${e.location} · Còn ${e.remainingSlots} chỗ',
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

            // Tab 3: Giới thiệu & Nội quy cộng đồng
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                PaperCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Giới thiệu',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        community.description,
                        style: const TextStyle(fontSize: 13, height: 1.45),
                      ),
                      const Divider(height: 24),
                      const Text(
                        'Nội quy cộng đồng',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        community.rules,
                        style: const TextStyle(fontSize: 13, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
