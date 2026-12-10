import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/feed_entities.dart';
import '../controllers/feed_controller.dart';

/// Màn hình 02.03 - Bình luận bài viết (hỗ trợ trả lời lồng nhau & thả tim).
class CommentsScreen extends ConsumerStatefulWidget {
  final String postId;
  const CommentsScreen({super.key, required this.postId});

  @override
  ConsumerState<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends ConsumerState<CommentsScreen> {
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final posts = ref.watch(feedControllerProvider).posts;
    FeedPost? post;
    for (final p in posts) {
      if (p.id == widget.postId) {
        post = p;
        break;
      }
    }
    final state = ref.watch(commentsControllerProvider(widget.postId));
    final topLevel =
        state.comments.where((c) => c.parentId == null).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Bình luận')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (post != null) ...[
                  PaperCard(
                    backgroundColor: AppColors.bgSoft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.authorName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          post.authorSubtitle,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(post.content, style: const TextStyle(fontSize: 13)),
                        const SizedBox(height: 8),
                        Text(
                          '${post.likesCount} lượt thích · ${state.comments.length} bình luận',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (state.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (state.comments.isEmpty)
                  const EmptyStateView(
                    icon: Icons.chat_bubble_outline,
                    title: 'Chưa có bình luận',
                    subtitle: 'Hãy để lại góp ý đầu tiên cho bài viết này.',
                  )
                else
                  for (final root in topLevel) ...[
                    _CommentTile(
                      comment: root,
                      onReply: () => ref
                          .read(commentsControllerProvider(widget.postId)
                              .notifier)
                          .setReplyTarget(root.id, root.authorName),
                      onLike: () => ref
                          .read(commentsControllerProvider(widget.postId)
                              .notifier)
                          .toggleLikeComment(root.id),
                    ),
                    // Replies lồng nhau
                    for (final reply in state.comments
                        .where((c) => c.parentId == root.id))
                      Padding(
                        padding: const EdgeInsets.only(left: 28),
                        child: _CommentTile(
                          comment: reply,
                          onReply: () => ref
                              .read(commentsControllerProvider(widget.postId)
                                  .notifier)
                              .setReplyTarget(root.id, reply.authorName),
                          onLike: () => ref
                              .read(commentsControllerProvider(widget.postId)
                                  .notifier)
                              .toggleLikeComment(reply.id),
                        ),
                      ),
                  ],
              ],
            ),
          ),
          if (state.replyToAuthorName != null)
            Container(
              color: AppColors.bgWarm,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Đang trả lời ${state.replyToAuthorName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => ref
                        .read(
                            commentsControllerProvider(widget.postId).notifier)
                        .setReplyTarget(null, null),
                    child: const Icon(Icons.close, size: 16),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.bgWhite,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        hintText: 'Viết bình luận...',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded,
                        color: AppColors.primary),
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
  final VoidCallback onReply;
  final VoidCallback onLike;

  const _CommentTile({
    required this.comment,
    required this.onReply,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context) {
    final diff = DateTime.now().difference(comment.createdAt);
    final timeStr =
        diff.inMinutes < 1 ? 'Vừa xong' : '${diff.inMinutes} phút';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: AppColors.bgWarm,
            child: Text(
              comment.authorName.isNotEmpty
                  ? comment.authorName[0].toUpperCase()
                  : 'A',
              style: const TextStyle(
                fontSize: 11,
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
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.bgSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        comment.authorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(comment.content,
                          style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    GestureDetector(
                      onTap: onLike,
                      child: Text(
                        comment.isLiked ? 'Đã thích' : 'Thích',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: comment.isLiked
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const Text(' · ',
                        style: TextStyle(color: AppColors.textSecondary)),
                    GestureDetector(
                      onTap: onReply,
                      child: const Text(
                        'Trả lời',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      ' · $timeStr',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textHint,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '♥ ${comment.likesCount}',
                      style: TextStyle(
                        fontSize: 11,
                        color: comment.isLiked
                            ? AppColors.danger
                            : AppColors.textSecondary,
                      ),
                    ),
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
