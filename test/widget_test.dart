import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/features/testing_states/presentation/screens/testing_states_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('TestingStatesScreen hiển thị skeleton và empty state',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const TestingStatesScreen(),
      ),
    );

    expect(find.text('Tình huống kiểm thử (09)'), findsOneWidget);
    expect(find.text('Chưa có cuộc trò chuyện nào'), findsOneWidget);
  });
}
