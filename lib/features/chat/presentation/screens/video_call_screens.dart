import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/call_entities.dart';
import '../../domain/entities/chat_entities.dart';
import '../controllers/call_controller.dart';
import '../controllers/chat_controller.dart';

/// Màn hình 03.07 – 03.12: Luồng gọi video nhóm WebRTC chuẩn Figma Paper & Coffee.
class VideoCallScreen extends ConsumerWidget {
  final String conversationId;
  final String initialMode;
  final bool enableNativeWebRtc;

  const VideoCallScreen({
    super.key,
    required this.conversationId,
    this.initialMode = 'outgoing',
    this.enableNativeWebRtc = true,
  });

  static const _canvasDark = Color(0xFF231E1A);
  static const _tileDark = Color(0xFF2F2823);
  static const _dockDark = Color(0xFF2C2520);
  static const _borderDark = Color(0xFF4A3F36);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final args = CallScreenArgs(
      conversationId: conversationId,
      initialMode: initialMode,
      enableNativeWebRtc: enableNativeWebRtc,
      localUserId: user?.id ?? 'local-user',
      localUserName: user?.fullName ?? 'Bạn',
      localClassName: user?.className ?? 'CNTT 24A',
    );
    final state = ref.watch(callControllerProvider(args));
    final ctrl = ref.read(callControllerProvider(args).notifier);

    return switch (state.phase) {
      CallPhase.ringing => _RingingPreviewView(
          state: state,
          ctrl: ctrl,
        ),
      CallPhase.incoming => _IncomingCallView(
          state: state,
          ctrl: ctrl,
        ),
      CallPhase.active => _ActiveGroupCallView(
          state: state,
          ctrl: ctrl,
        ),
      CallPhase.ended => _CallEndedView(
          state: state,
          ctrl: ctrl,
        ),
    };
  }
}

/// 03.07 - Đang đổ chuông & xem trước Camera/Mic
class _RingingPreviewView extends StatelessWidget {
  final CallState state;
  final CallController ctrl;

  const _RingingPreviewView({required this.state, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VideoCallScreen._canvasDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => context.pop(),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          state.conversationTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Đang đổ chuông...',
                          style: TextStyle(
                            color: Color(0xFFD2C3B3),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: VideoCallScreen._tileDark,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: VideoCallScreen._borderDark),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (state.localMediaReady && state.isCameraOn)
                        RTCVideoView(
                          ctrl.signaling.localRenderer,
                          mirror: state.isFrontCamera,
                          objectFit:
                              RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                        )
                      else
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                radius: 42,
                                backgroundColor:
                                    AppColors.primary.withValues(alpha: 0.25),
                                child: const Icon(
                                  Icons.videocam_off_outlined,
                                  size: 36,
                                  color: AppColors.creamHighlight,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                state.isCameraOn
                                    ? 'Xem trước camera cục bộ'
                                    : 'Camera đang tắt',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                state.webrtcStatusLabel,
                                style: const TextStyle(
                                  color: Color(0xFFBBA998),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.shield_outlined,
                                size: 14,
                                color: AppColors.success,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                state.webrtcStatusLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _DarkRoundControl(
                    icon: state.isMicOn ? Icons.mic : Icons.mic_off,
                    label: state.isMicOn ? 'Mic đang bật' : 'Đã tắt mic',
                    active: state.isMicOn,
                    onTap: ctrl.toggleMic,
                  ),
                  _DarkRoundControl(
                    icon: state.isCameraOn
                        ? Icons.videocam
                        : Icons.videocam_off,
                    label: state.isCameraOn ? 'Cam đang bật' : 'Đã tắt cam',
                    active: state.isCameraOn,
                    onTap: ctrl.toggleCamera,
                  ),
                  _DarkRoundControl(
                    icon: Icons.cameraswitch_outlined,
                    label: 'Đổi camera',
                    active: true,
                    onTap: ctrl.switchCamera,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                key: const Key('call_join_now_button'),
                onPressed: ctrl.acceptCall,
                icon: const Icon(Icons.video_call_rounded),
                label: const Text('Vào phòng gọi ngay'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: ctrl.simulateIncoming,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFE6D5C3),
                        side: const BorderSide(
                          color: VideoCallScreen._borderDark,
                        ),
                      ),
                      child: const Text('Thử màn hình cuộc gọi đến'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                      ),
                      child: const Text('Hủy cuộc gọi'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 03.08 - Cuộc gọi video đến + Trả lời bằng tin nhắn
class _IncomingCallView extends StatelessWidget {
  final CallState state;
  final CallController ctrl;

  const _IncomingCallView({required this.state, required this.ctrl});

  void _openQuickReplySheet(BuildContext context) {
    final customCtrl = TextEditingController();
    const presets = [
      'Mình vào sau 5 phút nhé',
      'Đang ở lớp, nhắn tin giúp mình',
      'Gọi lại sau nhé',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgMain,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Trả lời nhanh bằng tin nhắn',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (final msg in presets)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await ctrl.replyWithMessageAndDecline(msg);
                    if (context.mounted) context.pop();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bgWarm,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      msg,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: customCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Nhập lời nhắn riêng...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () async {
                    final text = customCtrl.text.trim();
                    if (text.isEmpty) return;
                    Navigator.of(ctx).pop();
                    await ctrl.replyWithMessageAndDecline(text);
                    if (context.mounted) context.pop();
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(74, 46),
                  ),
                  child: const Text('Gửi'),
                ),
              ],
            ),
          ],
        ),
      ),
    ).whenComplete(customCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VideoCallScreen._canvasDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            children: [
              const Text(
                'Cuộc gọi video nhóm đến',
                style: TextStyle(
                  color: Color(0xFFD2C3B3),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                state.conversationTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.14),
                ),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                  child: const CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.primary,
                    child: Icon(
                      Icons.groups_rounded,
                      size: 42,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Minh Anh đang mời bạn tham gia...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${state.participants.length} thành viên đang trong phòng chờ',
                style: const TextStyle(color: Color(0xFFBBA998), fontSize: 13),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _openQuickReplySheet(context),
                icon: const Icon(
                  Icons.chat_bubble_outline,
                  color: Color(0xFFE6D5C3),
                  size: 18,
                ),
                label: const Text(
                  'Trả lời bằng tin nhắn',
                  style: TextStyle(
                    color: Color(0xFFE6D5C3),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _IncomingActionButton(
                    key: const Key('call_decline_button'),
                    icon: Icons.call_end_rounded,
                    label: 'Từ chối',
                    color: AppColors.danger,
                    onTap: () => context.pop(),
                  ),
                  _IncomingActionButton(
                    key: const Key('call_accept_button'),
                    icon: Icons.videocam_rounded,
                    label: 'Tham gia',
                    color: AppColors.success,
                    onTap: ctrl.acceptCall,
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }
}

/// 03.09 - Phòng gọi video nhóm lưới + 03.10 Người tham gia + 03.11 Mời thêm bạn
class _ActiveGroupCallView extends ConsumerWidget {
  final CallState state;
  final CallController ctrl;

  const _ActiveGroupCallView({required this.state, required this.ctrl});

  void _openParticipantsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.bgMain,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Người tham gia (${state.participants.length})',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: state.participants.length,
                separatorBuilder: (_, _) => const Divider(height: 12),
                itemBuilder: (_, i) {
                  final p = state.participants[i];
                  return Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.bgWarm,
                        child: Text(
                          p.fullName.isNotEmpty
                              ? p.fullName[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  p.isLocal ? '${p.fullName} (Bạn)' : p.fullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                if (p.isSpeaking) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.successSurface,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Đang nói',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            Text(
                              p.isHost
                                  ? 'Chủ phòng · ${p.className}'
                                  : 'Thành viên · ${p.className}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        p.isMuted ? Icons.mic_off : Icons.mic,
                        size: 18,
                        color: p.isMuted
                            ? AppColors.danger
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        p.isCameraOn ? Icons.videocam : Icons.videocam_off,
                        size: 18,
                        color: p.isCameraOn
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _openInvitePeersSheet(context);
              },
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Mời thêm bạn bè'),
            ),
          ],
        ),
      ),
    );
  }

  void _openInvitePeersSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgMain,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _InvitePeersSheet(
        state: state,
        onInvite: (peer) {
          ctrl.invitePeer(peer);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Đã gửi lời mời tham gia cho ${peer.fullName}'),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final participants = state.participants;

    return Scaffold(
      backgroundColor: VideoCallScreen._canvasDark,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.conversationTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white12,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                state.formattedDuration,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                state.webrtcStatusLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFD2C3B3),
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => _openParticipantsSheet(context),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: VideoCallScreen._tileDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: VideoCallScreen._borderDark),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.group, size: 15, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            '${participants.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Mời bạn học',
                    icon: const Icon(
                      Icons.person_add_alt_1_outlined,
                      color: Colors.white,
                    ),
                    onPressed: () => _openInvitePeersSheet(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: GridView.builder(
                  itemCount: participants.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: participants.length <= 1 ? 1 : 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: participants.length <= 2 ? 0.85 : 0.78,
                  ),
                  itemBuilder: (_, index) {
                    final p = participants[index];
                    return _ParticipantVideoTile(
                      participant: p,
                      isFrontCamera: state.isFrontCamera,
                      showLocalVideo:
                          p.isLocal && state.localMediaReady && state.isCameraOn,
                      showRemoteVideo:
                          !p.isLocal && index == 1 && state.hasRemoteStream,
                      localRenderer: ctrl.signaling.localRenderer,
                      remoteRenderer: ctrl.signaling.remoteRenderer,
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: VideoCallScreen._dockDark,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: VideoCallScreen._borderDark),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _DockIconButton(
                      icon: state.isMicOn ? Icons.mic : Icons.mic_off,
                      label: 'Mic',
                      active: state.isMicOn,
                      onTap: ctrl.toggleMic,
                    ),
                    _DockIconButton(
                      icon: state.isCameraOn
                          ? Icons.videocam
                          : Icons.videocam_off,
                      label: 'Cam',
                      active: state.isCameraOn,
                      onTap: ctrl.toggleCamera,
                    ),
                    _DockIconButton(
                      icon: Icons.cameraswitch_outlined,
                      label: 'Đổi',
                      active: true,
                      onTap: ctrl.switchCamera,
                    ),
                    _DockIconButton(
                      icon: Icons.people_outline,
                      label: 'Nhóm',
                      active: true,
                      onTap: () => _openParticipantsSheet(context),
                    ),
                    _DockIconButton(
                      key: const Key('call_end_button'),
                      icon: Icons.call_end_rounded,
                      label: 'Rời',
                      isDanger: true,
                      onTap: ctrl.endCall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParticipantVideoTile extends StatelessWidget {
  final CallParticipantEntity participant;
  final bool isFrontCamera;
  final bool showLocalVideo;
  final bool showRemoteVideo;
  final RTCVideoRenderer localRenderer;
  final RTCVideoRenderer remoteRenderer;

  const _ParticipantVideoTile({
    required this.participant,
    required this.isFrontCamera,
    required this.showLocalVideo,
    required this.showRemoteVideo,
    required this.localRenderer,
    required this.remoteRenderer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: VideoCallScreen._tileDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: participant.isSpeaking
              ? AppColors.primary
              : VideoCallScreen._borderDark,
          width: participant.isSpeaking ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (showLocalVideo)
            RTCVideoView(
              localRenderer,
              mirror: isFrontCamera,
              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            )
          else if (showRemoteVideo)
            RTCVideoView(
              remoteRenderer,
              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            )
          else
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.25),
                    child: Text(
                      participant.fullName.isNotEmpty
                          ? participant.fullName[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        color: Color(0xFFEBD7C3),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    participant.className,
                    style: const TextStyle(
                      color: Color(0xFFBBA998),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          if (participant.isSpeaking)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Đang nói',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      participant.isLocal
                          ? '${participant.fullName} (Bạn)'
                          : participant.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    participant.isMuted ? Icons.mic_off : Icons.mic,
                    size: 14,
                    color:
                        participant.isMuted ? AppColors.danger : Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InvitePeersSheet extends ConsumerStatefulWidget {
  final CallState state;
  final ValueChanged<FriendPeerEntity> onInvite;

  const _InvitePeersSheet({required this.state, required this.onInvite});

  @override
  ConsumerState<_InvitePeersSheet> createState() => _InvitePeersSheetState();
}

class _InvitePeersSheetState extends ConsumerState<_InvitePeersSheet> {
  String _query = '';
  final Set<String> _invitedLocally = {};

  static const _fallbackPeers = [
    FriendPeerEntity(
      id: 'inv-1',
      peerId: 'peer-khanhlinh',
      fullName: 'Khánh Linh',
      username: 'khanhlinh',
      className: '24ITB',
      major: 'CNTT',
      status: 'accepted',
      direction: 'none',
      isOnline: true,
    ),
    FriendPeerEntity(
      id: 'inv-2',
      peerId: 'peer-quocbao',
      fullName: 'Quốc Bảo',
      username: 'quocbao',
      className: '24GITB',
      major: 'CNTT',
      status: 'accepted',
      direction: 'none',
      isOnline: true,
    ),
    FriendPeerEntity(
      id: 'inv-3',
      peerId: 'peer-thuha',
      fullName: 'Thu Hà',
      username: 'thuha',
      className: '24SE',
      major: 'Kỹ thuật phần mềm',
      status: 'accepted',
      direction: 'none',
      isOnline: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final friends = ref.watch(friendsControllerProvider).peers;
    final source = friends.isNotEmpty ? friends : _fallbackPeers;
    final filtered = source.where((p) {
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return p.fullName.toLowerCase().contains(q) ||
          p.className.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mời bạn học vào cuộc gọi',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm bạn học đang hoạt động...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final peer = filtered[i];
                final isInvited = widget.state.invitedPeerIds.contains(peer.peerId) ||
                    _invitedLocally.contains(peer.peerId) ||
                    widget.state.participants.any((p) => p.id == peer.peerId);
                return Row(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.bgWarm,
                          child: Text(
                            peer.fullName[0].toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (peer.isOnline)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            peer.fullName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            peer.className,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: isInvited
                          ? null
                          : () {
                              setState(() => _invitedLocally.add(peer.peerId));
                              widget.onInvite(peer);
                            },
                      child: Text(isInvited ? 'Đã mời' : 'Mời'),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 03.12 - Màn hình kết thúc cuộc gọi & đánh giá chất lượng
class _CallEndedView extends StatelessWidget {
  final CallState state;
  final CallController ctrl;

  const _CallEndedView({required this.state, required this.ctrl});

  static const _feedbackTags = [
    'Âm thanh rõ',
    'Hình ảnh mượt',
    'Kết nối ổn định',
    'Hơi trễ mạng',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  color: AppColors.bgWarm,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.call_end_rounded,
                  size: 34,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Cuộc gọi đã kết thúc',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                state.conversationTitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              PaperCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            'Thời lượng',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            state.formattedDuration,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 36, color: AppColors.border),
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            'Người tham gia',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${state.participants.length} người',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Đánh giá chất lượng cuộc gọi',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var star = 1; star <= 5; star++)
                          IconButton(
                            key: Key('call_star_$star'),
                            onPressed: () => ctrl.setRating(star),
                            icon: Icon(
                              star <= state.selectedRating
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: AppColors.primary,
                              size: 32,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tag in _feedbackTags)
                          ChoiceChip(
                            label: Text(tag),
                            selected: state.ratingNote == tag,
                            onSelected: (_) => ctrl.setRating(
                              state.selectedRating == 0
                                  ? 5
                                  : state.selectedRating,
                              note: tag,
                            ),
                          ),
                      ],
                    ),
                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        state.errorMessage!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: state.ratingSaved ? null : ctrl.submitRating,
                      child: Text(
                        state.ratingSaved
                            ? 'Cảm ơn bạn đã đánh giá!'
                            : 'Gửi đánh giá',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: ctrl.callAgain,
                icon: const Icon(Icons.videocam_outlined),
                label: const Text('Gọi lại'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => context.pop(),
                child: const Text('Về nhóm chat'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DarkRoundControl extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _DarkRoundControl({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: active ? AppColors.primary : VideoCallScreen._tileDark,
                shape: BoxShape.circle,
                border: Border.all(color: VideoCallScreen._borderDark),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(color: Color(0xFFD2C3B3), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _IncomingActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _IncomingActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 30),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DockIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool isDanger;
  final VoidCallback onTap;

  const _DockIconButton({
    super.key,
    required this.icon,
    required this.label,
    this.active = true,
    this.isDanger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDanger
        ? AppColors.danger
        : (active ? Colors.white12 : AppColors.primary.withValues(alpha: 0.35));

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(color: Color(0xFFD2C3B3), fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
