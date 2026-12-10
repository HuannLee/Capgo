import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/feed_entities.dart';
import '../repositories/feed_repository.dart';

class GetPostsUseCase {
  final FeedRepository _repository;
  const GetPostsUseCase(this._repository);

  Future<Either<Failure, List<FeedPost>>> call({String filter = 'all'}) =>
      _repository.getPosts(filter: filter);
}

class CreatePostUseCase {
  final FeedRepository _repository;
  const CreatePostUseCase(this._repository);

  Future<Either<Failure, FeedPost>> call({
    required String authorId,
    required String authorName,
    required String content,
    required String topic,
    required List<String> hashtags,
    required List<String> imagePaths,
    required String visibility,
  }) async {
    if (content.trim().isEmpty && imagePaths.isEmpty) {
      return const Left(
        ValidationFailure(
          'Thêm nội dung hoặc hình ảnh trước khi đăng bài viết. Bản nháp của bạn vẫn được giữ.',
        ),
      );
    }
    return _repository.createPost(
      authorId: authorId,
      authorName: authorName,
      content: content.trim(),
      topic: topic,
      hashtags: hashtags,
      imagePaths: imagePaths,
      visibility: visibility,
    );
  }
}

class ToggleLikePostUseCase {
  final FeedRepository _repository;
  const ToggleLikePostUseCase(this._repository);

  Future<Either<Failure, FeedPost>> call(String postId) =>
      _repository.toggleLikePost(postId);
}

class ToggleSavePostUseCase {
  final FeedRepository _repository;
  const ToggleSavePostUseCase(this._repository);

  Future<Either<Failure, FeedPost>> call(String postId) =>
      _repository.toggleSavePost(postId);
}

class DeletePostUseCase {
  final FeedRepository _repository;
  const DeletePostUseCase(this._repository);

  Future<Either<Failure, Unit>> call(String postId) =>
      _repository.deletePost(postId);
}

class GetCommentsUseCase {
  final FeedRepository _repository;
  const GetCommentsUseCase(this._repository);

  Future<Either<Failure, List<PostComment>>> call(String postId) =>
      _repository.getComments(postId);
}

class AddCommentUseCase {
  final FeedRepository _repository;
  const AddCommentUseCase(this._repository);

  Future<Either<Failure, PostComment>> call({
    required String postId,
    required String authorId,
    required String authorName,
    required String content,
    String? parentId,
  }) async {
    if (content.trim().isEmpty) {
      return const Left(
        ValidationFailure('Vui lòng nhập nội dung bình luận.'),
      );
    }
    return _repository.addComment(
      postId: postId,
      authorId: authorId,
      authorName: authorName,
      content: content.trim(),
      parentId: parentId,
    );
  }
}

class ToggleLikeCommentUseCase {
  final FeedRepository _repository;
  const ToggleLikeCommentUseCase(this._repository);

  Future<Either<Failure, PostComment>> call(String commentId) =>
      _repository.toggleLikeComment(commentId);
}

class GetNotificationsUseCase {
  final FeedRepository _repository;
  const GetNotificationsUseCase(this._repository);

  Future<Either<Failure, List<AppNotification>>> call() =>
      _repository.getNotifications();
}

class MarkNotificationReadUseCase {
  final FeedRepository _repository;
  const MarkNotificationReadUseCase(this._repository);

  Future<Either<Failure, Unit>> call(String id) =>
      _repository.markNotificationRead(id);
}

class MarkAllNotificationsReadUseCase {
  final FeedRepository _repository;
  const MarkAllNotificationsReadUseCase(this._repository);

  Future<Either<Failure, Unit>> call() =>
      _repository.markAllNotificationsRead();
}

class SearchFeedUseCase {
  final FeedRepository _repository;
  const SearchFeedUseCase(this._repository);

  Future<Either<Failure, List<SearchResultItem>>> call({
    required String query,
    required SearchFilter filter,
  }) =>
      _repository.search(query: query.trim(), filter: filter);
}

class ManageSearchHistoryUseCase {
  final FeedRepository _repository;
  const ManageSearchHistoryUseCase(this._repository);

  Future<Either<Failure, List<String>>> getHistory() =>
      _repository.getSearchHistory();

  Future<Either<Failure, Unit>> addQuery(String query) =>
      _repository.addSearchQuery(query.trim());

  Future<Either<Failure, Unit>> removeQuery(String query) =>
      _repository.removeSearchQuery(query);

  Future<Either<Failure, Unit>> clearAll() => _repository.clearSearchHistory();
}
