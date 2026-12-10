import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/features/chat/domain/entities/chat_entities.dart';
import 'package:capgo/features/chat/domain/repositories/chat_repository.dart';
import 'package:capgo/features/chat/domain/usecases/chat_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockChatRepository extends Mock implements ChatRepository {}

void main() {
  late MockChatRepository mockRepo;
  late CreateGroupUseCase createGroup;
  late CreatePollUseCase createPoll;
  late SendMessageUseCase sendMessage;

  setUp(() {
    mockRepo = MockChatRepository();
    createGroup = CreateGroupUseCase(mockRepo);
    createPoll = CreatePollUseCase(mockRepo);
    sendMessage = SendMessageUseCase(mockRepo);
  });

  const tPeer = FriendPeerEntity(
    id: 'fp-1',
    peerId: 'peer-1',
    fullName: 'Minh Anh',
    username: 'minhanh',
    className: 'CNTT 24A',
    major: 'CNTT',
    status: 'accepted',
    direction: 'none',
  );

  test('CreateGroupUseCase trả ValidationFailure khi thiếu tên hoặc thành viên',
      () async {
    final resEmptyName = await createGroup(
      name: '  ',
      members: const [tPeer],
      creatorId: 'u1',
      creatorName: 'An',
    );
    final resNoMember = await createGroup(
      name: 'Nhóm UI/UX',
      members: const [],
      creatorId: 'u1',
      creatorName: 'An',
    );

    expect(resEmptyName, isA<Left<Failure, ConversationEntity>>());
    expect(resNoMember, isA<Left<Failure, ConversationEntity>>());
    verifyZeroInteractions(mockRepo);
  });

  test('CreatePollUseCase yêu cầu ít nhất 2 phương án hợp lệ', () async {
    final res = await createPoll(
      conversationId: 'c1',
      creatorName: 'Nguyễn An',
      question: 'Học ở đâu?',
      optionTexts: const ['Thư viện', '   '],
    );

    expect(res, isA<Left<Failure, GroupPollEntity>>());
    verifyZeroInteractions(mockRepo);
  });

  test('SendMessageUseCase gọi repository khi nội dung hợp lệ', () async {
    final tMsg = ChatMessageEntity(
      id: 'm1',
      conversationId: 'c1',
      senderId: 'u1',
      senderName: 'Nguyễn An',
      content: 'Hẹn 14h nhé!',
      createdAt: DateTime(2026, 12, 10),
    );
    when(
      () => mockRepo.sendMessage(
        conversationId: 'c1',
        senderId: 'u1',
        senderName: 'Nguyễn An',
        content: 'Hẹn 14h nhé!',
        messageType: 'text',
        mediaUrls: const [],
        fileName: null,
        fileSizeBytes: null,
        scheduledAt: null,
      ),
    ).thenAnswer((_) async => Right(tMsg));

    final res = await sendMessage(
      conversationId: 'c1',
      senderId: 'u1',
      senderName: 'Nguyễn An',
      content: '  Hẹn 14h nhé!  ',
    );

    expect(res, Right(tMsg));
  });
}
