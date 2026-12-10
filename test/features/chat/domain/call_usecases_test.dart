import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/features/chat/domain/entities/call_entities.dart';
import 'package:capgo/features/chat/domain/repositories/call_repository.dart';
import 'package:capgo/features/chat/domain/usecases/call_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockCallRepository extends Mock implements CallRepository {}

void main() {
  late MockCallRepository mockRepo;
  late StartCallUseCase startCall;
  late EndCallUseCase endCall;
  late RateCallUseCase rateCall;

  setUp(() {
    mockRepo = MockCallRepository();
    startCall = StartCallUseCase(mockRepo);
    endCall = EndCallUseCase(mockRepo);
    rateCall = RateCallUseCase(mockRepo);
  });

  final tSession = CallSessionEntity(
    id: 'call-1',
    conversationId: 'conv-1',
    conversationTitle: 'Nhóm UI/UX',
    initiatorId: 'u-1',
    status: 'active',
    participantIds: const ['u-1', 'u-2'],
    startedAt: DateTime(2026, 12, 10, 14, 0),
  );

  test('StartCallUseCase từ chối khi conversationId rỗng', () async {
    final res = await startCall(
      conversationId: '   ',
      conversationTitle: 'Nhóm UI/UX',
      initiatorId: 'u-1',
      participantIds: const ['u-1'],
    );

    expect(res, isA<Left<Failure, CallSessionEntity>>());
    verifyZeroInteractions(mockRepo);
  });

  test('StartCallUseCase khởi tạo phiên gọi hợp lệ qua repository', () async {
    when(
      () => mockRepo.startCall(
        conversationId: 'conv-1',
        conversationTitle: 'Nhóm UI/UX',
        initiatorId: 'u-1',
        participantIds: const ['u-1', 'u-2'],
      ),
    ).thenAnswer((_) async => Right(tSession));

    final res = await startCall(
      conversationId: 'conv-1',
      conversationTitle: 'Nhóm UI/UX',
      initiatorId: 'u-1',
      participantIds: const ['u-1', 'u-2'],
    );

    expect(res, Right<Failure, CallSessionEntity>(tSession));
  });

  test('RateCallUseCase từ chối số sao ngoài khoảng 1..5', () async {
    final low = await rateCall(sessionId: 'call-1', rating: 0);
    final high = await rateCall(sessionId: 'call-1', rating: 6);

    expect(low, isA<Left<Failure, CallSessionEntity>>());
    expect(high, isA<Left<Failure, CallSessionEntity>>());
    verifyZeroInteractions(mockRepo);
  });

  test('RateCallUseCase lưu đánh giá 5 sao hợp lệ', () async {
    final rated = tSession.copyWith(qualityRating: 5, ratingFeedback: 'Âm thanh rõ');
    when(
      () => mockRepo.rateCall(
        sessionId: 'call-1',
        rating: 5,
        feedback: 'Âm thanh rõ',
      ),
    ).thenAnswer((_) async => Right(rated));

    final res = await rateCall(
      sessionId: 'call-1',
      rating: 5,
      feedback: ' Âm thanh rõ ',
    );

    expect(res, Right<Failure, CallSessionEntity>(rated));
  });

  test('EndCallUseCase chuẩn hóa thời lượng âm về 0 giây', () async {
    final ended = tSession.copyWith(status: 'ended', durationSeconds: 0);
    when(
      () => mockRepo.endCall(
        sessionId: 'call-1',
        durationSeconds: 0,
        participantIds: const ['u-1'],
      ),
    ).thenAnswer((_) async => Right(ended));

    final res = await endCall(
      sessionId: 'call-1',
      durationSeconds: -12,
      participantIds: const ['u-1'],
    );

    expect(res, Right<Failure, CallSessionEntity>(ended));
    verify(
      () => mockRepo.endCall(
        sessionId: 'call-1',
        durationSeconds: 0,
        participantIds: const ['u-1'],
      ),
    ).called(1);
  });
}
