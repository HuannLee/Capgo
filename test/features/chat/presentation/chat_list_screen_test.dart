import 'package:capgo/core/services/avatar_cache_controller.dart';
import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/core/widgets/paper_card.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/features/chat/domain/entities/chat_entities.dart';
import 'package:capgo/features/chat/presentation/controllers/chat_controller.dart';
import 'package:capgo/features/chat/presentation/screens/chat_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthController extends AuthController {
  final UserProfile? _user;
  _FakeAuthController(this._user);

  @override
  AuthState build() => AuthState(user: _user);
}

class _FakeConversationsController extends ConversationsController {
  final ConversationsState _initial;
  String? lastLoadedFilter;

  _FakeConversationsController(this._initial);

  @override
  ConversationsState build() => _initial;

  @override
  Future<void> load({String? filter}) async {
    final target = filter ?? state.filter;
    lastLoadedFilter = target;
    state = state.copyWith(filter: target);
  }
}

class _FakeFriendsController extends FriendsController {
  final FriendsState _initial;

  _FakeFriendsController(this._initial);

  @override
  FriendsState build() => _initial;
}

class _FakeAvatarCacheController extends AvatarCacheController {
  @override
  Map<String, String> build() => const {};
}

void main() {
  testWidgets(
      'ChatListScreen hiển thị trạng thái trống hiện đại và đủ 3 tab lọc không dùng PaperCard',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(null)),
          conversationsControllerProvider.overrideWith(
            () => _FakeConversationsController(const ConversationsState()),
          ),
          friendsControllerProvider.overrideWith(
            () => _FakeFriendsController(const FriendsState()),
          ),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ChatListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tin nhắn'), findsOneWidget);
    expect(find.text('Tất cả'), findsOneWidget);
    expect(find.text('Chưa đọc'), findsOneWidget);
    expect(find.text('Nhóm'), findsOneWidget);
    expect(find.text('Chưa có cuộc trò chuyện nào'), findsOneWidget);
    expect(find.text('Tìm bạn & Kết bạn'), findsOneWidget);
    expect(find.text('Tạo tin nhắn mới'), findsOneWidget);
    expect(find.byType(PaperCard), findsNothing);
  });

  testWidgets(
      'ChatListScreen hiển thị badge tổng chưa đọc, ĐANG HOẠT ĐỘNG, danh sách full-width và chuyển tab Segmented Control',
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

    final now = DateTime.now();
    final fakeConvs = _FakeConversationsController(
      ConversationsState(
        filter: 'all',
        conversations: [
          ConversationEntity(
            id: 'c1',
            title: 'Quang Duy',
            isGroup: false,
            peerId: 'p1',
            lastMessageText: 'Mình vừa đẩy nhánh TV2 lên rồi đó',
            lastMessageAt: now,
            unreadCount: 2,
          ),
          ConversationEntity(
            id: 'c2',
            title: 'Nhóm Cross-Platform VKU',
            isGroup: true,
            lastMessageText: 'Đã chốt kiến trúc Clean Architecture',
            lastMessageAt: now.subtract(const Duration(days: 1)),
            unreadCount: 0,
          ),
        ],
      ),
    );

    final fakeFriends = _FakeFriendsController(
      const FriendsState(
        peers: [
          FriendPeerEntity(
            id: 'f1',
            peerId: 'p1',
            fullName: 'Trần Quang Duy',
            username: 'quangduy',
            className: '23GITB',
            major: 'Công nghệ thông tin',
            status: 'accepted',
            direction: 'none',
            isOnline: true,
          ),
          FriendPeerEntity(
            id: 'f2',
            peerId: 'p2',
            fullName: 'Trần Mỹ Linh',
            username: 'mylinh',
            className: '23GITB',
            major: 'Công nghệ thông tin',
            status: 'pending',
            direction: 'incoming',
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(me)),
          conversationsControllerProvider.overrideWith(() => fakeConvs),
          friendsControllerProvider.overrideWith(() => fakeFriends),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ChatListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Badge tổng unread (2) ở header và trên dòng chat
    expect(find.text('2'), findsNWidgets(2));
    // Dải Đang hoạt động & nút Tin hẹn giờ
    expect(find.text('ĐANG HOẠT ĐỘNG'), findsOneWidget);
    expect(find.text('Duy'), findsOneWidget);
    expect(find.text('CUỘC TRÒ CHUYỆN'), findsOneWidget);
    expect(find.text('Tin hẹn giờ'), findsOneWidget);
    // Danh sách cuộc trò chuyện full-width không bọc PaperCard
    expect(find.text('Quang Duy'), findsOneWidget);
    expect(find.text('Nhóm Cross-Platform VKU'), findsOneWidget);
    expect(find.text('Hôm qua'), findsOneWidget);
    expect(find.byType(PaperCard), findsNothing);

    // Chạm tab 'Nhóm' trên Segmented Control
    await tester.tap(find.text('Nhóm'));
    await tester.pumpAndSettle();
    expect(fakeConvs.lastLoadedFilter, 'group');
  });

  testWidgets('ChatListScreen hiển thị ổn định ở Dark Mode', (tester) async {
    final now = DateTime.now();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(null)),
          conversationsControllerProvider.overrideWith(
            () => _FakeConversationsController(
              ConversationsState(
                conversations: [
                  ConversationEntity(
                    id: 'c1',
                    title: 'CLB UX/UI VKU',
                    isGroup: true,
                    lastMessageText: 'Chốt giao diện Paper & Coffee',
                    lastMessageAt: now,
                    unreadCount: 3,
                  ),
                ],
              ),
            ),
          ),
          friendsControllerProvider.overrideWith(
            () => _FakeFriendsController(const FriendsState()),
          ),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ChatListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tin nhắn'), findsOneWidget);
    expect(find.text('CLB UX/UI VKU'), findsOneWidget);
    expect(find.byType(PaperCard), findsNothing);
  });
}
