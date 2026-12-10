import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/features/feed/presentation/screens/create_post_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'bấm Đăng bài khi nội dung trống hiển thị dialog Bài viết còn trống (09.02)',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const CreatePostScreen(),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('create_post_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Bài viết còn trống'), findsOneWidget);
    expect(find.text('Tiếp tục soạn bài'), findsOneWidget);
  });
}
