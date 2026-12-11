import 'package:capgo/core/services/avatar_cache_controller.dart';
import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/core/widgets/paper_card.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/features/feed/domain/entities/feed_entities.dart';
import 'package:capgo/features/feed/presentation/controllers/feed_controller.dart';
import 'package:capgo/features/feed/presentation/screens/comments_screen.dart';
import 'package:capgo/features/profile/presentation/controllers/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthController extends AuthController {
  final UserProfile _user;
  _FakeAuthController(this._user);

  @override
  AuthState build() => AuthState(user: _user);
}

class _FakeProfileController extends ProfileController {
  @override
  ProfileState build() => const ProfileState();
}

class _FakeFeedController extends FeedController {
  final FeedState _initial;
  _FakeFeedController(this._initial);

  @override
  FeedState build() => _initial;
}

class _FakeCommentsController extends CommentsController {
  final CommentsState _initial;
  _FakeCommentsController(this._initial);

  @override
  CommentsState build(String arg) => _initial;
}

class _FakeAvatarCacheController extends AvatarCacheController {
  @override
  Map<String, String> build() => const {};
}

void main() {
  testWidgets(
      'CommentsScreen renders full-width post without PaperCard, visibility icon, and heart before Trả lời',
      (tester) async {
    const me = UserProfile(
      id: 'u1',
      fullName: 'HuannLee',
      username: 'huanlv',
      email: 'huan@vku.udn.vn',
      studentId: '23IT.B061',
      className: '23GITB',
      major: 'Công nghệ thông tin',
      university: 'Đại học CNTT & TT Việt - Hàn (VKU)',
    );

    final post = FeedPost(
      id: 'p1',
      authorId: 'u2',
      authorName: 'Quang Duy',
      authorSubtitle: 'Toàn trường VKU',
      content: 'Thử giao diện Bình luận full-width mới!',
      topic: 'Chia sẻ học tập',
      hashtags: const ['#CapGo'],
      imageUrls: const [],
      visibility: 'public',
      likesCount: 12,
      commentsCount: 2,
      isLiked: false,
      isSaved: false,
      createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
    );

    final comments = [
      PostComment(
        id: 'c1',
        postId: 'p1',
        authorId: 'u3',
        authorName: 'Minh Anh',
        content: 'Nhìn gọn mắt hẳn luôn!',
        likesCount: 3,
        isLiked: true,
        createdAt: DateTime.now().subtract(const Duration(minutes: 3)),
      ),
      PostComment(
        id: 'c2',
        postId: 'p1',
        authorId: 'u2',
        authorName: 'Quang Duy',
        parentId: 'c1',
        content: 'Cảm ơn cậu nhiều nha!',
        likesCount: 1,
        isLiked: false,
        createdAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(me)),
          profileControllerProvider.overrideWith(_FakeProfileController.new),
          feedControllerProvider.overrideWith(
            () => _FakeFeedController(FeedState(posts: [post])),
          ),
          commentsControllerProvider.overrideWith(
            () => _FakeCommentsController(CommentsState(comments: comments)),
          ),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const CommentsScreen(postId: 'p1'),
        ),
      ),
    );
    await tester.pump();

    // Post is full-width without PaperCard wrapper, with visibility icon & numeric count
    expect(find.byType(PaperCard), findsNothing);
    expect(find.byIcon(Icons.public_rounded), findsOneWidget);
    expect(find.textContaining('Toàn trường VKU'), findsNothing);
    expect(find.text('Bình luận (2)'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    // Heart icon appears before 'Trả lời' horizontally
    final firstHeartRect = tester.getRect(find.byIcon(Icons.favorite_rounded).first);
    final firstReplyRect = tester.getRect(find.text('Trả lời').first);
    expect(firstHeartRect.left, lessThan(firstReplyRect.left));
  });
}
