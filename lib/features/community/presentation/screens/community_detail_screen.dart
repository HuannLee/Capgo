import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_entities.dart';
import '../controllers/community_controller.dart';

/// Chi tiết cộng đồng, Đăng ký xét duyệt & Báo cáo vi phạm.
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _JoinCommunitySheet(
        community: community,
        onSubmitted: () {
          if (!mounted) return;
          _showConfirmationDialog(
            title: 'Đã gửi yêu cầu xét duyệt',
            body:
                'Quản trị viên ${community.name} sẽ duyệt yêu cầu của bạn trong thời gian sớm nhất.',
          );
        },
      ),
    );
  }

  void _openReportSheet(CommunityPostEntity post) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReportPostSheet(
        communityId: widget.communityId,
        post: post,
        onSubmitted: () {
          if (!mounted) return;
          _showConfirmationDialog(
            title: 'Đã ghi nhận báo cáo',
            body:
                'Cảm ơn bạn đã góp phần giữ môi trường học tập VKU lành mạnh.',
          );
        },
      ),
    );
  }

  void _showConfirmationDialog({required String title, required String body}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final successColor = isDark ? const Color(0xFFAEC493) : AppColors.success;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        title: Row(
          children: [
            Icon(Icons.check_circle_outline_rounded, color: successColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          body,
          style: TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: secondaryText,
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: primaryOnFill,
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Đã hiểu',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final successColor = isDark ? const Color(0xFFAEC493) : AppColors.success;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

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
    final posts = state.postsByCommunity[widget.communityId] ??
        const <CommunityPostEntity>[];

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: canvas,
        appBar: AppBar(
          backgroundColor: canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            community.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: textPrimary,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(46),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: borderColor, width: 0.8),
                ),
              ),
              child: TabBar(
                labelColor: primary,
                unselectedLabelColor: secondaryText,
                indicatorColor: primary,
                indicatorWeight: 2.5,
                dividerColor: Colors.transparent,
                labelStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(text: 'Bảng tin'),
                  Tab(text: 'Hoạt động'),
                  Tab(text: 'Giới thiệu'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Bảng tin cộng đồng + Đăng thảo luận + Báo cáo
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                // Community Banner Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: warmFill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        community.name,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${community.membersCount} thành viên · ${community.weeklyPostsCount} bài tuần này',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: secondaryText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (community.membershipStatus == 'approved')
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(
                              alpha: isDark ? 0.2 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                size: 16,
                                color: successColor,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Bạn đã là thành viên chính thức của cộng đồng này.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: successColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (community.membershipStatus == 'pending')
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: primary.withValues(
                              alpha: isDark ? 0.2 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.hourglass_top_rounded,
                                size: 16,
                                color: primary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Yêu cầu tham gia của bạn đang chờ quản trị viên xét duyệt.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => _openJoinSheet(community),
                            style: FilledButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: primaryOnFill,
                              minimumSize: const Size(double.infinity, 44),
                              shape: const StadiumBorder(),
                            ),
                            child: const Text(
                              'Đăng ký tham gia cộng đồng',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Quick Post Composer
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _postCtrl,
                          style: TextStyle(fontSize: 13.5, color: textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Đặt câu hỏi hoặc chia sẻ kinh nghiệm...',
                            hintStyle: TextStyle(color: hintText, fontSize: 13),
                            filled: true,
                            fillColor: softFill,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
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
                        ),
                      ),
                      const SizedBox(width: 8),
                      Tooltip(
                        message: 'Đăng thảo luận',
                        child: Material(
                          color: primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () async {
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
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Icon(
                                Icons.send_rounded,
                                size: 18,
                                color: primaryOnFill,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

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
                      child: Container(
                        padding: const EdgeInsets.all(14),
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
                                if (p.isPinned) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: primary.withValues(
                                        alpha: isDark ? 0.2 : 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.push_pin_rounded,
                                          size: 12,
                                          color: primary,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          'Ghim',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Expanded(
                                  child: Text(
                                    p.authorName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: textPrimary,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Báo cáo nội dung',
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    Icons.flag_outlined,
                                    size: 18,
                                    color: secondaryText,
                                  ),
                                  onPressed: () => _openReportSheet(p),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              p.content,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.48,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${p.likesCount} hữu ích · ${p.commentsCount} phản hồi',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryText,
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
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                if (events.isEmpty)
                  const EmptyStateView(
                    icon: Icons.event_outlined,
                    title: 'Chưa có hoạt động sắp tới',
                    subtitle: 'Các sự kiện và workshop mới sẽ hiển thị tại đây.',
                  )
                else
                  for (final e in events)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: borderColor),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => context.push('/community/events/${e.id}'),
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
                                    e.category,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  e.title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${e.location} · Còn ${e.remainingSlots} chỗ',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),

            // Tab 3: Giới thiệu & Nội quy cộng đồng
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Giới thiệu',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        community.description,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: secondaryText,
                        ),
                      ),
                      Divider(height: 28, thickness: 1, color: dividerColor),
                      Text(
                        'Nội quy cộng đồng',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        community.rules,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: secondaryText,
                        ),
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

class _JoinCommunitySheet extends ConsumerStatefulWidget {
  final CommunityEntity community;
  final VoidCallback onSubmitted;

  const _JoinCommunitySheet({
    required this.community,
    required this.onSubmitted,
  });

  @override
  ConsumerState<_JoinCommunitySheet> createState() =>
      _JoinCommunitySheetState();
}

class _JoinCommunitySheetState extends ConsumerState<_JoinCommunitySheet> {
  final _goalCtrl = TextEditingController();
  final _expCtrl = TextEditingController();
  String _role = 'learner';

  @override
  void dispose() {
    _goalCtrl.dispose();
    _expCtrl.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    required String hintText,
    required Color fillColor,
    required Color borderColor,
    required Color primary,
    required Color secondaryText,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      labelStyle: TextStyle(fontSize: 13, color: secondaryText),
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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

    const roles = [
      ('learner', 'Thành viên học tập'),
      ('contributor', 'Người chia sẻ'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Đăng ký tham gia ${widget.community.name}',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Cộng đồng xét duyệt để giữ chất lượng thảo luận học thuật.',
                  style: TextStyle(fontSize: 12.5, color: secondaryText),
                ),
                const SizedBox(height: 14),
                Text(
                  'Vai trò mong muốn',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: secondaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor, width: 0.8),
                  ),
                  child: Row(
                    children: roles.map((entry) {
                      final active = _role == entry.$1;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _role = entry.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? surface : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: active
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: isDark ? 0.28 : 0.07,
                                        ),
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
                                fontWeight:
                                    active ? FontWeight.w700 : FontWeight.w600,
                                color: active ? textPrimary : secondaryText,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _goalCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Mục tiêu học tập *',
                    hintText: 'Ví dụ: Luyện Figma và học kiến trúc Clean Code',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _expCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Kinh nghiệm / Giới thiệu ngắn',
                    hintText: 'Sinh viên năm 3 ngành CNTT...',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final user = ref.read(authControllerProvider).user;
                      final err = await ref
                          .read(communityControllerProvider.notifier)
                          .joinCommunity(
                            communityId: widget.community.id,
                            userId: user?.id ?? 'local-user',
                            role: _role,
                            learningGoal: _goalCtrl.text,
                            experience: _expCtrl.text,
                          );
                      if (!context.mounted) return;
                      if (err != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(err),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                        return;
                      }
                      Navigator.of(context).pop();
                      widget.onSubmitted();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: primaryOnFill,
                      minimumSize: const Size(double.infinity, 48),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Gửi đơn đăng ký',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportPostSheet extends ConsumerStatefulWidget {
  final String communityId;
  final CommunityPostEntity post;
  final VoidCallback onSubmitted;

  const _ReportPostSheet({
    required this.communityId,
    required this.post,
    required this.onSubmitted,
  });

  @override
  ConsumerState<_ReportPostSheet> createState() => _ReportPostSheetState();
}

class _ReportPostSheetState extends ConsumerState<_ReportPostSheet> {
  final _descCtrl = TextEditingController();
  String _reason = 'spam';
  bool _hidePost = true;
  String? _evidencePath;

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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

    const reasons = [
      ('spam', 'Spam / Quảng cáo'),
      ('harassment', 'Quấy rối'),
      ('academic_dishonesty', 'Gian lận học thuật'),
      ('other', 'Khác'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Báo cáo nội dung vi phạm',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: reasons.map((entry) {
                    final active = _reason == entry.$1;
                    return GestureDetector(
                      onTap: () => setState(() => _reason = entry.$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: active ? primary : softFill,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: active ? primary : borderColor,
                            width: 0.9,
                          ),
                        ),
                        child: Text(
                          entry.$2,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w600,
                            color: active ? primaryOnFill : secondaryText,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descCtrl,
                  maxLines: 2,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Mô tả chi tiết lý do báo cáo...',
                    hintStyle: TextStyle(fontSize: 13, color: secondaryText),
                    filled: true,
                    fillColor: softFill,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final img = await ImagePicker()
                          .pickImage(source: ImageSource.gallery);
                      if (img != null) {
                        setState(() => _evidencePath = img.path);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(color: borderColor),
                      minimumSize: const Size(double.infinity, 42),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.attach_file_rounded, size: 18),
                    label: Text(
                      _evidencePath == null
                          ? 'Thêm ảnh bằng chứng'
                          : 'Đã đính kèm 1 ảnh bằng chứng',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Material(
                  color: Colors.transparent,
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _hidePost,
                    activeColor: primary,
                    title: Text(
                      'Ẩn bài viết này khỏi bảng tin của tôi',
                      style: TextStyle(fontSize: 13, color: textPrimary),
                    ),
                    onChanged: (v) => setState(() => _hidePost = v ?? true),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final user = ref.read(authControllerProvider).user;
                      final err = await ref
                          .read(communityControllerProvider.notifier)
                          .reportPost(
                            reporterId: user?.id ?? 'local-user',
                            communityId: widget.communityId,
                            postId: widget.post.id,
                            reason: _reason,
                            description: _descCtrl.text,
                            evidencePath: _evidencePath,
                            hideFromReporter: _hidePost,
                          );
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      if (err == null) {
                        widget.onSubmitted();
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: primaryOnFill,
                      minimumSize: const Size(double.infinity, 48),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Gửi báo cáo',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}