import 'package:capgo/core/services/avatar_cache_controller.dart';
import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/core/widgets/paper_card.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/features/chat/domain/entities/chat_entities.dart';
import 'package:capgo/features/chat/presentation/controllers/chat_controller.dart';
import 'package:capgo/features/feed/domain/entities/feed_entities.dart';
import 'package:capgo/features/feed/presentation/controllers/feed_controller.dart';
import 'package:capgo/features/feed/presentation/screens/search_screen.dart';
import 'package:flutter/material.dart' hide SearchController;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthController extends AuthController {
  final UserProfile _user;
  _FakeAuthController(this._user);

  @override
  AuthState build() => AuthState(user: _user);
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

class _FakeSearchController extends SearchController {
  final SearchState _initial;
  _FakeSearchController(this._initial);

  @override
  SearchState build() => _initial;

  @override
  Future<void> runSearch({
    String? query,
    SearchFilter? filter,
    bool saveToHistory = false,
  }) async {
    state = state.copyWith(
      query: query ?? state.query,
      filter: filter ?? state.filter,
    );
  }
}

void main() {
  testWidgets(
      'SearchScreen displays integrated search header, real friends strip, and modern Filter Bottom Sheet',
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

    const friends = [
      FriendPeerEntity(
        id: 'f1',
        peerId: 'u2',
        fullName: 'Quang Duy',
        username: 'quangduy',
        className: '23GITB',
        major: 'Công nghệ thông tin',
        status: 'accepted',
        direction: 'none',
      ),
    ];

    final initialSearch = SearchState(
      history: const ['Prototype CapGo'],
      results: [
        SearchResultItem(
          id: 'r1',
          type: 'post',
          title: 'Bài viết mới',
          subtitle: 'Thiết kế UI Paper & Coffee',
          targetRoute: '/feed/comments/p1',
          isSaved: false,
          hasAttachment: false,
          isInClass: true,
          createdAt: DateTime.utc(2026, 12, 11),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(me)),
          friendsControllerProvider
              .overrideWith(() => _FakeFriendsController(const FriendsState(peers: friends))),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
          searchControllerProvider
              .overrideWith(() => _FakeSearchController(initialSearch)),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SearchScreen(),
        ),
      ),
    );
    await tester.pump();

    // Idle state: integrated search, real friends strip, no hardcoded fake names
    expect(find.byType(PaperCard), findsNothing);
    expect(find.text('TÌM KIẾM GẦN ĐÂY'), findsOneWidget);
    expect(find.text('Prototype CapGo'), findsOneWidget);
    expect(find.text('BẠN BÈ VKU'), findsOneWidget);
    expect(find.text('Duy'), findsOneWidget);
    expect(find.text('Tuấn'), findsNothing);

    // Mở Bottom Sheet Bộ lọc
    await tester.tap(find.byKey(const Key('search_filter_button')));
    await tester.pumpAndSettle();

    expect(find.text('Bộ lọc tìm kiếm'), findsOneWidget);
    expect(find.text('Trong lớp 23GITB'), findsOneWidget);
    expect(find.text('Tất cả'), findsOneWidget);
    expect(find.text('Bài viết'), findsOneWidget);
    expect(find.text('Tài liệu'), findsOneWidget);

    await tester.tap(find.text('Bài viết'));
    await tester.tap(find.byKey(const Key('filter_apply_button')));
    await tester.pumpAndSettle();

    // Active filter chip + search result row rendered full-width without PaperCard
    expect(find.byType(PaperCard), findsNothing);
    expect(find.text('Bài viết'), findsOneWidget);
    expect(find.text('Xóa lọc'), findsOneWidget);
    expect(find.text('1 kết quả tìm thấy'), findsOneWidget);
    expect(find.text('Bài viết mới'), findsOneWidget);
  });
}
