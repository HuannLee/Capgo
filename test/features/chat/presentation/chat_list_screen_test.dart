import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/features/chat/presentation/screens/chat_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ChatListScreen hiển thị đầy đủ tiêu đề và 3 chip lọc Figma',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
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
  });
}
