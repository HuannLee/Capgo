import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../data/datasources/webrtc_signaling_service.dart';
import '../../domain/entities/call_entities.dart';
import '../../domain/entities/chat_entities.dart';
import '../../domain/usecases/call_usecases.dart';
import '../../domain/usecases/chat_usecases.dart';

enum CallPhase { ringing, incoming, active, ended }

class CallScreenArgs extends Equatable {
  final String conversationId;
  final String initialMode; // outgoing | incoming
  final bool enableNativeWebRtc;
  final String localUserId;
  final String localUserName;
  final String localClassName;

  const CallScreenArgs({
    required this.conversationId,
    this.initialMode = 'outgoing',
    this.enableNativeWebRtc = true,
    this.localUserId = 'local-user',
    this.localUserName = 'Bạn',
    this.localClassName = 'CNTT 24A',
  });

  @override
  List<Object?> get props => [
        conversationId,
        initialMode,
        enableNativeWebRtc,
        localUserId,
        localUserName,
        localClassName,
      ];
}

class CallState {
  final CallPhase phase;
  final String conversationId;
  final String conversationTitle;
  final CallSessionEntity? session;
  final List<CallParticipantEntity> participants;
  final bool isMicOn;
  final bool isCameraOn;
  final bool isFrontCamera;
  final bool isSpeakerOn;
  final int durationSeconds;
  final String webrtcStatusLabel;
  final bool localMediaReady;
  final bool hasRemoteStream;
  final int selectedRating;
  final String ratingNote;
  final bool ratingSaved;
  final Set<String> invitedPeerIds;
  final String? errorMessage;

  const CallState({
    this.phase = CallPhase.ringing,
    required this.conversationId,
    this.conversationTitle = 'Cuộc gọi nhóm CapGo',
    this.session,
    this.participants = const [],
    this.isMicOn = true,
    this.isCameraOn = true,
    this.isFrontCamera = true,
    this.isSpeakerOn = true,
    this.durationSeconds = 0,
    this.webrtcStatusLabel = 'Đang chuẩn bị kết nối...',
    this.localMediaReady = false,
    this.hasRemoteStream = false,
    this.selectedRating = 0,
    this.ratingNote = '',
    this.ratingSaved = false,
    this.invitedPeerIds = const {},
    this.errorMessage,
  });

  String get formattedDuration {
    final mins = (durationSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (durationSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  CallState copyWith({
    CallPhase? phase,
    String? conversationTitle,
    CallSessionEntity? session,
    List<CallParticipantEntity>? participants,
    bool? isMicOn,
    bool? isCameraOn,
    bool? isFrontCamera,
    bool? isSpeakerOn,
    int? durationSeconds,
    String? webrtcStatusLabel,
    bool? localMediaReady,
    bool? hasRemoteStream,
    int? selectedRating,
    String? ratingNote,
    bool? ratingSaved,
    Set<String>? invitedPeerIds,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CallState(
      phase: phase ?? this.phase,
      conversationId: conversationId,
      conversationTitle: conversationTitle ?? this.conversationTitle,
      session: session ?? this.session,
      participants: participants ?? this.participants,
      isMicOn: isMicOn ?? this.isMicOn,
      isCameraOn: isCameraOn ?? this.isCameraOn,
      isFrontCamera: isFrontCamera ?? this.isFrontCamera,
      isSpeakerOn: isSpeakerOn ?? this.isSpeakerOn,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      webrtcStatusLabel: webrtcStatusLabel ?? this.webrtcStatusLabel,
      localMediaReady: localMediaReady ?? this.localMediaReady,
      hasRemoteStream: hasRemoteStream ?? this.hasRemoteStream,
      selectedRating: selectedRating ?? this.selectedRating,
      ratingNote: ratingNote ?? this.ratingNote,
      ratingSaved: ratingSaved ?? this.ratingSaved,
      invitedPeerIds: invitedPeerIds ?? this.invitedPeerIds,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CallController
    extends AutoDisposeFamilyNotifier<CallState, CallScreenArgs> {
  final WebRtcSignalingService signaling = WebRtcSignalingService();
  Timer? _durationTimer;
  bool _disposed = false;

  @override
  CallState build(CallScreenArgs arg) {
    ref.onDispose(() {
      _disposed = true;
      _stopTimers();
      signaling.leaveAndDispose();
    });

    final initialPhase =
        arg.initialMode == 'incoming' ? CallPhase.incoming : CallPhase.ringing;
    final defaultParticipants = _buildInitialParticipants(arg);

    Future.microtask(() => _bootstrap(arg));

    return CallState(
      phase: initialPhase,
      conversationId: arg.conversationId,
      participants: defaultParticipants,
    );
  }

  List<CallParticipantEntity> _buildInitialParticipants(CallScreenArgs arg) {
    return [
      CallParticipantEntity(
        id: arg.localUserId,
        fullName: arg.localUserName.isEmpty ? 'Bạn' : arg.localUserName,
        className: arg.localClassName,
        isLocal: true,
        isHost: arg.initialMode != 'incoming',
        isSpeaking: true,
      ),
      const CallParticipantEntity(
        id: 'peer-minhanh',
        fullName: 'Minh Anh',
        className: '24ITB',
        isSpeaking: false,
      ),
      const CallParticipantEntity(
        id: 'peer-giabao',
        fullName: 'Gia Bảo',
        className: '24ITB',
        isMuted: true,
        isCameraOn: false,
      ),
    ];
  }

  Future<void> _bootstrap(CallScreenArgs arg) async {
    String convTitle = 'Nhóm đồ án UI/UX';
    List<CallParticipantEntity> loadedParticipants = _buildInitialParticipants(arg);

    if (sl.isRegistered<ManageGroupUseCase>()) {
      final convRes = await sl<ManageGroupUseCase>().getGroup(arg.conversationId);
      convRes.fold((_) {}, (conv) {
        if (conv != null) {
          convTitle = conv.title;
        }
      });

      final membersRes =
          await sl<ManageGroupUseCase>().getMembers(arg.conversationId);
      membersRes.fold((_) {}, (members) {
        final active = members.where((m) => m.status == 'active').toList();
        if (active.isNotEmpty) {
          loadedParticipants = [
            CallParticipantEntity(
              id: arg.localUserId,
              fullName: arg.localUserName.isEmpty ? 'Bạn' : arg.localUserName,
              className: arg.localClassName,
              isLocal: true,
              isHost: arg.initialMode != 'incoming',
              isSpeaking: true,
            ),
            for (final m in active.where((m) => m.userId != arg.localUserId))
              CallParticipantEntity(
                id: m.userId,
                fullName: m.fullName,
                className: m.className,
                isHost: m.role == 'admin',
              ),
          ];
        }
      });
    }

    if (_disposed) return;

    bool mediaReady = false;
    if (arg.enableNativeWebRtc) {
      mediaReady = await signaling.initialize(
        audio: state.isMicOn,
        video: state.isCameraOn,
      );
    }

    if (_disposed) return;

    state = state.copyWith(
      conversationTitle: convTitle,
      participants: loadedParticipants,
      localMediaReady: mediaReady,
      webrtcStatusLabel: mediaReady
          ? 'Camera & Mic cục bộ sẵn sàng'
          : (arg.enableNativeWebRtc
              ? 'Chế độ Loopback (Không tìm thấy camera)'
              : 'Chế độ giả lập Loopback'),
    );
  }

  void simulateIncoming() {
    _stopTimers();
    state = state.copyWith(
      phase: CallPhase.incoming,
      webrtcStatusLabel: 'Đang có cuộc gọi đến...',
    );
  }

  Future<void> acceptCall() async {
    _stopTimers();
    CallSessionEntity? persistedSession;
    if (sl.isRegistered<StartCallUseCase>()) {
      final res = await sl<StartCallUseCase>()(
        conversationId: state.conversationId,
        conversationTitle: state.conversationTitle,
        initiatorId: arg.localUserId,
        participantIds: state.participants.map((p) => p.id).toList(),
      );
      res.fold((_) {}, (s) => persistedSession = s);
    }

    if (_disposed) return;

    state = state.copyWith(
      phase: CallPhase.active,
      session: persistedSession,
      durationSeconds: 0,
      selectedRating: 0,
      ratingSaved: false,
      webrtcStatusLabel: arg.enableNativeWebRtc
          ? 'Đang kết nối WebRTC...'
          : 'Đang gọi (Loopback Demo)',
    );

    _startDurationTimer();

    if (arg.enableNativeWebRtc) {
      await signaling.joinSignalingRoom(
        conversationId: state.conversationId,
        localUserId: arg.localUserId,
        isInitiator: arg.initialMode != 'incoming',
        onStatus: (status) {
          if (!_disposed) {
            state = state.copyWith(webrtcStatusLabel: status);
          }
        },
        onRemoteStreamChanged: (hasRemote) {
          if (!_disposed) {
            state = state.copyWith(hasRemoteStream: hasRemote);
          }
        },
        onRemoteHangup: () {
          if (!_disposed && state.phase == CallPhase.active) {
            state = state.copyWith(
              webrtcStatusLabel: 'Bạn học vừa rời cuộc gọi',
            );
          }
        },
      );
    }
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed || state.phase != CallPhase.active) {
        timer.cancel();
        return;
      }
      final nextSec = state.durationSeconds + 1;
      List<CallParticipantEntity> updatedParticipants = state.participants;
      if (nextSec % 4 == 0 && state.participants.length > 1) {
        final speakerIndex = (nextSec ~/ 4) % state.participants.length;
        updatedParticipants = [
          for (var i = 0; i < state.participants.length; i++)
            state.participants[i].copyWith(
              isSpeaking: i == speakerIndex && !state.participants[i].isMuted,
            ),
        ];
      }
      state = state.copyWith(
        durationSeconds: nextSec,
        participants: updatedParticipants,
      );
    });
  }

  void _stopTimers() {
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  Future<void> toggleMic() async {
    final next = !state.isMicOn;
    if (arg.enableNativeWebRtc) {
      await signaling.setAudioEnabled(next);
    }
    if (_disposed) return;
    state = state.copyWith(
      isMicOn: next,
      participants: [
        for (final p in state.participants)
          p.isLocal ? p.copyWith(isMuted: !next, isSpeaking: next) : p,
      ],
    );
  }

  Future<void> toggleCamera() async {
    final next = !state.isCameraOn;
    if (arg.enableNativeWebRtc) {
      await signaling.setVideoEnabled(next);
    }
    if (_disposed) return;
    state = state.copyWith(
      isCameraOn: next,
      localMediaReady: signaling.localMediaReady,
      participants: [
        for (final p in state.participants)
          p.isLocal ? p.copyWith(isCameraOn: next) : p,
      ],
    );
  }

  Future<void> switchCamera() async {
    if (arg.enableNativeWebRtc) {
      await signaling.switchCamera();
    }
    if (_disposed) return;
    state = state.copyWith(isFrontCamera: !state.isFrontCamera);
  }

  void toggleSpeaker() {
    state = state.copyWith(isSpeakerOn: !state.isSpeakerOn);
  }

  void invitePeer(FriendPeerEntity peer) {
    final alreadyInCall =
        state.participants.any((p) => p.id == peer.peerId || p.fullName == peer.fullName);
    final updatedInvited = {...state.invitedPeerIds, peer.peerId};
    if (alreadyInCall) {
      state = state.copyWith(invitedPeerIds: updatedInvited);
      return;
    }

    final newParticipant = CallParticipantEntity(
      id: peer.peerId,
      fullName: peer.fullName,
      className: peer.className,
      isLocal: false,
      isMuted: false,
      isCameraOn: true,
    );
    state = state.copyWith(
      invitedPeerIds: updatedInvited,
      participants: [...state.participants, newParticipant],
    );
  }

  Future<void> replyWithMessageAndDecline(String replyText) async {
    final text = replyText.trim();
    if (text.isNotEmpty && sl.isRegistered<SendMessageUseCase>()) {
      await sl<SendMessageUseCase>()(
        conversationId: state.conversationId,
        senderId: arg.localUserId,
        senderName: arg.localUserName.isEmpty ? 'Nguyễn An' : arg.localUserName,
        content: text,
      );
    }
    _stopTimers();
    await signaling.leaveAndDispose();
  }

  Future<void> endCall() async {
    _stopTimers();
    final currentSession = state.session;
    CallSessionEntity? endedSession = currentSession?.copyWith(
      status: 'ended',
      endedAt: DateTime.now(),
      durationSeconds: state.durationSeconds,
      participantIds: state.participants.map((p) => p.id).toList(),
    );

    if (currentSession != null && sl.isRegistered<EndCallUseCase>()) {
      final res = await sl<EndCallUseCase>()(
        sessionId: currentSession.id,
        durationSeconds: state.durationSeconds,
        participantIds: state.participants.map((p) => p.id).toList(),
      );
      res.fold((_) {}, (s) => endedSession = s);
    }

    if (arg.enableNativeWebRtc) {
      await signaling.leaveAndDispose();
    }

    if (_disposed) return;

    state = state.copyWith(
      phase: CallPhase.ended,
      session: endedSession,
    );
  }

  void setRating(int stars, {String? note}) {
    state = state.copyWith(
      selectedRating: stars,
      ratingNote: note ?? state.ratingNote,
      clearError: true,
    );
  }

  Future<bool> submitRating() async {
    if (state.selectedRating < 1 || state.selectedRating > 5) {
      state = state.copyWith(
        errorMessage: 'Vui lòng chọn số sao từ 1 đến 5.',
      );
      return false;
    }

    final currentSession = state.session;
    if (currentSession != null && sl.isRegistered<RateCallUseCase>()) {
      final res = await sl<RateCallUseCase>()(
        sessionId: currentSession.id,
        rating: state.selectedRating,
        feedback: state.ratingNote,
      );
      return res.fold(
        (f) {
          state = state.copyWith(errorMessage: f.message);
          return false;
        },
        (updated) {
          state = state.copyWith(session: updated, ratingSaved: true);
          return true;
        },
      );
    }

    state = state.copyWith(ratingSaved: true);
    return true;
  }

  Future<void> callAgain() async {
    _stopTimers();
    if (arg.enableNativeWebRtc) {
      await signaling.initialize(audio: state.isMicOn, video: state.isCameraOn);
    }
    if (_disposed) return;
    state = state.copyWith(
      phase: CallPhase.ringing,
      durationSeconds: 0,
      selectedRating: 0,
      ratingNote: '',
      ratingSaved: false,
      localMediaReady: signaling.localMediaReady,
      webrtcStatusLabel: 'Đang gọi lại...',
    );
  }
}

final callControllerProvider =
    NotifierProvider.autoDispose.family<CallController, CallState, CallScreenArgs>(
  CallController.new,
);
