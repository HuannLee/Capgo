import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/features/chat/presentation/screens/video_call_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'VideoCallScreen chuyển mượt qua 03.07 -> 03.08 -> 03.09 -> 03.12',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const VideoCallScreen(
            conversationId: 'conv-1',
            enableNativeWebRtc: false,
          ),
        ),
      ),
    );
    await tester.pump();

    // 03.07 Ringing / Pre-call preview
    expect(find.text('Đang đổ chuông...'), findsOneWidget);
    expect(find.text('Vào phòng gọi ngay'), findsOneWidget);
    expect(find.text('Hủy cuộc gọi'), findsOneWidget);

    // Chuyển sang 03.08 Incoming Call
    await tester.tap(find.text('Thử màn hình cuộc gọi đến'));
    await tester.pump();
    expect(find.text('Cuộc gọi video nhóm đến'), findsOneWidget);
    expect(find.text('Tham gia'), findsOneWidget);
    expect(find.text('Từ chối'), findsOneWidget);

    // Bấm Tham gia -> 03.09 Active Group Call Grid
    await tester.tap(find.text('Tham gia'));
    await tester.pump();
    expect(find.text('Đang nói'), findsOneWidget);
    expect(find.byKey(const Key('call_end_button')), findsOneWidget);

    // Bấm Rời -> 03.12 Call Ended & Rating
    await tester.tap(find.byKey(const Key('call_end_button')));
    await tester.pump();
    expect(find.text('Cuộc gọi đã kết thúc'), findsOneWidget);
    expect(find.text('Đánh giá chất lượng cuộc gọi'), findsOneWidget);
    expect(find.text('Gọi lại'), findsOneWidget);
    expect(find.text('Về nhóm chat'), findsOneWidget);
  });
}
