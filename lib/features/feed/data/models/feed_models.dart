import 'dart:convert';

import '../../domain/entities/feed_entities.dart';

class FeedPostModel extends FeedPost {
  const FeedPostModel({
    required super.id,
    required super.authorId,
    required super.authorName,
    required super.authorSubtitle,
    required super.content,
    required super.topic,
    required super.hashtags,
    required super.imageUrls,
    required super.visibility,
    required super.likesCount,
    required super.commentsCount,
    required super.isLiked,
    required super.isSaved,
    required super.createdAt,
  });

  factory FeedPostModel.fromLocalMap(Map<String, dynamic> map) {
    final topic = (map['topic'] as String?) ?? 'Chia sẻ học tập';
    final hashtagsRaw = (map['hashtags_json'] as String?) ?? '[]';
    final imagesRaw = (map['image_urls_json'] as String?) ?? '[]';

    return FeedPostModel(
      id: map['id'] as String,
      authorId: (map['author_id'] as String?) ?? '',
      authorName: (map['author_name'] as String?) ?? 'Sinh viên CapGo',
      authorSubtitle: _buildSubtitle(
        topic: topic,
        visibility: (map['visibility'] as String?) ?? 'class',
      ),
      content: (map['content'] as String?) ?? '',
      topic: topic,
      hashtags: (jsonDecode(hashtagsRaw) as List).map((e) => '$e').toList(),
      imageUrls: (jsonDecode(imagesRaw) as List).map((e) => '$e').toList(),
      visibility: (map['visibility'] as String?) ?? 'class',
      likesCount: (map['likes_count'] as int?) ?? 0,
      commentsCount: (map['comments_count'] as int?) ?? 0,
      isLiked: ((map['is_liked'] as int?) ?? 0) == 1,
      isSaved: ((map['is_saved'] as int?) ?? 0) == 1,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  factory FeedPostModel.fromSupabaseJson(
    Map<String, dynamic> json, {
    String? authorName,
    String? currentUserId,
    Set<String>? savedPostIds,
  }) {
    final topic = (json['topic'] as String?) ?? 'Chia sẻ học tập';
    final visibility = (json['visibility'] as String?) ?? 'class';
    final profile = json['profiles'] as Map<String, dynamic>?;
    final resolvedAuthor =
        authorName ?? (profile?['full_name'] as String?) ?? 'Sinh viên CapGo';
    final authorClass = profile?['class_name'] as String?;

    final rawLikes = json['post_likes'] as List<dynamic>?;
    final likesCount = rawLikes != null
        ? rawLikes.length
        : (json['likes_count'] as int?) ?? 0;
    final isLiked = rawLikes != null &&
        currentUserId != null &&
        rawLikes.any(
          (e) => e is Map && e['user_id'] == currentUserId,
        );

    final rawComments = json['post_comments'] as List<dynamic>?;
    final commentsCount = rawComments != null
        ? rawComments.length
        : (json['comments_count'] as int?) ?? 0;

    final postId = json['id'] as String;

    return FeedPostModel(
      id: postId,
      authorId: (json['author_id'] as String?) ?? '',
      authorName: resolvedAuthor,
      authorSubtitle: _buildSubtitle(
        topic: topic,
        visibility: visibility,
        authorClass: authorClass,
      ),
      content: (json['content'] as String?) ?? '',
      topic: topic,
      hashtags: ((json['hashtags'] as List?) ?? const [])
          .map((e) => '$e')
          .toList(),
      imageUrls: ((json['image_urls'] as List?) ?? const [])
          .map((e) => '$e')
          .toList(),
      visibility: visibility,
      likesCount: likesCount,
      commentsCount: commentsCount,
      isLiked: isLiked,
      isSaved: savedPostIds?.contains(postId) ?? false,
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toLocalMap() {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return {
      'id': id,
      'author_id': authorId,
      'author_name': authorName,
      'content': content,
      'topic': topic,
      'visibility': visibility,
      'hashtags_json': jsonEncode(hashtags),
      'image_urls_json': jsonEncode(imageUrls),
      'likes_count': likesCount,
      'comments_count': commentsCount,
      'is_liked': isLiked ? 1 : 0,
      'is_saved': isSaved ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': nowIso,
    };
  }

  Map<String, dynamic> toSupabasePayload() {
    return {
      'id': id,
      'author_id': authorId,
      'content': content,
      'topic': topic,
      'hashtags': hashtags,
      'image_urls': imageUrls,
      'visibility': visibility,
      'likes_count': likesCount,
      'comments_count': commentsCount,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  static String _buildSubtitle({
    required String topic,
    required String visibility,
    String? authorClass,
  }) {
    if (visibility == 'group') return topic;
    if (visibility == 'class') {
      return (authorClass != null && authorClass.trim().isNotEmpty)
          ? 'Lớp $authorClass'
          : 'Cùng lớp';
    }
    if (visibility == 'friends') return 'Bạn bè';
    if (visibility == 'public') return 'Toàn trường VKU';
    return topic;
  }
}

class PostCommentModel extends PostComment {
  const PostCommentModel({
    required super.id,
    required super.postId,
    required super.authorId,
    required super.authorName,
    super.parentId,
    required super.content,
    required super.likesCount,
    required super.isLiked,
    required super.createdAt,
  });

  factory PostCommentModel.fromLocalMap(Map<String, dynamic> map) {
    return PostCommentModel(
      id: map['id'] as String,
      postId: map['post_id'] as String,
      authorId: (map['author_id'] as String?) ?? '',
      authorName: (map['author_name'] as String?) ?? 'Sinh viên CapGo',
      parentId: map['parent_id'] as String?,
      content: (map['content'] as String?) ?? '',
      likesCount: (map['likes_count'] as int?) ?? 0,
      isLiked: ((map['is_liked'] as int?) ?? 0) == 1,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  factory PostCommentModel.fromSupabaseJson(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;
    return PostCommentModel(
      id: json['id'] as String,
      postId: (json['post_id'] as String?) ?? '',
      authorId: (json['author_id'] as String?) ?? '',
      authorName: (profile?['full_name'] as String?) ?? 'Sinh viên CapGo',
      parentId: json['parent_id'] as String?,
      content: (json['content'] as String?) ?? '',
      likesCount: (json['likes_count'] as int?) ?? 0,
      isLiked: false,
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '')
              ?.toLocal() ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toLocalMap() {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return {
      'id': id,
      'post_id': postId,
      'author_id': authorId,
      'author_name': authorName,
      'parent_id': parentId,
      'content': content,
      'likes_count': likesCount,
      'is_liked': isLiked ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': nowIso,
    };
  }

  Map<String, dynamic> toSupabasePayload() {
    return {
      'id': id,
      'post_id': postId,
      'author_id': authorId,
      'parent_id': parentId,
      'content': content,
      'likes_count': likesCount,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}

class AppNotificationModel extends AppNotification {
  const AppNotificationModel({
    required super.id,
    required super.type,
    required super.title,
    required super.body,
    super.targetRoute,
    super.targetId,
    required super.isRead,
    required super.createdAt,
  });

  factory AppNotificationModel.fromLocalMap(Map<String, dynamic> map) {
    return AppNotificationModel(
      id: map['id'] as String,
      type: (map['type'] as String?) ?? 'system',
      title: (map['title'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      targetRoute: map['target_route'] as String?,
      targetId: map['target_id'] as String?,
      isRead: ((map['is_read'] as int?) ?? 0) == 1,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  factory AppNotificationModel.fromSupabaseJson(Map<String, dynamic> json) {
    return AppNotificationModel(
      id: json['id'] as String,
      type: (json['type'] as String?) ?? 'system',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      targetRoute: json['target_route'] as String?,
      targetId: json['target_id'] as String?,
      isRead: (json['is_read'] as bool?) ?? false,
      createdAt:
          DateTime.tryParse((json['created_at'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  Map<String, dynamic> toLocalMap(String userId) {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return {
      'id': id,
      'user_id': userId,
      'type': type,
      'title': title,
      'body': body,
      'target_route': targetRoute,
      'target_id': targetId,
      'is_read': isRead ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': nowIso,
    };
  }
}
