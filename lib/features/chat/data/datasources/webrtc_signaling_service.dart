import 'dart:async';

import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../../core/constants/env_config.dart';

/// Dịch vụ WebRTC + Signaling qua Supabase Realtime Broadcast.
/// Luôn bọc try/catch cho mọi lời gọi native để app không crash trên máy ảo
/// thiếu webcam/mic hoặc khi chạy Widget test.
class WebRtcSignalingService {
  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  MediaStream? localStream;
  RTCPeerConnection? _peerConnection;
  sb.RealtimeChannel? _channel;

  bool _renderersInitialized = false;
  bool localMediaReady = false;
  bool _disposed = false;
  String? _activeConversationId;
  String? _localUserId;

  Future<bool> initialize({required bool audio, required bool video}) async {
    if (_disposed) return false;
    try {
      if (!_renderersInitialized) {
        await localRenderer.initialize();
        await remoteRenderer.initialize();
        _renderersInitialized = true;
      }

      await _openMediaStream(audio: audio, video: video);
      return localMediaReady;
    } catch (_) {
      localMediaReady = false;
      return false;
    }
  }

  Future<void> _openMediaStream({
    required bool audio,
    required bool video,
  }) async {
    try {
      localStream = await navigator.mediaDevices.getUserMedia({
        'audio': audio,
        'video': video ? {'facingMode': 'user'} : false,
      });
      localRenderer.srcObject = localStream;
      localMediaReady = true;
    } catch (_) {
      // Trên giả lập LDPlayer không có webcam -> fallback mở audio-only
      if (video && audio) {
        try {
          localStream = await navigator.mediaDevices.getUserMedia({
            'audio': true,
            'video': false,
          });
          localRenderer.srcObject = localStream;
          localMediaReady = true;
          return;
        } catch (_) {
          // Tiếp tục fallback chế độ Loopback demo
        }
      }
      localMediaReady = false;
    }
  }

  Future<void> joinSignalingRoom({
    required String conversationId,
    required String localUserId,
    required bool isInitiator,
    required void Function(String status) onStatus,
    required void Function(bool hasRemote) onRemoteStreamChanged,
    required void Function() onRemoteHangup,
  }) async {
    if (_disposed) return;
    _activeConversationId = conversationId;
    _localUserId = localUserId;

    if (!EnvConfig.isSupabaseConfigured) {
      onStatus('Chế độ Loopback (Offline)');
      return;
    }

    try {
      onStatus('Đang kết nối phòng...');
      final pc = await createPeerConnection({
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'},
        ],
      });
      _peerConnection = pc;

      final stream = localStream;
      if (stream != null) {
        for (final track in stream.getTracks()) {
          await pc.addTrack(track, stream);
        }
      }

      pc.onIceCandidate = (RTCIceCandidate candidate) {
        _sendSignal({
          'type': 'ice',
          'sender_id': _localUserId,
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        });
      };

      pc.onTrack = (RTCTrackEvent event) {
        if (_disposed) return;
        if (event.streams.isNotEmpty) {
          remoteRenderer.srcObject = event.streams.first;
          onRemoteStreamChanged(true);
        }
      };

      pc.onConnectionState = (RTCPeerConnectionState state) {
        if (_disposed) return;
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          onStatus('WebRTC P2P đã kết nối');
        } else if (state ==
            RTCPeerConnectionState.RTCPeerConnectionStateConnecting) {
          onStatus('Đang thiết lập P2P...');
        } else if (state ==
                RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
          onRemoteStreamChanged(false);
          onStatus('Chế độ Loopback (Chờ bạn học)');
        }
      };

      final client = sb.Supabase.instance.client;
      final channel = client.channel('capgo_call_$conversationId');
      _channel = channel;

      channel
          .onBroadcast(
            event: 'signal',
            callback: (payload) async {
              if (_disposed) return;
              final senderId = payload['sender_id'] as String?;
              if (senderId == null || senderId == _localUserId) return;
              final type = payload['type'] as String?;
              if (type == 'join') {
                if (isInitiator) {
                  await _createAndSendOffer();
                }
              } else if (type == 'offer') {
                await _handleOffer(payload);
              } else if (type == 'answer') {
                await _handleAnswer(payload);
              } else if (type == 'ice') {
                await _handleIce(payload);
              } else if (type == 'hangup') {
                onRemoteStreamChanged(false);
                onRemoteHangup();
              }
            },
          )
          .subscribe((status, [error]) {
        if (_disposed) return;
        if (status == sb.RealtimeSubscribeStatus.subscribed) {
          onStatus('WebRTC sẵn sàng · Đang chờ bạn học');
          _sendSignal({
            'type': 'join',
            'sender_id': _localUserId,
          });
        }
      });
    } catch (_) {
      onStatus('Chế độ Loopback (Demo)');
    }
  }

  Future<void> _createAndSendOffer() async {
    final pc = _peerConnection;
    if (pc == null || _disposed) return;
    try {
      final offer = await pc.createOffer();
      await pc.setLocalDescription(offer);
      await _sendSignal({
        'type': 'offer',
        'sender_id': _localUserId,
        'sdp': offer.sdp,
        'sdpType': offer.type,
      });
    } catch (_) {}
  }

  Future<void> _handleOffer(Map<String, dynamic> payload) async {
    final pc = _peerConnection;
    if (pc == null || _disposed) return;
    final sdp = payload['sdp'] as String?;
    final sdpType = payload['sdpType'] as String? ?? 'offer';
    if (sdp == null) return;
    try {
      await pc.setRemoteDescription(RTCSessionDescription(sdp, sdpType));
      final answer = await pc.createAnswer();
      await pc.setLocalDescription(answer);
      await _sendSignal({
        'type': 'answer',
        'sender_id': _localUserId,
        'sdp': answer.sdp,
        'sdpType': answer.type,
      });
    } catch (_) {}
  }

  Future<void> _handleAnswer(Map<String, dynamic> payload) async {
    final pc = _peerConnection;
    if (pc == null || _disposed) return;
    final sdp = payload['sdp'] as String?;
    final sdpType = payload['sdpType'] as String? ?? 'answer';
    if (sdp == null) return;
    try {
      await pc.setRemoteDescription(RTCSessionDescription(sdp, sdpType));
    } catch (_) {}
  }

  Future<void> _handleIce(Map<String, dynamic> payload) async {
    final pc = _peerConnection;
    if (pc == null || _disposed) return;
    final candidate = payload['candidate'] as String?;
    final sdpMid = payload['sdpMid'] as String?;
    final mLineIndex = payload['sdpMLineIndex'] as int?;
    if (candidate == null) return;
    try {
      await pc.addCandidate(RTCIceCandidate(candidate, sdpMid, mLineIndex));
    } catch (_) {}
  }

  Future<void> _sendSignal(Map<String, dynamic> payload) async {
    final channel = _channel;
    if (channel == null || _disposed) return;
    try {
      await channel.sendBroadcastMessage(event: 'signal', payload: payload);
    } catch (_) {}
  }

  Future<void> setAudioEnabled(bool enabled) async {
    try {
      final tracks = localStream?.getAudioTracks() ?? const [];
      for (final track in tracks) {
        track.enabled = enabled;
      }
    } catch (_) {}
  }

  Future<void> setVideoEnabled(bool enabled) async {
    try {
      final tracks = localStream?.getVideoTracks() ?? const [];
      for (final track in tracks) {
        track.enabled = enabled;
      }
      if (enabled && tracks.isEmpty && !_disposed && _renderersInitialized) {
        await _openMediaStream(audio: true, video: true);
      }
    } catch (_) {}
  }

  Future<void> switchCamera() async {
    try {
      final tracks = localStream?.getVideoTracks() ?? const [];
      if (tracks.isNotEmpty) {
        await Helper.switchCamera(tracks.first);
      }
    } catch (_) {}
  }

  Future<void> leaveAndDispose() async {
    if (_disposed) return;
    _disposed = true;

    if (_activeConversationId != null && _localUserId != null) {
      try {
        await _channel?.sendBroadcastMessage(
          event: 'signal',
          payload: {'type': 'hangup', 'sender_id': _localUserId},
        );
      } catch (_) {}
    }

    try {
      await _channel?.unsubscribe();
      if (_channel != null && EnvConfig.isSupabaseConfigured) {
        await sb.Supabase.instance.client.removeChannel(_channel!);
      }
    } catch (_) {}
    _channel = null;

    try {
      final tracks = localStream?.getTracks() ?? const [];
      for (final track in tracks) {
        await track.stop();
      }
      await localStream?.dispose();
    } catch (_) {}
    localStream = null;

    try {
      await _peerConnection?.close();
      await _peerConnection?.dispose();
    } catch (_) {}
    _peerConnection = null;

    if (_renderersInitialized) {
      try {
        localRenderer.srcObject = null;
        remoteRenderer.srcObject = null;
        await localRenderer.dispose();
        await remoteRenderer.dispose();
      } catch (_) {}
      _renderersInitialized = false;
    }
  }
}
