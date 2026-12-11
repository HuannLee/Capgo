import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/core/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
