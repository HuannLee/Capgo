import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/feed_entities.dart';
import '../../domain/usecases/feed_usecases.dart';

class FeedState {
  final bool isLoading;
  final String filter; // all | friends | group
  final List<FeedPost> posts;
  final String? errorMessage;

  const FeedState({
    this.isLoading = false,
    this.filter = 'all',
    this.posts = const [],
    this.errorMessage,
  });

  FeedState copyWith({
    bool? isLoading,
    String? filter,
    List<FeedPost>? posts,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FeedState(
      isLoading: isLoading ?? this.isLoading,
      filter: filter ?? this.filter,
      posts: posts ?? this.posts,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class FeedController extends Notifier<FeedState> {
  @override
  FeedState build() {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    Future.microtask(() => loadPosts(filter: 'all'));
    return const FeedState(isLoading: true);
  }

  Future<void> loadPosts({String? filter}) async {
    final targetFilter = filter ?? state.filter;
    if (!sl.isRegistered<GetPostsUseCase>()) {
      state = state.copyWith(isLoading: false, filter: targetFilter);
      return;
    }
    state = state.copyWith(
      isLoading: true,
      filter: targetFilter,
      clearError: true,
    );
    final res = await sl<GetPostsUseCase>()(filter: targetFilter);
    res.fold(
      (f) => state = state.copyWith(isLoading: false, errorMessage: f.message),
      (items) => state = state.copyWith(isLoading: false, posts: items),
    );
  }

  Future<String?> createPost({
    required String authorId,
    required String authorName,
    required String content,
    required String topic,
    required List<String> hashtags,
    required List<String> imagePaths,
    required String visibility,
  }) async {
    final res = await sl<CreatePostUseCase>()(
      authorId: authorId,
      authorName: authorName,
      content: content,
      topic: topic,
      hashtags: hashtags,
      imagePaths: imagePaths,
      visibility: visibility,
    );
    return res.fold(
      (failure) => failure.message,
      (created) {
        state = state.copyWith(posts: [created, ...state.posts]);
        return null;
      },
    );
  }

  Future<void> toggleLike(String postId) async {
    final res = await sl<ToggleLikePostUseCase>()(postId);
    res.fold((_) {}, (updated) {
      state = state.copyWith(
        posts: [
          for (final p in state.posts) p.id == postId ? updated : p,
        ],
      );
    });
  }

  Future<void> toggleSave(String postId) async {
    final res = await sl<ToggleSavePostUseCase>()(postId);
    res.fold((_) {}, (updated) {
      state = state.copyWith(
        posts: [
          for (final p in state.posts) p.id == postId ? updated : p,
        ],
      );
    });
  }

  Future<void> deletePost(String postId) async {
    final res = await sl<DeletePostUseCase>()(postId);
    res.fold((_) {}, (_) {
      state = state.copyWith(
        posts: state.posts.where((p) => p.id != postId).toList(),
      );
    });
  }
}

final feedControllerProvider = NotifierProvider<FeedController, FeedState>(
  FeedController.new,
);

class CommentsState {
  final bool isLoading;
  final List<PostComment> comments;
  final String? replyToCommentId;
  final String? replyToAuthorName;

  const CommentsState({
    this.isLoading = false,
    this.comments = const [],
    this.replyToCommentId,
    this.replyToAuthorName,
  });

  CommentsState copyWith({
    bool? isLoading,
    List<PostComment>? comments,
    String? replyToCommentId,
    String? replyToAuthorName,
    bool clearReply = false,
  }) {
    return CommentsState(
      isLoading: isLoading ?? this.isLoading,
      comments: comments ?? this.comments,
      replyToCommentId:
          clearReply ? null : (replyToCommentId ?? this.replyToCommentId),
      replyToAuthorName:
          clearReply ? null : (replyToAuthorName ?? this.replyToAuthorName),
    );
  }
}

class CommentsController extends FamilyNotifier<CommentsState, String> {
  @override
  CommentsState build(String arg) {
    Future.microtask(load);
    return const CommentsState(isLoading: true);
  }

  Future<void> load() async {
    if (!sl.isRegistered<GetCommentsUseCase>()) {
      state = state.copyWith(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true);
    final res = await sl<GetCommentsUseCase>()(arg);
    res.fold(
      (_) => state = state.copyWith(isLoading: false),
      (list) => state = state.copyWith(isLoading: false, comments: list),
    );
  }

  void setReplyTarget(String? commentId, String? authorName) {
    if (commentId == null) {
      state = state.copyWith(clearReply: true);
    } else {
      state = state.copyWith(
        replyToCommentId: commentId,
        replyToAuthorName: authorName,
      );
    }
  }

  Future<bool> addComment({
    required String authorId,
    required String authorName,
    required String content,
  }) async {
    final res = await sl<AddCommentUseCase>()(
      postId: arg,
      authorId: authorId,
      authorName: authorName,
      content: content,
      parentId: state.replyToCommentId,
    );
    return res.fold(
      (_) => false,
      (created) {
        state = state.copyWith(
          comments: [...state.comments, created],
          clearReply: true,
        );
        ref.read(feedControllerProvider.notifier).loadPosts();
        return true;
      },
    );
  }

  Future<void> toggleLikeComment(String commentId) async {
    final res = await sl<ToggleLikeCommentUseCase>()(commentId);
    res.fold((_) {}, (updated) {
      state = state.copyWith(
        comments: [
          for (final c in state.comments) c.id == commentId ? updated : c,
        ],
      );
    });
  }
}

final commentsControllerProvider =
    NotifierProvider.family<CommentsController, CommentsState, String>(
  CommentsController.new,
);

class NotificationsState {
  final bool isLoading;
  final String filter; // all | unread | read
  final List<AppNotification> items;

  const NotificationsState({
    this.isLoading = false,
    this.filter = 'all',
    this.items = const [],
  });

  int get unreadCount => items.where((n) => !n.isRead).length;

  List<AppNotification> get filteredItems {
    if (filter == 'unread') return items.where((n) => !n.isRead).toList();
    if (filter == 'read') return items.where((n) => n.isRead).toList();
    return items;
  }

  NotificationsState copyWith({
    bool? isLoading,
    String? filter,
    List<AppNotification>? items,
  }) {
    return NotificationsState(
      isLoading: isLoading ?? this.isLoading,
      filter: filter ?? this.filter,
      items: items ?? this.items,
    );
  }
}

class NotificationsController extends Notifier<NotificationsState> {
  @override
  NotificationsState build() {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    Future.microtask(load);
    return const NotificationsState(isLoading: true);
  }

  Future<void> load() async {
    if (!sl.isRegistered<GetNotificationsUseCase>()) {
      state = state.copyWith(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true);
    final res = await sl<GetNotificationsUseCase>()();
    res.fold(
      (_) => state = state.copyWith(isLoading: false),
      (list) => state = state.copyWith(isLoading: false, items: list),
    );
  }

  void setFilter(String filter) {
    state = state.copyWith(filter: filter);
  }

  Future<void> markRead(String id) async {
    await sl<MarkNotificationReadUseCase>()(id);
    state = state.copyWith(
      items: [
        for (final n in state.items) n.id == id ? n.copyWith(isRead: true) : n,
      ],
    );
  }

  Future<void> markAllRead() async {
    await sl<MarkAllNotificationsReadUseCase>()();
    state = state.copyWith(
      items: [for (final n in state.items) n.copyWith(isRead: true)],
    );
  }
}

final notificationsControllerProvider =
    NotifierProvider<NotificationsController, NotificationsState>(
  NotificationsController.new,
);

class SearchState {
  final bool isLoading;
  final String query;
  final SearchFilter filter;
  final List<String> history;
  final List<SearchResultItem> results;

  const SearchState({
    this.isLoading = false,
    this.query = '',
    this.filter = const SearchFilter(),
    this.history = const [],
    this.results = const [],
  });

  bool get isSearching => query.trim().isNotEmpty || filter.hasActiveFilters;

  SearchState copyWith({
    bool? isLoading,
    String? query,
    SearchFilter? filter,
    List<String>? history,
    List<SearchResultItem>? results,
  }) {
    return SearchState(
      isLoading: isLoading ?? this.isLoading,
      query: query ?? this.query,
      filter: filter ?? this.filter,
      history: history ?? this.history,
      results: results ?? this.results,
    );
  }
}

class SearchController extends Notifier<SearchState> {
  @override
  SearchState build() {
    Future.microtask(loadHistory);
    return const SearchState();
  }

  Future<void> loadHistory() async {
    if (!sl.isRegistered<ManageSearchHistoryUseCase>()) return;
    final res = await sl<ManageSearchHistoryUseCase>().getHistory();
    res.fold((_) {}, (list) => state = state.copyWith(history: list));
  }

  Future<void> runSearch({
    String? query,
    SearchFilter? filter,
    bool saveToHistory = false,
  }) async {
    final nextQuery = query ?? state.query;
    final nextFilter = filter ?? state.filter;
    state = state.copyWith(query: nextQuery, filter: nextFilter);

    if (nextQuery.trim().isEmpty && !nextFilter.hasActiveFilters) {
      state = state.copyWith(results: const []);
      return;
    }

    if (saveToHistory && nextQuery.trim().isNotEmpty) {
      await sl<ManageSearchHistoryUseCase>().addQuery(nextQuery);
      await loadHistory();
    }

    state = state.copyWith(isLoading: true);
    final res = await sl<SearchFeedUseCase>()(
      query: nextQuery,
      filter: nextFilter,
    );
    res.fold(
      (_) => state = state.copyWith(isLoading: false),
      (items) => state = state.copyWith(isLoading: false, results: items),
    );
  }

  Future<void> removeHistoryItem(String q) async {
    await sl<ManageSearchHistoryUseCase>().removeQuery(q);
    await loadHistory();
  }

  Future<void> clearHistory() async {
    await sl<ManageSearchHistoryUseCase>().clearAll();
    state = state.copyWith(history: const []);
  }
}

final searchControllerProvider = NotifierProvider<SearchController, SearchState>(
  SearchController.new,
);
