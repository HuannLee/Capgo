import 'package:capgo/core/services/avatar_cache_controller.dart';
import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/core/widgets/user_avatar.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/features/chat/domain/entities/chat_entities.dart';
import 'package:capgo/features/chat/presentation/controllers/chat_controller.dart';
import 'package:capgo/features/chat/presentation/screens/chat_room_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthController extends AuthController {
  final UserProfile _user;
  _FakeAuthController(this._user);

  @override
  AuthState build() => AuthState(user: _user);
}

class _FakeFriendsController extends FriendsController {
  final FriendsState _initial;
  _FakeFriendsController(this._initial);

  @override
  FriendsState build() => _initial;
}

class _FakeAvatarCacheController extends AvatarCacheController {
  @override
  Map<String, String> build() => const {};
}

class _FakeChatRoomController extends ChatRoomController {
  final ChatRoomState _initial;
  String? lastSentContent;
  String? lastPinnedSummary;

  _FakeChatRoomController(this._initial);

  @override
  ChatRoomState build(String arg) => _initial;

  @override
  Future<void> sendMessage({
    required String senderId,
    required String senderName,
    required String content,
    String messageType = 'text',
    List<String> mediaUrls = const [],
    String? fileName,
    int? fileSizeBytes,
  }) async {
    lastSentContent = content;
    final created = ChatMessageEntity(
      id: 'new-msg',
      conversationId: arg,
      senderId: senderId,
      senderName: senderName,
      content: content,
      messageType: messageType,
      mediaUrls: mediaUrls,
      fileName: fileName,
      fileSizeBytes: fileSizeBytes,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(messages: [...state.messages, created]);
  }

  @override
  Future<ChatMessageEntity?> sendAndPinSummary({
    required String senderId,
    required String senderName,
    required String summaryText,
  }) async {
    lastPinnedSummary = summaryText;
    final created = ChatMessageEntity(
      id: 'pinned-summary',
      conversationId: arg,
      senderId: senderId,
      senderName: senderName,
      content: summaryText,
      isPinned: true,
      pinCategory: 'decision',
      createdAt: DateTime.now(),
    );
    state = state.copyWith(messages: [...state.messages, created]);
    return created;
  }
}

void main() {
  const me = UserProfile(
    id: 'me-1',
    fullName: 'HuannLee',
    username: 'huanlv',
    email: 'huan@vku.udn.vn',
    studentId: '23IT.B061',
    className: '23GITB',
    major: 'Công nghệ thông tin',
    university: 'Đại học CNTT & TT Việt - Hàn (VKU)',
  );

  testWidgets(
      '1. Chat 1-1 hiển thị header, chip Hôm nay, tim nổi, avatar ở tin đầu cụm và gửi được tin mới',
      (tester) async {
    final now = DateTime.now();
    final fakeRoom = _FakeChatRoomController(
      ChatRoomState(
        conversation: ConversationEntity(
          id: 'conv-1',
          title: 'Quang Duy',
          isGroup: false,
          peerId: 'peer-duy',
          lastMessageText: 'Tin thứ 2',
          lastMessageAt: now,
        ),
        messages: [
          ChatMessageEntity(
            id: 'm1',
            conversationId: 'conv-1',
            senderId: 'peer-duy',
            senderName: 'Quang Duy',
            content: 'Tin nhắn đầu tiên trong cụm',
            likesCount: 2,
            isLiked: true,
            createdAt: now.subtract(const Duration(minutes: 4)),
          ),
          ChatMessageEntity(
            id: 'm2',
            conversationId: 'conv-1',
            senderId: 'peer-duy',
            senderName: 'Quang Duy',
            content: 'Tin nhắn thứ hai liên tiếp',
            createdAt: now.subtract(const Duration(minutes: 3)),
          ),
          ChatMessageEntity(
            id: 'm3',
            conversationId: 'conv-1',
            senderId: 'me-1',
            senderName: 'HuannLee',
            content: 'Okie mình nhận được rồi!',
            createdAt: now.subtract(const Duration(minutes: 1)),
          ),
        ],
      ),
    );

    final fakeFriends = _FakeFriendsController(
      const FriendsState(
        peers: [
          FriendPeerEntity(
            id: 'f1',
            peerId: 'peer-duy',
            fullName: 'Quang Duy',
            username: 'quangduy',
            className: '23GITB',
            major: 'Công nghệ thông tin',
            status: 'accepted',
            direction: 'none',
            isOnline: true,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(me)),
          friendsControllerProvider.overrideWith(() => fakeFriends),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
          chatRoomControllerProvider.overrideWith(() => fakeRoom),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ChatRoomScreen(conversationId: 'conv-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quang Duy'), findsOneWidget);
    expect(find.text('Đang hoạt động'), findsOneWidget);
    expect(find.text('Hôm nay'), findsOneWidget);
    expect(find.text('♥ 2'), findsOneWidget);

    // 1 LiveUserAvatar trên header + 1 LiveUserAvatar ở tin đầu cụm (tin thứ 2 không lặp avatar)
    final headerAvatar = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(LiveUserAvatar),
    );
    final listAvatars = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(LiveUserAvatar),
    );
    expect(headerAvatar, findsOneWidget);
    expect(listAvatars, findsOneWidget);

    final messageAvatarTop = tester.getTopLeft(listAvatars).dy;
    final firstMsgTop =
        tester.getTopLeft(find.text('Tin nhắn đầu tiên trong cụm')).dy;
    final secondMsgTop =
        tester.getTopLeft(find.text('Tin nhắn thứ hai liên tiếp')).dy;
    // Avatar cụm nằm ngang hàng với tin đầu tiên, cao hơn tin thứ hai
    expect((messageAvatarTop - firstMsgTop).abs(), lessThan(20));
    expect(messageAvatarTop, lessThan(secondMsgTop));

    await tester.enterText(find.byType(TextField), 'Chào Duy nhé!');
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pumpAndSettle();

    expect(fakeRoom.lastSentContent, 'Chào Duy nhé!');
    expect(find.text('Chào Duy nhé!'), findsOneWidget);
  });

  testWidgets(
      '2. Chat Nhóm hiển thị Tin đã ghim, thẻ tài liệu và mở Bottom Sheet Công cụ nhóm',
      (tester) async {
    final now = DateTime.now();
    final fakeRoom = _FakeChatRoomController(
      ChatRoomState(
        conversation: ConversationEntity(
          id: 'conv-grp',
          title: 'Nhóm Cross-Platform VKU',
          isGroup: true,
          lastMessageText: 'Đã gửi Prototype_CapGo_v3.pdf',
          lastMessageAt: now,
        ),
        messages: [
          ChatMessageEntity(
            id: 'g1',
            conversationId: 'conv-grp',
            senderId: 'peer-duy',
            senderName: 'Quang Duy',
            content: 'Mọi người kiểm tra bản prototype mới nha.',
            messageType: 'file',
            fileName: 'Prototype_CapGo_v3.pdf',
            fileSizeBytes: 1258291,
            isPinned: true,
            pinCategory: 'decision',
            createdAt: now.subtract(const Duration(minutes: 10)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(me)),
          friendsControllerProvider.overrideWith(
            () => _FakeFriendsController(const FriendsState()),
          ),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
          chatRoomControllerProvider.overrideWith(() => fakeRoom),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ChatRoomScreen(conversationId: 'conv-grp'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nhóm Cross-Platform VKU'), findsOneWidget);
    expect(find.text('Tin đã ghim'), findsOneWidget);
    expect(find.text('Quang Duy'), findsOneWidget);
    expect(find.text('Prototype_CapGo_v3.pdf'), findsOneWidget);

    await tester.tap(find.byTooltip('Công cụ nhóm').first);
    await tester.pumpAndSettle();

    expect(find.text('Công cụ nhóm'), findsOneWidget);
    expect(find.text('Bình chọn'), findsOneWidget);
    expect(find.text('Tin hẹn giờ'), findsOneWidget);
    expect(find.text('Thành viên'), findsOneWidget);
    expect(find.text('Tin đã ghim'), findsNWidgets(2));
    expect(find.text('Phân quyền'), findsOneWidget);
    expect(find.text('Kho ảnh & File'), findsOneWidget);
  });

  testWidgets('3. ChatRoomScreen hiển thị ổn định ở Dark Mode', (tester) async {
    final now = DateTime.now();
    final fakeRoom = _FakeChatRoomController(
      ChatRoomState(
        conversation: ConversationEntity(
          id: 'conv-dark',
          title: 'Trần Mỹ Linh',
          isGroup: false,
          peerId: 'peer-linh',
          lastMessageText: 'Hẹn mai gặp ở thư viện nhé',
          lastMessageAt: now,
        ),
        messages: [
          ChatMessageEntity(
            id: 'd1',
            conversationId: 'conv-dark',
            senderId: 'peer-linh',
            senderName: 'Trần Mỹ Linh',
            content: 'Hẹn mai gặp ở thư viện nhé',
            createdAt: now,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(me)),
          friendsControllerProvider.overrideWith(
            () => _FakeFriendsController(const FriendsState()),
          ),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
          chatRoomControllerProvider.overrideWith(() => fakeRoom),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ChatRoomScreen(conversationId: 'conv-dark'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Trần Mỹ Linh'), findsOneWidget);
    expect(find.text('Hẹn mai gặp ở thư viện nhé'), findsOneWidget);
  });

  testWidgets(
      '4. ChatRoomScreen hiện banner tin chưa đọc, mở sheet Tóm tắt gọn (bỏ label kỹ thuật/ghim) và giữ Lưu vào Lịch',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime.now();
    final fakeRoom = _FakeChatRoomController(
      ChatRoomState(
        initialUnreadCount: 3,
        conversation: ConversationEntity(
          id: 'conv-ai',
          title: 'Nhóm Đồ án VKU',
          isGroup: true,
          lastMessageText: 'Chiều thứ Sáu lúc 14:00 họp nhóm nhé',
          lastMessageAt: now,
        ),
        messages: [
          ChatMessageEntity(
            id: 'a1',
            conversationId: 'conv-ai',
            senderId: 'peer-1',
            senderName: 'Quang Duy',
            content: 'Mọi người chốt giao diện và nộp báo cáo trước 23:59 ngày 14/12 nhé.',
            isPinned: true,
            createdAt: now.subtract(const Duration(minutes: 20)),
          ),
          ChatMessageEntity(
            id: 'a2',
            conversationId: 'conv-ai',
            senderId: 'peer-2',
            senderName: 'Mỹ Linh',
            content: 'Chiều thứ Sáu lúc 14:00 họp nhóm ở thư viện VKU để test app.',
            createdAt: now.subtract(const Duration(minutes: 10)),
          ),
          ChatMessageEntity(
            id: 'a3',
            conversationId: 'conv-ai',
            senderId: 'peer-1',
            senderName: 'Quang Duy',
            content: 'ok',
            createdAt: now.subtract(const Duration(minutes: 5)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(me)),
          friendsControllerProvider.overrideWith(
            () => _FakeFriendsController(const FriendsState()),
          ),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
          chatRoomControllerProvider.overrideWith(() => fakeRoom),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ChatRoomScreen(conversationId: 'conv-ai'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tóm tắt 3 tin nhắn chưa đọc'), findsOneWidget);

    await tester.tap(find.text('Tóm tắt'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tóm tắt cuộc trò chuyện'), findsOneWidget);
    expect(find.text('TÓM TẮT'), findsOneWidget);
    expect(find.text('Lưu vào Lịch'), findsWidgets);

    // Đảm bảo đã loại bỏ hoàn toàn các nhãn kỹ thuật và nút ghim/sao chép thừa
    expect(find.text('100% Offline · Isolate'), findsNothing);
    expect(find.textContaining('Độ tin cậy'), findsNothing);
    expect(find.text('Sao chép'), findsNothing);
    expect(find.text('Ghim vào nhóm'), findsNothing);
    expect(find.textContaining('CHỈNH SỬA TRƯỚC KHI GHIM'), findsNothing);

    // Thử bấm Lưu vào Lịch -> chọn giờ -> hủy -> đóng dialog, không bị crash _dependents.isEmpty
    await tester.tap(find.text('Lưu vào Lịch').first);
    await tester.pumpAndSettle();
    expect(find.text('Xác nhận lưu vào Lịch học'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.schedule_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel').hitTestable().last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(find.text('Xác nhận lưu vào Lịch học'), findsNothing);
  });

  testWidgets(
      '5. ChatRoomScreen hiển thị 3 gợi ý trả lời nhanh Offline khi tin cuối từ đối phương và chạm để gửi',
      (tester) async {
    final now = DateTime.now();
    final fakeRoom = _FakeChatRoomController(
      ChatRoomState(
        conversation: ConversationEntity(
          id: 'conv-sr',
          title: 'Quang Duy',
          isGroup: false,
          peerId: 'peer-duy',
          lastMessageText: 'Đã chia sẻ tài liệu.',
          lastMessageAt: now,
        ),
        messages: [
          ChatMessageEntity(
            id: 'sr1',
            conversationId: 'conv-sr',
            senderId: 'peer-duy',
            senderName: 'Quang Duy',
            content: 'Đã chia sẻ tài liệu.',
            messageType: 'file',
            fileName: 'BaoCao_AI.pdf',
            createdAt: now,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _FakeAuthController(me)),
          friendsControllerProvider.overrideWith(
            () => _FakeFriendsController(const FriendsState()),
          ),
          avatarCacheProvider.overrideWith(_FakeAvatarCacheController.new),
          chatRoomControllerProvider.overrideWith(() => fakeRoom),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ChatRoomScreen(conversationId: 'conv-sr'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mình đã nhận file rồi nhé.'), findsOneWidget);
    await tester.tap(find.text('Mình đã nhận file rồi nhé.'));
    await tester.pumpAndSettle();

    expect(fakeRoom.lastSentContent, 'Mình đã nhận file rồi nhé.');
  });
}
