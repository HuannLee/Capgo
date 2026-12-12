import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/env_config.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/services/media_storage_service.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../auth/data/datasources/auth_local_datasource.dart';
import '../../domain/entities/feed_entities.dart';
import '../../domain/repositories/feed_repository.dart';
import '../datasources/feed_local_datasource.dart';
import '../datasources/feed_remote_datasource.dart';
import '../models/feed_models.dart';

class FeedRepositoryImpl implements FeedRepository {
  static const _demoEmail = 'demo@vku.udn.vn';
  static const _demoId = '00000000-0000-4000-8000-000000000001';

  final FeedLocalDataSource _local;
  final FeedRemoteDataSource _remote;
  final NetworkInfo _networkInfo;
  final SyncEngine _syncEngine;
  final MediaStorageService? _mediaStorage;
  final Uuid _uuid = const Uuid();

  FeedRepositoryImpl({
    required FeedLocalDataSource local,
    required FeedRemoteDataSource remote,
    required NetworkInfo networkInfo,
    required SyncEngine syncEngine,
    MediaStorageService? mediaStorage,
  })  : _local = local,
        _remote = remote,
        _networkInfo = networkInfo,
        _syncEngine = syncEngine,
        _mediaStorage = mediaStorage;

  String get _currentUserId {
    if (EnvConfig.isSupabaseConfigured) {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid != null) return uid;
    }
    return _demoId;
  }

  Future<bool> _isDemoUser() async {
    if (EnvConfig.isSupabaseConfigured) {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        return user.email?.trim().toLowerCase() == _demoEmail;
      }
    }
    if (sl.isRegistered<AuthLocalDataSource>()) {
      final cached = await sl<AuthLocalDataSource>().getCachedUser();
      if (cached != null) {
        return cached.email.trim().toLowerCase() == _demoEmail;
      }
    }
    return false;
  }

  @override
  Future<Either<Failure, List<FeedPost>>> getPosts({
    String filter = 'all',
  }) async {
    try {
      final uid = _currentUserId;
      final isDemo = await _isDemoUser();
      if (isDemo) {
        await _local.seedInitialFeedIfEmpty(uid);
      }
      if (await _networkInfo.isConnected) {
        try {
          final remotePosts = await _remote.fetchPosts();
          if (remotePosts.isNotEmpty) {
            await _local.upsertPosts(remotePosts);
          }
        } catch (_) {
          // Giữ cache local nếu remote tạm lỗi hoặc chưa có bảng
        }
      }
      Set<String>? acceptedFriendIds;
      if (filter == 'friends') {
        acceptedFriendIds = <String>{
          ...await _local.getLocalAcceptedFriendIds(),
        };
        if (await _networkInfo.isConnected) {
          try {
            acceptedFriendIds.addAll(await _remote.fetchAcceptedFriendIds());
          } catch (_) {}
        }
      }
      final localPosts = await _local.getPosts(
        filter: filter,
        acceptedFriendIds: acceptedFriendIds,
        currentUserId: uid,
        isDemo: isDemo,
      );
      return Right(localPosts);
    } catch (e) {
      return Left(CacheFailure('Không thể tải bảng tin: $e'));
    }
  }

  @override
  Future<Either<Failure, FeedPost>> createPost({
    required String authorId,
    required String authorName,
    required String content,
    required String topic,
    required List<String> hashtags,
    required List<String> imagePaths,
    required String visibility,
  }) async {
    try {
      final resolvedAuthorId = authorId.isEmpty ? _currentUserId : authorId;
      final uploadedImages = <String>[];
      for (final path in imagePaths) {
        if (_mediaStorage != null) {
          final uploaded = await _mediaStorage.uploadImage(
            localPath: path,
            bucket: 'post-images',
            userId: resolvedAuthorId,
            filePrefix: 'post',
            fallbackBase64DataUri: true,
            maxFallbackBytes: 250000,
          );
          if (uploaded != null && uploaded.isNotEmpty) {
            uploadedImages.add(uploaded);
          }
        } else {
          uploadedImages.add(path);
        }
      }

      final post = FeedPostModel(
        id: _uuid.v4(),
        authorId: resolvedAuthorId,
        authorName: authorName.isEmpty ? 'Nguyễn An' : authorName,
        authorSubtitle: switch (visibility) {
          'group' => topic,
          'public' => 'Toàn trường VKU',
          'class' => 'Cùng lớp',
          _ => 'Bạn bè',
        },
        content: content,
        topic: topic,
        hashtags: hashtags,
        imageUrls: uploadedImages,
        visibility: visibility,
        likesCount: 0,
        commentsCount: 0,
        isLiked: false,
        isSaved: false,
        createdAt: DateTime.now(),
      );
      await _local.upsertPost(post);

      var syncedDirectly = false;
      if (await _networkInfo.isConnected) {
        try {
          await _remote.upsertPost(post);
          syncedDirectly = true;
        } catch (_) {
          // Đẩy xuống hàng đợi Offline LWW nếu remote tạm lỗi
        }
      }
      if (!syncedDirectly) {
        await _syncEngine.enqueue(
          tableName: 'posts',
          recordId: post.id,
          operation: SyncOperation.upsert,
          payload: post.toSupabasePayload(),
        );
      }
      return Right(post);
    } catch (e) {
      return Left(CacheFailure('Không thể lưu bài viết: $e'));
    }
  }

  @override
  Future<Either<Failure, FeedPost>> toggleLikePost(String postId) async {
    try {
      final existing = await _local.getPostById(postId);
      if (existing == null) {
        return const Left(CacheFailure('Không tìm thấy bài viết.'));
      }
      final nextLiked = !existing.isLiked;
      final nextLikes = (existing.likesCount + (nextLiked ? 1 : -1))
          .clamp(0, 999999);
      final updated = FeedPostModel(
        id: existing.id,
        authorId: existing.authorId,
        authorName: existing.authorName,
        authorSubtitle: existing.authorSubtitle,
        content: existing.content,
        topic: existing.topic,
        hashtags: existing.hashtags,
        imageUrls: existing.imageUrls,
        visibility: existing.visibility,
        likesCount: nextLikes,
        commentsCount: existing.commentsCount,
        isLiked: nextLiked,
        isSaved: existing.isSaved,
        createdAt: existing.createdAt,
      );
      await _local.upsertPost(updated);
      final isDemo = await _isDemoUser();
      if (!isDemo && await _networkInfo.isConnected) {
        try {
          await _remote.toggleLikePost(
            postId: postId,
            userId: _currentUserId,
            liked: nextLiked,
          );
        } catch (_) {}
      }
      return Right(updated);
    } catch (e) {
      return Left(CacheFailure('Không thể cập nhật lượt thích: $e'));
    }
  }

  @override
  Future<Either<Failure, FeedPost>> toggleSavePost(String postId) async {
    try {
      final existing = await _local.getPostById(postId);
      if (existing == null) {
        return const Left(CacheFailure('Không tìm thấy bài viết.'));
      }
      final nextSaved = !existing.isSaved;
      final updated = FeedPostModel(
        id: existing.id,
        authorId: existing.authorId,
        authorName: existing.authorName,
        authorSubtitle: existing.authorSubtitle,
        content: existing.content,
        topic: existing.topic,
        hashtags: existing.hashtags,
        imageUrls: existing.imageUrls,
        visibility: existing.visibility,
        likesCount: existing.likesCount,
        commentsCount: existing.commentsCount,
        isLiked: existing.isLiked,
        isSaved: nextSaved,
        createdAt: existing.createdAt,
      );
      await _local.upsertPost(updated);
      final isDemo = await _isDemoUser();
      if (!isDemo && await _networkInfo.isConnected) {
        try {
          await _remote.toggleSavePost(
            postId: postId,
            userId: _currentUserId,
            title: existing.content,
            saved: nextSaved,
          );
        } catch (_) {}
      }
      return Right(updated);
    } catch (e) {
      return Left(CacheFailure('Không thể lưu bài viết: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deletePost(String postId) async {
    try {
      await _local.deletePost(postId);
      var deletedRemote = false;
      final isDemo = await _isDemoUser();
      if (!isDemo && await _networkInfo.isConnected) {
        try {
          await _remote.deletePost(postId);
          deletedRemote = true;
        } catch (_) {}
      }
      if (!deletedRemote) {
        await _syncEngine.enqueue(
          tableName: 'posts',
          recordId: postId,
          operation: SyncOperation.delete,
          payload: {'id': postId},
        );
      }
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể xóa bài viết: $e'));
    }
  }

  @override
  Future<Either<Failure, List<PostComment>>> getComments(String postId) async {
    try {
      final isDemo = await _isDemoUser();
      if (isDemo) {
        await _local.seedInitialFeedIfEmpty(_currentUserId);
      } else if (await _networkInfo.isConnected) {
        try {
          final remoteComments = await _remote.fetchComments(postId);
          if (remoteComments.isNotEmpty) {
            await _local.upsertComments(postId, remoteComments);
          }
        } catch (_) {}
      }
      final list = await _local.getComments(postId);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải bình luận: $e'));
    }
  }

  @override
  Future<Either<Failure, PostComment>> addComment({
    required String postId,
    required String authorId,
    required String authorName,
    required String content,
    String? parentId,
  }) async {
    try {
      final comment = PostCommentModel(
        id: _uuid.v4(),
        postId: postId,
        authorId: authorId.isEmpty ? _currentUserId : authorId,
        authorName: authorName.isEmpty ? 'Nguyễn An' : authorName,
        parentId: parentId,
        content: content,
        likesCount: 0,
        isLiked: false,
        createdAt: DateTime.now(),
      );
      await _local.insertComment(comment);

      var syncedDirectly = false;
      final isDemo = await _isDemoUser();
      if (!isDemo && await _networkInfo.isConnected) {
        try {
          await _remote.addComment(comment);
          syncedDirectly = true;
        } catch (_) {}
      }
      if (!syncedDirectly) {
        await _syncEngine.enqueue(
          tableName: 'post_comments',
          recordId: comment.id,
          operation: SyncOperation.upsert,
          payload: comment.toSupabasePayload(),
        );
      }
      return Right(comment);
    } catch (e) {
      return Left(CacheFailure('Không thể gửi bình luận: $e'));
    }
  }

  @override
  Future<Either<Failure, PostComment>> toggleLikeComment(
    String commentId,
  ) async {
    try {
      final existing = await _local.getCommentById(commentId);
      if (existing == null) {
        return const Left(CacheFailure('Không tìm thấy bình luận.'));
      }
      final nextLiked = !existing.isLiked;
      final updated = PostCommentModel(
        id: existing.id,
        postId: existing.postId,
        authorId: existing.authorId,
        authorName: existing.authorName,
        parentId: existing.parentId,
        content: existing.content,
        likesCount: (existing.likesCount + (nextLiked ? 1 : -1))
            .clamp(0, 999999),
        isLiked: nextLiked,
        createdAt: existing.createdAt,
      );
      await _local.updateComment(updated);
      final isDemo = await _isDemoUser();
      if (!isDemo && await _networkInfo.isConnected) {
        try {
          await _remote.updateCommentLikes(commentId, updated.likesCount);
        } catch (_) {}
      }
      return Right(updated);
    } catch (e) {
      return Left(CacheFailure('Không thể thả tim bình luận: $e'));
    }
  }

  @override
  Future<Either<Failure, List<AppNotification>>> getNotifications() async {
    try {
      final uid = _currentUserId;
      if (await _isDemoUser()) {
        await _local.seedInitialFeedIfEmpty(uid);
      }
      if (await _networkInfo.isConnected) {
        try {
          final remoteList = await _remote.fetchNotifications();
          if (remoteList.isNotEmpty) {
            await _local.upsertNotifications(remoteList, uid);
          }
        } catch (_) {}
      }
      final items = await _local.getNotifications(userId: uid);
      return Right(items);
    } catch (e) {
      return Left(CacheFailure('Không thể tải thông báo: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> markNotificationRead(String id) async {
    try {
      await _local.markNotificationRead(id);
      if (await _networkInfo.isConnected) {
        try {
          await _remote.markNotificationReadRemote(id);
        } catch (_) {}
      }
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể cập nhật thông báo: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> markAllNotificationsRead() async {
    try {
      await _local.markAllNotificationsRead(userId: _currentUserId);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể cập nhật thông báo: $e'));
    }
  }

  @override
  Future<Either<Failure, List<String>>> getSearchHistory() async {
    try {
      if (await _isDemoUser()) {
        await _local.seedInitialFeedIfEmpty(_currentUserId);
      }
      final items = await _local.getSearchHistory();
      return Right(items);
    } catch (e) {
      return Left(CacheFailure('Không thể đọc lịch sử tìm kiếm: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> addSearchQuery(String query) async {
    try {
      await _local.addSearchQuery(query, _currentUserId);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể lưu từ khóa tìm kiếm: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> removeSearchQuery(String query) async {
    try {
      await _local.removeSearchQuery(query);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể xóa từ khóa tìm kiếm: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> clearSearchHistory() async {
    try {
      await _local.clearSearchHistory();
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể xóa lịch sử tìm kiếm: $e'));
    }
  }

  @override
  Future<Either<Failure, List<SearchResultItem>>> search({
    required String query,
    required SearchFilter filter,
  }) async {
    try {
      if (await _isDemoUser()) {
        await _local.seedInitialFeedIfEmpty(_currentUserId);
      }
      final owner = sl.isRegistered<AuthLocalDataSource>()
          ? (await sl<AuthLocalDataSource>().getCachedUser())?.id
          : null;
      final results = await _local.searchLocal(
        query: query,
        filter: filter,
        documentOwner: owner,
      );
      return Right(results);
    } catch (e) {
      return Left(CacheFailure('Tìm kiếm thất bại: $e'));
    }
  }
}
