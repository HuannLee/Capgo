import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/core/widgets/paper_card.dart';
import 'package:capgo/features/feed/domain/entities/feed_entities.dart';
import 'package:capgo/features/feed/presentation/controllers/feed_controller.dart';
import 'package:capgo/features/feed/presentation/screens/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNotificationsController extends NotificationsController {
  final NotificationsState _initial;
  _FakeNotificationsController(this._initial);

  @override
  NotificationsState build() => _initial;

  @override
  Future<void> load() async {}
}

void main() {
  testWidgets(
      'NotificationsScreen renders segmented filter, full-width grouped rows without PaperCard, and semantic icons',
      (tester) async {
    final now = DateTime.now();
    final items = [
      AppNotification(
        id: 'n1',
        type: 'like',
        title: 'Quang Duy đã thích bài viết của bạn',
        body: 'Prototype giao diện CapGo mới',
        targetRoute: '/feed/comments/p1',
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 5)),
      ),
      AppNotification(
        id: 'n2',
        type: 'comment',
        title: 'Minh Anh đã bình luận bài viết của bạn',
        body: 'Màu Paper & Coffee dịu mắt quá!',
        targetRoute: '/feed/comments/p1',
        isRead: false,
        createdAt: now.subtract(const Duration(minutes: 12)),
      ),
      AppNotification(
        id: 'n3',
        type: 'message',
        title: 'Tin nhắn mới từ Quang Duy',
        body: 'Tối nay test app nhé',
        targetRoute: '/chat/room/c1',
        isRead: true,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationsControllerProvider.overrideWith(
            () => _FakeNotificationsController(
              NotificationsState(items: items),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const NotificationsScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(PaperCard), findsNothing);
    expect(find.text('Thông báo'), findsOneWidget);
    expect(find.text('Đọc tất cả'), findsOneWidget);
    expect(find.text('Tất cả'), findsOneWidget);
    expect(find.text('Chưa đọc'), findsOneWidget);
    expect(find.text('Đã đọc'), findsOneWidget);
    expect(find.text('HÔM NAY'), findsOneWidget);
    expect(find.text('TRƯỚC ĐÓ'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    expect(find.byIcon(Icons.mode_comment_outlined), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsOneWidget);
  });
}
