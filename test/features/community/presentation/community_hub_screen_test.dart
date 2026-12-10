import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/features/community/presentation/screens/community_hub_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'CommunityHubScreen hiển thị đầy đủ tiêu đề Figma, 4 lối tắt và 3 tab lọc',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const CommunityHubScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Cộng đồng & Đời sống'), findsOneWidget);
    expect(find.text('Bạn muốn cùng ai học điều mới?'), findsOneWidget);
    expect(find.text('Sự kiện QR'), findsOneWidget);
    expect(find.text('Bản đồ VKU'), findsOneWidget);
    expect(find.text('Phòng tự học'), findsOneWidget);
    expect(find.text('Đồ thất lạc'), findsOneWidget);
    expect(find.text('Dành cho bạn'), findsOneWidget);
    expect(find.text('Học thuật'), findsOneWidget);
    expect(find.text('Sở thích'), findsOneWidget);
  });
}
