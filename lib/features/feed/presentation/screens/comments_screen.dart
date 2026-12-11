import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';
import '../../domain/entities/feed_entities.dart';
import '../controllers/feed_controller.dart';

/// Màn hình Bình luận bài viết (Paper & Coffee hiện đại: bài viết full-width, bình luận phân cấp).
class CommentsScreen extends ConsumerStatefulWidget {
  final String postId;
  const CommentsScreen({super.key, required this.postId});

  @override
  ConsumerState<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends ConsumerState<CommentsScreen> {
  final _commentController = TextEditingController();
  final _inputFocusNode = FocusNode();
  String _sortMode = 'newest'; // newest | popular

  @override
  void dispose() {
    _commentController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    final user = ref.read(authControllerProvider).user;
    final ok = await ref
        .read(commentsControllerProvider(widget.postId).notifier)
        .addComment(
          authorId: user?.id ?? '',
          authorName: user?.fullName ?? 'Nguyễn An',
          content: text,
        );
    if (ok && mounted) {
      _commentController.clear();
      _inputFocusNode.unfocus();
    }
  }

  void _focusReply(String parentId, String authorName) {
    ref
        .read(commentsControllerProvider(widget.postId).notifier)
        .setReplyTarget(parentId, authorName);
    _inputFocusNode.requestFocus();
  }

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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final softBubble =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF5EFE7);
    final threadColor =
        isDark ? AppColors.darkBorder : const Color(0xFFE4D8C8);

    final user = ref.watch(authControllerProvider).user;
    final currentAvatarUrl =
        ref.watch(profileControllerProvider).bundle?.profile.avatarUrl ??
            user?.avatarUrl;

    final posts = ref.watch(feedControllerProvider).posts;
    FeedPost? post;
    for (final p in posts) {
      if (p.id == widget.postId) {
        post = p;
        break;
      }
    }

    final state = ref.watch(commentsControllerProvider(widget.postId));
    final topLevel = state.comments.where((c) => c.parentId == null).toList();
    if (_sortMode == 'popular') {
      topLevel.sort((a, b) => b.likesCount.compareTo(a.likesCount));
    } else {
      topLevel.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Bình luận',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (post != null)
            Builder(
              builder: (_) {
                final currentPost = post!;
                return PopupMenuButton<String>(
                  icon: Icon(Icons.more_horiz_rounded, color: secondaryText),
                  onSelected: (value) async {
                    if (value == 'save') {
                      final wasSaved = currentPost.isSaved;
                      await ref
                          .read(feedControllerProvider.notifier)
                          .toggleSave(currentPost.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            wasSaved
                                ? 'Đã bỏ khỏi danh sách lưu'
                                : 'Đã lưu bài viết',
                          ),
                        ),
                      );
                    } else if (value == 'report') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Đã ghi nhận báo cáo để quản trị viên xem xét.',
                          ),
                        ),
                      );
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'save',
                      child: Text(
                        currentPost.isSaved
                            ? 'Bỏ lưu bài viết'
                            : 'Lưu bài viết',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'report',
                      child: Text('Báo cáo nội dung'),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              color: primary,
              onRefresh: () => ref
                  .read(commentsControllerProvider(widget.postId).notifier)
                  .load(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  if (post != null) ...[
                    Container(
                      color: surface,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              LiveUserAvatar(
                                userId: post.authorId,
                                fallbackName: post.authorName,
                                radius: 20,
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
                                        fontSize: 15,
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
                                          message:
                                              _visibilityMeta(post.visibility)
                                                  .$2,
                                          child: Icon(
                                            _visibilityMeta(post.visibility).$1,
                                            size: 13.5,
                                            color: secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (post.content.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              post.content,
                              style:
                                  const TextStyle(fontSize: 15, height: 1.5),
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
                              child: capGoImage(
                                post.imageUrls.first,
                                height: 210,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorWidget: const SizedBox.shrink(),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              InkWell(
                                onTap: () => ref
                                    .read(feedControllerProvider.notifier)
                                    .toggleLike(post!.id),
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
                                onTap: () => _inputFocusNode.requestFocus(),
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
                                        '${state.comments.length}',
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
                                onTap: () => ref
                                    .read(feedControllerProvider.notifier)
                                    .toggleSave(post!.id),
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    post.isSaved
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    size: 20,
                                    color: post.isSaved
                                        ? primary
                                        : secondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, thickness: 1, color: borderColor),
                  ],

                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: Row(
                      children: [
                        Text(
                          'Bình luận (${state.comments.length})',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        PopupMenuButton<String>(
                          onSelected: (v) => setState(() => _sortMode = v),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'newest',
                              child: Text('Mới nhất'),
                            ),
                            PopupMenuItem(
                              value: 'popular',
                              child: Text('Phổ biến'),
                            ),
                          ],
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _sortMode == 'popular'
                                    ? 'Phổ biến'
                                    : 'Mới nhất',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: secondaryText,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 17,
                                color: secondaryText,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (state.isLoading && state.comments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.comments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: EmptyStateView(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'Chưa có bình luận',
                        subtitle: 'Hãy để lại góp ý đầu tiên cho bài viết này.',
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                      child: Column(
                        children: [
                          for (final root in topLevel) ...[
                            Builder(
                              builder: (_) {
                                final replies = state.comments
                                    .where((c) => c.parentId == root.id)
                                    .toList();
                                return Column(
                                  children: [
                                    _CommentTile(
                                      comment: root,
                                      bubbleColor: softBubble,
                                      secondaryText: secondaryText,
                                      hasChildConnector: replies.isNotEmpty,
                                      threadColor: threadColor,
                                      onReply: () => _focusReply(
                                        root.id,
                                        root.authorName,
                                      ),
                                      onLike: () => ref
                                          .read(
                                            commentsControllerProvider(
                                                    widget.postId)
                                                .notifier,
                                          )
                                          .toggleLikeComment(root.id),
                                    ),
                                    for (var i = 0; i < replies.length; i++)
                                      _ThreadedReplyRow(
                                        comment: replies[i],
                                        isLast: i == replies.length - 1,
                                        bubbleColor: softBubble,
                                        secondaryText: secondaryText,
                                        threadColor: threadColor,
                                        onReply: () => _focusReply(
                                          root.id,
                                          replies[i].authorName,
                                        ),
                                        onLike: () => ref
                                            .read(
                                              commentsControllerProvider(
                                                      widget.postId)
                                                  .notifier,
                                            )
                                            .toggleLikeComment(replies[i].id),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          if (state.replyToAuthorName != null)
            Container(
              color: isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Đang trả lời ${state.replyToAuthorName}',
                      style: TextStyle(
                        fontSize: 12,
                        color: primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => ref
                        .read(commentsControllerProvider(widget.postId).notifier)
                        .setReplyTarget(null, null),
                    child: Icon(Icons.close_rounded,
                        size: 17, color: secondaryText),
                  ),
                ],
              ),
            ),

          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: surface,
                border: Border(top: BorderSide(color: borderColor, width: 0.8)),
              ),
              child: Row(
                children: [
                  UserAvatar(
                    avatarUrl: currentAvatarUrl,
                    fallbackName: user?.fullName ?? 'CapGo',
                    radius: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      focusNode: _inputFocusNode,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Viết bình luận...',
                        filled: true,
                        fillColor: softBubble,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(color: primary, width: 1),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: primary,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _send,
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(
                          Icons.send_rounded,
                          size: 18,
                          color: isDark ? AppColors.darkBgMain : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final PostComment comment;
  final Color bubbleColor;
  final Color secondaryText;
  final bool hasChildConnector;
  final Color threadColor;
  final double avatarRadius;
  final VoidCallback onReply;
  final VoidCallback onLike;

  const _CommentTile({
    required this.comment,
    required this.bubbleColor,
    required this.secondaryText,
    required this.hasChildConnector,
    required this.threadColor,
    this.avatarRadius = 16,
    required this.onReply,
    required this.onLike,
  });

  String _compactTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút';
    if (diff.inHours < 24) return '${diff.inHours} giờ';
    return '${diff.inDays} ngày';
  }

  @override
  Widget build(BuildContext context) {
    final likedColor = const Color(0xFFD9534F);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                LiveUserAvatar(
                  userId: comment.authorId,
                  fallbackName: comment.authorName,
                  radius: avatarRadius,
                  fontSize: avatarRadius * 0.7,
                ),
                if (hasChildConnector)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.only(top: 4),
                      color: threadColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: bubbleColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                comment.authorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _compactTime(comment.createdAt),
                              style: TextStyle(
                                fontSize: 11,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          comment.content,
                          style: const TextStyle(fontSize: 13.5, height: 1.42),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: onLike,
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 2,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  comment.isLiked
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 16,
                                  color: comment.isLiked
                                      ? likedColor
                                      : secondaryText,
                                ),
                                if (comment.likesCount > 0) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    '${comment.likesCount}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: comment.isLiked
                                          ? likedColor
                                          : secondaryText,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        InkWell(
                          onTap: onReply,
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 2,
                            ),
                            child: Text(
                              'Trả lời',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: secondaryText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThreadedReplyRow extends StatelessWidget {
  final PostComment comment;
  final bool isLast;
  final Color bubbleColor;
  final Color secondaryText;
  final Color threadColor;
  final VoidCallback onReply;
  final VoidCallback onLike;

  const _ThreadedReplyRow({
    required this.comment,
    required this.isLast,
    required this.bubbleColor,
    required this.secondaryText,
    required this.threadColor,
    required this.onReply,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: CustomPaint(
              painter: _ThreadCurvePainter(
                color: threadColor,
                continueDown: !isLast,
              ),
            ),
          ),
          Expanded(
            child: _CommentTile(
              comment: comment,
              bubbleColor: bubbleColor,
              secondaryText: secondaryText,
              hasChildConnector: false,
              threadColor: threadColor,
              avatarRadius: 13,
              onReply: onReply,
              onLike: onLike,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreadCurvePainter extends CustomPainter {
  final Color color;
  final bool continueDown;

  const _ThreadCurvePainter({
    required this.color,
    required this.continueDown,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const lineX = 16.0;
    const branchY = 14.0;
    const cornerRadius = 10.0;

    final path = Path()
      ..moveTo(lineX, 0)
      ..lineTo(lineX, branchY - cornerRadius)
      ..quadraticBezierTo(
        lineX,
        branchY,
        lineX + cornerRadius,
        branchY,
      )
      ..lineTo(size.width - 4, branchY);

    canvas.drawPath(path, paint);

    if (continueDown) {
      canvas.drawLine(
        const Offset(lineX, branchY - cornerRadius),
        Offset(lineX, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ThreadCurvePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.continueDown != continueDown;
}
