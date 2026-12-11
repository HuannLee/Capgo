import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/features/chat/domain/entities/chat_entities.dart';
import 'package:capgo/features/chat/presentation/controllers/chat_controller.dart';
import 'package:capgo/features/chat/presentation/screens/friends_screens.dart';
import 'package:flutter/material.dart';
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

void main() {
  testWidgets(
      'FriendsHubScreen filters by Có thể biết, Cùng ngành, and Cùng lớp using real user major & className',
      (tester) async {
    const me = UserProfile(
      id: 'me',
      fullName: 'HuannLee',
      username: 'huanlv',
      email: 'huan@vku.udn.vn',
      studentId: '23IT.B061',
      className: '23GITB',
      major: 'An toàn thông tin',
      university: 'Đại học CNTT & TT Việt - Hàn (VKU)',
    );

    const peers = [
      FriendPeerEntity(
        id: '1',
        peerId: 'p1',
        fullName: 'Quang Duy',
        username: 'quangduy',
        className: '23GITB',
        major: 'An toàn thông tin',
        status: 'suggested',
        direction: 'none',
      ),
      FriendPeerEntity(
        id: '2',
        peerId: 'p2',
        fullName: 'Minh Khôi',
        username: 'minhkhoi',
        className: '23AT1',
        major: 'An toàn thông tin',
        status: 'suggested',
        direction: 'none',
      ),
      FriendPeerEntity(
        id: '3',
        peerId: 'p3',
        fullName: 'Lan Anh',
        username: 'lananh',
        className: '23MC1',
        major: 'Thiết kế mỹ thuật số',
        status: 'suggested',
        direction: 'none',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(me)),
          friendsControllerProvider.overrideWith(
            () => _FakeFriendsController(const FriendsState(peers: peers)),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const FriendsHubScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Cùng trường'), findsNothing);
    expect(find.text('Cùng môn'), findsNothing);
    expect(find.text('Có thể biết'), findsOneWidget);
    expect(find.text('Cùng ngành'), findsOneWidget);
    expect(find.text('Cùng lớp'), findsOneWidget);

    expect(find.text('Quang Duy'), findsOneWidget);
    expect(find.text('Minh Khôi'), findsOneWidget);
    expect(find.text('Lan Anh'), findsOneWidget);

    await tester.tap(find.text('Cùng ngành'));
    await tester.pump();
    expect(find.text('Quang Duy'), findsOneWidget);
    expect(find.text('Minh Khôi'), findsOneWidget);
    expect(find.text('Lan Anh'), findsNothing);

    await tester.tap(find.text('Cùng lớp'));
    await tester.pump();
    expect(find.text('Quang Duy'), findsOneWidget);
    expect(find.text('Minh Khôi'), findsNothing);
    expect(find.text('Lan Anh'), findsNothing);
  });
}
