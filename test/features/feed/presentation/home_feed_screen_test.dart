import 'package:capgo/core/services/avatar_cache_controller.dart';
import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/features/chat/presentation/controllers/chat_controller.dart';
import 'package:capgo/features/feed/domain/entities/feed_entities.dart';
import 'package:capgo/features/feed/presentation/controllers/feed_controller.dart';
import 'package:capgo/features/feed/presentation/screens/home_feed_screen.dart';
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

class _FakeNotificationsController extends NotificationsController {
  @override
  NotificationsState build() => const NotificationsState();
}

class _FakeConversationsController extends ConversationsController {
  @override
  ConversationsState build() => const ConversationsState();
}

class _FakeFriendsController extends FriendsController {
  @override
  FriendsState build() => const FriendsState();
}

class _FakeAvatarCacheController extends AvatarCacheController {
  @override
  Map<String, String> build() => const {};
}

void main() {
  testWidgets(
      'HomeFeedScreen renders compact Bento hub, visibility icons without topic pills, and numeric-only comments',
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
      content: 'Giao diện CapGo mới nhìn gọn hẳn!',
      topic: 'Chia sẻ học tập',
      hashtags: const ['#CapGo'],
      imageUrls: const [],
      visibility: 'public',
      likesCount: 12,
      commentsCount: 4,
      isLiked: false,
      isSaved: false,
      createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(me)),
          profileControllerProvider.overrideWith(_FakeProfileController.new),
          feedControllerProvider.overrideWith(
            () => _FakeFeedController(FeedState(posts: [post])),
          ),
          notificationsControllerProvider
              .overrideWith(_FakeNotificationsController.new),
          conversationsControllerProvider
              .overrideWith(_FakeConversationsController.new),
          friendsControllerProvider.overrideWith(_FakeFriendsController.new),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeFeedScreen(),
        ),
      ),
    );
    await tester.pump();

    // Compact Bento hub & 4 shortcut pills
    expect(find.text('CapGo'), findsOneWidget);
    expect(find.text('VKU'), findsOneWidget);
    expect(find.text('Tin nhắn'), findsOneWidget);
    expect(find.text('Lịch học'), findsOneWidget);
    expect(find.text('Cộng đồng'), findsOneWidget);
    expect(find.text('Sự kiện QR'), findsOneWidget);
    expect(find.text('Tài chính'), findsOneWidget);
    expect(find.text('Đồ thất lạc'), findsOneWidget);

    // Segmented filter
    expect(find.text('Tất cả'), findsOneWidget);
    expect(find.text('Bạn bè'), findsOneWidget);
    expect(find.text('Nhóm'), findsOneWidget);

    // Adjustments #3, #4, #5
    expect(find.text('Chia sẻ học tập'), findsNothing);
    expect(find.textContaining('Toàn trường VKU'), findsNothing);
    expect(find.textContaining('bình luận'), findsNothing);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.byIcon(Icons.public_rounded), findsNWidgets(2));
  });
}
