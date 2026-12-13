import 'package:capgo/core/network/network_info.dart';
import 'package:capgo/core/sync/sync_engine.dart';
import 'package:capgo/features/feed/data/datasources/feed_local_datasource.dart';
import 'package:capgo/features/feed/data/datasources/feed_remote_datasource.dart';
import 'package:capgo/features/feed/data/models/feed_models.dart';
import 'package:capgo/features/feed/data/repositories/feed_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFeedLocalDataSource extends Mock implements FeedLocalDataSource {}

class _MockFeedRemoteDataSource extends Mock implements FeedRemoteDataSource {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _MockSyncEngine extends Mock implements SyncEngine {}

void main() {
  late _MockFeedLocalDataSource mockLocal;
  late _MockFeedRemoteDataSource mockRemote;
  late _MockNetworkInfo mockNetwork;
  late _MockSyncEngine mockSync;
  late FeedRepositoryImpl repository;

  const postId = '11111111-1111-4000-8000-111111111111';
  const myUserId = '22222222-2222-4000-8000-222222222222';
  const otherUserId = '33333333-3333-4000-8000-333333333333';

  setUpAll(() {
    registerFallbackValue(
      FeedPostModel(
        id: postId,
        authorId: myUserId,
        authorName: 'Test',
        authorSubtitle: 'Toàn trường VKU',
        content: 'Test',
        topic: 'Chia sẻ học tập',
        hashtags: const [],
        imageUrls: const [],
        visibility: 'public',
        likesCount: 0,
        commentsCount: 0,
        isLiked: false,
        isSaved: false,
        createdAt: DateTime(2026, 12, 11),
      ),
    );
    registerFallbackValue(
      PostCommentModel(
        id: '44444444-4444-4000-8000-444444444444',
        postId: postId,
        authorId: myUserId,
        authorName: 'Test',
        content: 'Hay quá',
        likesCount: 0,
        isLiked: false,
        createdAt: DateTime(2026, 12, 11),
      ),
    );
  });

  setUp(() {
    mockLocal = _MockFeedLocalDataSource();
    mockRemote = _MockFeedRemoteDataSource();
    mockNetwork = _MockNetworkInfo();
    mockSync = _MockSyncEngine();

    when(() => mockNetwork.isConnected).thenAnswer((_) async => true);

    repository = FeedRepositoryImpl(
      local: mockLocal,
      remote: mockRemote,
      networkInfo: mockNetwork,
      syncEngine: mockSync,
    );
  });

  test(
      'FeedPostModel.fromSupabaseJson parses embedded post_likes, post_comments, and savedPostIds',
      () {
    final model = FeedPostModel.fromSupabaseJson(
      {
        'id': postId,
        'author_id': otherUserId,
        'content': 'Bài chia sẻ công khai',
        'topic': 'Chia sẻ học tập',
        'visibility': 'public',
        'hashtags': ['CapGo'],
        'image_urls': <String>[],
        'likes_count': 0,
        'comments_count': 0,
        'created_at': '2026-12-11T09:00:00.000Z',
        'profiles': {'full_name': 'Quang Duy', 'class_name': '23GITB'},
        'post_likes': [
          {'user_id': myUserId},
          {'user_id': otherUserId},
        ],
        'post_comments': [
          {'id': 'c1'},
        ],
      },
      currentUserId: myUserId,
      savedPostIds: {postId},
    );

    expect(model.likesCount, 2);
    expect(model.isLiked, isTrue);
    expect(model.commentsCount, 1);
    expect(model.isSaved, isTrue);
  });

  test('toggleLikePost, addComment, and getComments sync directly via FeedRemoteDataSource',
      () async {
    final basePost = FeedPostModel(
      id: postId,
      authorId: otherUserId,
      authorName: 'Quang Duy',
      authorSubtitle: 'Toàn trường VKU',
      content: 'Học nhóm Flutter',
      topic: 'Chia sẻ học tập',
      hashtags: const [],
      imageUrls: const [],
      visibility: 'public',
      likesCount: 0,
      commentsCount: 0,
      isLiked: false,
      isSaved: false,
      createdAt: DateTime(2026, 12, 11),
    );

    when(() => mockLocal.getPostById(postId))
        .thenAnswer((_) async => basePost);
    when(() => mockLocal.upsertPost(any())).thenAnswer((_) async {});
    when(
      () => mockRemote.toggleLikePost(
        postId: postId,
        userId: any(named: 'userId'),
        liked: true,
      ),
    ).thenAnswer((_) async {});

    final likedRes = await repository.toggleLikePost(postId);
    expect(likedRes.isRight(), isTrue);
    verify(
      () => mockRemote.toggleLikePost(
        postId: postId,
        userId: any(named: 'userId'),
        liked: true,
      ),
    ).called(1);

    when(() => mockLocal.insertComment(any())).thenAnswer((_) async {});
    when(() => mockRemote.addComment(any())).thenAnswer((_) async {});
    when(() => mockRemote.fetchComments(postId)).thenAnswer(
      (_) async => [
        PostCommentModel(
          id: 'c1',
          postId: postId,
          authorId: myUserId,
          authorName: 'HuannLee',
          content: 'Tuyệt vời',
          likesCount: 0,
          isLiked: false,
          createdAt: DateTime(2026, 12, 11),
        ),
      ],
    );
    when(() => mockLocal.upsertComments(postId, any()))
        .thenAnswer((_) async {});
    when(() => mockLocal.getComments(postId)).thenAnswer(
      (_) async => [
        PostCommentModel(
          id: 'c1',
          postId: postId,
          authorId: myUserId,
          authorName: 'HuannLee',
          content: 'Tuyệt vời',
          likesCount: 0,
          isLiked: false,
          createdAt: DateTime(2026, 12, 11),
        ),
      ],
    );

    final commentRes = await repository.addComment(
      postId: postId,
      authorId: myUserId,
      authorName: 'HuannLee',
      content: 'Tuyệt vời',
    );
    expect(commentRes.isRight(), isTrue);
    verify(() => mockRemote.addComment(any())).called(1);

    final fetched = await repository.getComments(postId);
    expect(fetched.isRight(), isTrue);
    verify(() => mockRemote.fetchComments(postId)).called(1);
    verify(() => mockLocal.upsertComments(postId, any())).called(1);
  });

  test('getNotifications & markNotificationRead sync with FeedRemoteDataSource',
      () async {
    final sampleNotif = AppNotificationModel(
      id: 'notif-like-1',
      type: 'like',
      title: 'Quang Duy đã thích bài viết của bạn',
      body: 'Bài chia sẻ công khai',
      targetRoute: '/feed/comments/$postId',
      targetId: postId,
      isRead: false,
      createdAt: DateTime(2026, 12, 11, 10),
    );

    when(() => mockRemote.fetchNotifications())
        .thenAnswer((_) async => [sampleNotif]);
    when(() => mockLocal.upsertNotifications(any(), any()))
        .thenAnswer((_) async {});
    when(() => mockLocal.getNotifications(userId: any(named: 'userId')))
        .thenAnswer((_) async => [sampleNotif]);
    when(() => mockLocal.markNotificationRead(sampleNotif.id))
        .thenAnswer((_) async {});
    when(() => mockRemote.markNotificationReadRemote(sampleNotif.id))
        .thenAnswer((_) async {});

    final res = await repository.getNotifications();
    expect(res.isRight(), isTrue);
    expect(res.getOrElse((_) => const []).length, 1);
    verify(() => mockRemote.fetchNotifications()).called(1);
    verify(() => mockLocal.upsertNotifications([sampleNotif], any())).called(1);

    final markRes = await repository.markNotificationRead(sampleNotif.id);
    expect(markRes.isRight(), isTrue);
    verify(() => mockLocal.markNotificationRead(sampleNotif.id)).called(1);
    verify(() => mockRemote.markNotificationReadRemote(sampleNotif.id)).called(1);
  });

  test('getPosts(filter: friends) merges local & remote accepted friendIds',
      () async {
    final friendPublicPost = FeedPostModel(
      id: postId,
      authorId: otherUserId,
      authorName: 'Quang Duy',
      authorSubtitle: 'Toàn trường VKU',
      content: 'Bài công khai của bạn bè',
      topic: 'Chia sẻ học tập',
      hashtags: const [],
      imageUrls: const [],
      visibility: 'public',
      likesCount: 0,
      commentsCount: 0,
      isLiked: false,
      isSaved: false,
      createdAt: DateTime(2026, 12, 11),
    );

    when(() => mockRemote.fetchPosts())
        .thenAnswer((_) async => [friendPublicPost]);
    when(() => mockLocal.upsertPosts(any())).thenAnswer((_) async {});
    when(() => mockLocal.getLocalAcceptedFriendIds())
        .thenAnswer((_) async => const {'local-friend-1'});
    when(() => mockRemote.fetchAcceptedFriendIds())
        .thenAnswer((_) async => const {otherUserId});
    when(
      () => mockLocal.getPosts(
        filter: 'friends',
        acceptedFriendIds: {'local-friend-1', otherUserId},
        currentUserId: any(named: 'currentUserId'),
        isDemo: false,
      ),
    ).thenAnswer((_) async => [friendPublicPost]);

    final res = await repository.getPosts(filter: 'friends');
    expect(res.isRight(), isTrue);
    expect(res.getOrElse((_) => const []), [friendPublicPost]);
    verify(
      () => mockLocal.getPosts(
        filter: 'friends',
        acceptedFriendIds: {'local-friend-1', otherUserId},
        currentUserId: any(named: 'currentUserId'),
        isDemo: false,
      ),
    ).called(1);
  });
}
