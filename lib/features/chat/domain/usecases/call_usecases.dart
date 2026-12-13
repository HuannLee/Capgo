import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/call_entities.dart';
import '../repositories/call_repository.dart';

class StartCallUseCase {
  final CallRepository _repository;
  const StartCallUseCase(this._repository);

  Future<Either<Failure, CallSessionEntity>> call({
    required String conversationId,
    required String conversationTitle,
    required String initiatorId,
    required List<String> participantIds,
  }) async {
    if (conversationId.trim().isEmpty) {
      return const Left(
        ValidationFailure('Không xác định được phòng trò chuyện để gọi.'),
      );
    }
    return _repository.startCall(
      conversationId: conversationId.trim(),
      conversationTitle:
          conversationTitle.trim().isEmpty ? 'Cuộc gọi nhóm' : conversationTitle.trim(),
      initiatorId: initiatorId.trim().isEmpty ? 'local-user' : initiatorId.trim(),
      participantIds: participantIds,
    );
  }
}

class EndCallUseCase {
  final CallRepository _repository;
  const EndCallUseCase(this._repository);

  Future<Either<Failure, CallSessionEntity>> call({
    required String sessionId,
    required int durationSeconds,
    required List<String> participantIds,
  }) async {
    if (sessionId.trim().isEmpty) {
      return const Left(
        ValidationFailure('Không tìm thấy phiên cuộc gọi để kết thúc.'),
      );
    }
    return _repository.endCall(
      sessionId: sessionId.trim(),
      durationSeconds: durationSeconds < 0 ? 0 : durationSeconds,
      participantIds: participantIds,
    );
  }
}

class RateCallUseCase {
  final CallRepository _repository;
  const RateCallUseCase(this._repository);

  Future<Either<Failure, CallSessionEntity>> call({
    required String sessionId,
    required int rating,
    String? feedback,
  }) async {
    if (sessionId.trim().isEmpty) {
      return const Left(
        ValidationFailure('Không tìm thấy phiên cuộc gọi để đánh giá.'),
      );
    }
    if (rating < 1 || rating > 5) {
      return const Left(
        ValidationFailure('Đánh giá chất lượng cuộc gọi phải từ 1 đến 5 sao.'),
      );
    }
    return _repository.rateCall(
      sessionId: sessionId.trim(),
      rating: rating,
      feedback: feedback?.trim(),
    );
  }
}

class GetCallHistoryUseCase {
  final CallRepository _repository;
  const GetCallHistoryUseCase(this._repository);

  Future<Either<Failure, List<CallSessionEntity>>> call(
    String conversationId,
  ) {
    return _repository.getCallHistory(conversationId.trim());
  }
}
