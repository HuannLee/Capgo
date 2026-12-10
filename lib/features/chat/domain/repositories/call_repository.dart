import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/call_entities.dart';

abstract class CallRepository {
  Future<Either<Failure, CallSessionEntity>> startCall({
    required String conversationId,
    required String conversationTitle,
    required String initiatorId,
    required List<String> participantIds,
  });

  Future<Either<Failure, CallSessionEntity>> endCall({
    required String sessionId,
    required int durationSeconds,
    required List<String> participantIds,
  });

  Future<Either<Failure, CallSessionEntity>> rateCall({
    required String sessionId,
    required int rating,
    String? feedback,
  });

  Future<Either<Failure, List<CallSessionEntity>>> getCallHistory(
    String conversationId,
  );
}
