import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/feed_entities.dart';

abstract class FeedRepository {
  Future<Either<Failure, List<FeedPost>>> getPosts({String filter = 'all'});

  Future<Either<Failure, FeedPost>> createPost({
    required String authorId,
    required String authorName,
    required String content,
    required String topic,
    required List<String> hashtags,
    required List<String> imagePaths,
    required String visibility,
  });

  Future<Either<Failure, FeedPost>> toggleLikePost(String postId);

  Future<Either<Failure, FeedPost>> toggleSavePost(String postId);

  Future<Either<Failure, Unit>> deletePost(String postId);

  Future<Either<Failure, List<PostComment>>> getComments(String postId);

  Future<Either<Failure, PostComment>> addComment({
    required String postId,
    required String authorId,
    required String authorName,
    required String content,
    String? parentId,
  });

  Future<Either<Failure, PostComment>> toggleLikeComment(String commentId);

  Future<Either<Failure, List<AppNotification>>> getNotifications();

  Future<Either<Failure, Unit>> markNotificationRead(String id);

  Future<Either<Failure, Unit>> markAllNotificationsRead();

  Future<Either<Failure, List<String>>> getSearchHistory();

  Future<Either<Failure, Unit>> addSearchQuery(String query);

  Future<Either<Failure, Unit>> removeSearchQuery(String query);

  Future<Either<Failure, Unit>> clearSearchHistory();

  Future<Either<Failure, List<SearchResultItem>>> search({
    required String query,
    required SearchFilter filter,
  });
}
