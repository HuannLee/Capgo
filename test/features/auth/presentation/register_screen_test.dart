import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/features/auth/presentation/screens/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'RegisterScreen omits University input and requires VKU Major selection',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Trường đang theo học *'), findsNothing);
    expect(find.text('Ngành học tại VKU *'), findsOneWidget);
    expect(find.text('Chọn ngành học của bạn'), findsOneWidget);

    await tester.tap(find.text('Chọn ngành học của bạn'));
    await tester.pumpAndSettle();

    expect(find.text('An toàn thông tin').last, findsOneWidget);
    expect(find.text('Trí tuệ nhân tạo').last, findsOneWidget);
  });
}
