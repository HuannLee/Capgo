import 'package:equatable/equatable.dart';

class FeedPost extends Equatable {
  final String id;
  final String authorId;
  final String authorName;
  final String authorSubtitle;
  final String content;
  final String topic;
  final List<String> hashtags;
  final List<String> imageUrls;
  final String visibility;
  final int likesCount;
  final int commentsCount;
  final bool isLiked;
  final bool isSaved;
  final DateTime createdAt;

  const FeedPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorSubtitle,
    required this.content,
    required this.topic,
    required this.hashtags,
    required this.imageUrls,
    required this.visibility,
    required this.likesCount,
    required this.commentsCount,
    required this.isLiked,
    required this.isSaved,
    required this.createdAt,
  });

  FeedPost copyWith({
    int? likesCount,
    int? commentsCount,
    bool? isLiked,
    bool? isSaved,
  }) {
    return FeedPost(
      id: id,
      authorId: authorId,
      authorName: authorName,
      authorSubtitle: authorSubtitle,
      content: content,
      topic: topic,
      hashtags: hashtags,
      imageUrls: imageUrls,
      visibility: visibility,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        authorId,
        authorName,
        authorSubtitle,
        content,
        topic,
        hashtags,
        imageUrls,
        visibility,
        likesCount,
        commentsCount,
        isLiked,
        isSaved,
        createdAt,
      ];
}

class PostComment extends Equatable {
  final String id;
  final String postId;
  final String authorId;
  final String authorName;
  final String? parentId;
  final String content;
  final int likesCount;
  final bool isLiked;
  final DateTime createdAt;

  const PostComment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorName,
    this.parentId,
    required this.content,
    required this.likesCount,
    required this.isLiked,
    required this.createdAt,
  });

  PostComment copyWith({int? likesCount, bool? isLiked}) {
    return PostComment(
      id: id,
      postId: postId,
      authorId: authorId,
      authorName: authorName,
      parentId: parentId,
      content: content,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        postId,
        authorId,
        authorName,
        parentId,
        content,
        likesCount,
        isLiked,
        createdAt,
      ];
}

class AppNotification extends Equatable {
  final String id;
  final String type;
  final String title;
  final String body;
  final String? targetRoute;
  final String? targetId;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.targetRoute,
    this.targetId,
    required this.isRead,
    required this.createdAt,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      targetRoute: targetRoute,
      targetId: targetId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        type,
        title,
        body,
        targetRoute,
        targetId,
        isRead,
        createdAt,
      ];
}

class SearchFilter extends Equatable {
  final bool classOnly;
  final bool savedOnly;
  final bool withAttachmentOnly;
  final String contentType; // all | post | document
  final String timeRange; // any | today | week

  const SearchFilter({
    this.classOnly = false,
    this.savedOnly = false,
    this.withAttachmentOnly = false,
    this.contentType = 'all',
    this.timeRange = 'any',
  });

  bool get hasActiveFilters =>
      classOnly ||
      savedOnly ||
      withAttachmentOnly ||
      contentType != 'all' ||
      timeRange != 'any';

  SearchFilter copyWith({
    bool? classOnly,
    bool? savedOnly,
    bool? withAttachmentOnly,
    String? contentType,
    String? timeRange,
  }) {
    return SearchFilter(
      classOnly: classOnly ?? this.classOnly,
      savedOnly: savedOnly ?? this.savedOnly,
      withAttachmentOnly: withAttachmentOnly ?? this.withAttachmentOnly,
      contentType: contentType ?? this.contentType,
      timeRange: timeRange ?? this.timeRange,
    );
  }

  @override
  List<Object?> get props => [
        classOnly,
        savedOnly,
        withAttachmentOnly,
        contentType,
        timeRange,
      ];
}

class SearchResultItem extends Equatable {
  final String id;
  final String type; // post | document | person
  final String title;
  final String subtitle;
  final String targetRoute;
  final bool isSaved;
  final bool hasAttachment;
  final bool isInClass;
  final DateTime createdAt;

  const SearchResultItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.targetRoute,
    required this.isSaved,
    required this.hasAttachment,
    required this.isInClass,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        type,
        title,
        subtitle,
        targetRoute,
        isSaved,
        hasAttachment,
        isInClass,
        createdAt,
      ];
}
