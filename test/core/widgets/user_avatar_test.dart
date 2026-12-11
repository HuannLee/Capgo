import 'package:capgo/core/services/avatar_cache_controller.dart';
import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/core/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAvatarCacheController extends AvatarCacheController {
  final Map<String, String> _initial;
  _FakeAvatarCacheController(this._initial);

  @override
  Map<String, String> build() => _initial;
}

void main() {
  // 1x1 transparent PNG in base64
  const tinyPngDataUri =
      'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

  test('capGoImageProvider supports network URLs, data URIs, and null', () {
    expect(capGoImageProvider(null), isNull);
    expect(capGoImageProvider('   '), isNull);
    expect(
      capGoImageProvider('https://example.com/avatar.jpg'),
      isA<NetworkImage>(),
    );
    expect(capGoImageProvider(tinyPngDataUri), isA<MemoryImage>());
  });

  testWidgets('UserAvatar renders fallback letter and data-URI image cleanly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Row(
            children: [
              UserAvatar(avatarUrl: null, fallbackName: 'HuannLee'),
              UserAvatar(avatarUrl: tinyPngDataUri, fallbackName: 'HuannLee'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('H'), findsOneWidget);
    final avatars =
        tester.widgetList<CircleAvatar>(find.byType(CircleAvatar)).toList();
    expect(avatars.length, 2);
    expect(avatars[0].backgroundImage, isNull);
    expect(avatars[1].backgroundImage, isA<MemoryImage>());
  });

  testWidgets('LiveUserAvatar displays another user avatar from avatarCacheProvider',
      (tester) async {
    const peerId = 'peer-user-999';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          avatarCacheProvider.overrideWith(
            () => _FakeAvatarCacheController({peerId: tinyPngDataUri}),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Row(
              children: [
                LiveUserAvatar(userId: peerId, fallbackName: 'Quang Duy'),
                LiveUserAvatar(userId: 'no-avatar-user', fallbackName: 'An'),
              ],
            ),
          ),
        ),
      ),
    );

    final avatars =
        tester.widgetList<CircleAvatar>(find.byType(CircleAvatar)).toList();
    expect(avatars.length, 2);
    expect(avatars[0].backgroundImage, isA<MemoryImage>());
    expect(avatars[1].backgroundImage, isNull);
    expect(find.text('A'), findsOneWidget);
  });
}
