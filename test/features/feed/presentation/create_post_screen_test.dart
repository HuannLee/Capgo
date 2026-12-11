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

  testWidgets(
      'CreatePostScreen supports custom hashtags and inline visibility sheet',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const CreatePostScreen(),
        ),
      ),
    );

    // Mở bảng Hashtag và tự thêm tag mới
    await tester.tap(find.byKey(const Key('toolbar_hashtag_toggle')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('custom_hashtag_input')),
      ' #DoAn VKU ',
    );
    await tester.tap(find.byKey(const Key('custom_hashtag_add')));
    await tester.pump();

    expect(find.text('#DoAnVKU'), findsOneWidget);

    // Xóa tag vừa tạo
    await tester.tap(find.byKey(const Key('remove_tag_DoAnVKU')));
    await tester.pump();
    expect(find.text('#DoAnVKU'), findsNothing);

    // Mở bottom sheet chọn quyền riêng tư
    expect(find.text('Công khai'), findsOneWidget);
    await tester.tap(find.byKey(const Key('create_post_visibility_pill')));
    await tester.pumpAndSettle();

    expect(find.text('Ai có thể xem bài viết này?'), findsOneWidget);
    await tester.tap(find.text('Bạn bè'));
    await tester.pumpAndSettle();

    expect(find.text('Bạn bè'), findsOneWidget);
  });
}
