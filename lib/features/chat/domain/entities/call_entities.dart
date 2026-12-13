import 'package:equatable/equatable.dart';

class CallParticipantEntity extends Equatable {
  final String id;
  final String fullName;
  final String className;
  final bool isLocal;
  final bool isMuted;
  final bool isCameraOn;
  final bool isSpeaking;
  final bool isHost;
  final bool isOnline;

  const CallParticipantEntity({
    required this.id,
    required this.fullName,
    this.className = 'VKU',
    this.isLocal = false,
    this.isMuted = false,
    this.isCameraOn = true,
    this.isSpeaking = false,
    this.isHost = false,
    this.isOnline = true,
  });

  CallParticipantEntity copyWith({
    bool? isMuted,
    bool? isCameraOn,
    bool? isSpeaking,
    bool? isHost,
    bool? isOnline,
  }) {
    return CallParticipantEntity(
      id: id,
      fullName: fullName,
      className: className,
      isLocal: isLocal,
      isMuted: isMuted ?? this.isMuted,
      isCameraOn: isCameraOn ?? this.isCameraOn,
      isSpeaking: isSpeaking ?? this.isSpeaking,
      isHost: isHost ?? this.isHost,
      isOnline: isOnline ?? this.isOnline,
    );
  }

  @override
  List<Object?> get props => [
        id,
        fullName,
        className,
        isLocal,
        isMuted,
        isCameraOn,
        isSpeaking,
        isHost,
        isOnline,
      ];
}

class CallSessionEntity extends Equatable {
  final String id;
  final String conversationId;
  final String conversationTitle;
  final String initiatorId;
  final String status; // ringing | incoming | active | ended | missed
  final List<String> participantIds;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationSeconds;
  final int? qualityRating;
  final String? ratingFeedback;

  const CallSessionEntity({
    required this.id,
    required this.conversationId,
    required this.conversationTitle,
    required this.initiatorId,
    required this.status,
    this.participantIds = const [],
    required this.startedAt,
    this.endedAt,
    this.durationSeconds = 0,
    this.qualityRating,
    this.ratingFeedback,
  });

  CallSessionEntity copyWith({
    String? status,
    List<String>? participantIds,
    DateTime? endedAt,
    int? durationSeconds,
    int? qualityRating,
    String? ratingFeedback,
  }) {
    return CallSessionEntity(
      id: id,
      conversationId: conversationId,
      conversationTitle: conversationTitle,
      initiatorId: initiatorId,
      status: status ?? this.status,
      participantIds: participantIds ?? this.participantIds,
      startedAt: startedAt,
      endedAt: endedAt ?? this.endedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      qualityRating: qualityRating ?? this.qualityRating,
      ratingFeedback: ratingFeedback ?? this.ratingFeedback,
    );
  }

  @override
  List<Object?> get props => [
        id,
        conversationId,
        conversationTitle,
        initiatorId,
        status,
        participantIds,
        startedAt,
        endedAt,
        durationSeconds,
        qualityRating,
        ratingFeedback,
      ];
}
