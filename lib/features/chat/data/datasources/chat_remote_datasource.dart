import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/env_config.dart';
import '../../domain/entities/chat_entities.dart';
import '../datasources/chat_local_datasource.dart';
import '../models/chat_models.dart';

abstract class ChatRemoteDataSource {
  Future<List<FriendPeerModel>> fetchDiscoverablePeersAndFriendships(
    String currentUserId,
  );
  Future<void> sendFriendRequest({
    required String currentUserId,
    required String peerId,
  });
  Future<void> acceptFriendRequest({
    required String currentUserId,
    required String peerId,
  });
  Future<void> rejectOrCancelFriendRequest({
    required String currentUserId,
    required String peerId,
  });
  Future<List<ConversationModel>> fetchConversations(String currentUserId);
  Future<ConversationModel?> createOrGetDirectConversation({
    required String currentUserId,
    required FriendPeerEntity peer,
  });
  Future<List<ChatMessageModel>> fetchMessages(String conversationId);
  Future<void> sendMessage(ChatMessageModel msg);
}

class ChatRemoteDataSourceImpl implements ChatRemoteDataSource {
  SupabaseClient get _client => Supabase.instance.client;

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool get _canCallRemote =>
      EnvConfig.isSupabaseConfigured && _client.auth.currentUser != null;

  bool _isUuid(String id) => _uuidRegex.hasMatch(id);

  @override
  Future<List<FriendPeerModel>> fetchDiscoverablePeersAndFriendships(
    String currentUserId,
  ) async {
    if (!_canCallRemote || !_isUuid(currentUserId)) return const [];

    final profilesRaw = await _client
        .from('profiles')
        .select('id, full_name, username, class_name, major, bio')
        .neq('id', currentUserId)
        .limit(50);

    final friendshipsRaw = await _client
        .from('friendships')
        .select('id, requester_id, addressee_id, status')
        .or('requester_id.eq.$currentUserId,addressee_id.eq.$currentUserId');

    final relationByPeerId = <String, Map<String, dynamic>>{};
    for (final row in friendshipsRaw as List) {
      final m = row as Map<String, dynamic>;
      final reqId = m['requester_id'] as String?;
      final addrId = m['addressee_id'] as String?;
      if (reqId == null || addrId == null) continue;
      final peerId = reqId == currentUserId ? addrId : reqId;
      relationByPeerId[peerId] = m;
    }

    final peers = <FriendPeerModel>[];
    for (final row in profilesRaw as List) {
      final p = row as Map<String, dynamic>;
      final peerId = p['id'] as String?;
      if (peerId == null) continue;

      final rel = relationByPeerId[peerId];
      String status = 'suggested';
      String direction = 'none';
      String recordId = 'peer-$peerId';

      if (rel != null) {
        recordId = (rel['id'] as String?) ?? recordId;
        final rawStatus = (rel['status'] as String?) ?? 'pending';
        if (rawStatus == 'accepted') {
          status = 'accepted';
          direction = 'none';
        } else if (rawStatus == 'pending') {
          status = 'pending';
          direction =
              rel['requester_id'] == currentUserId ? 'outgoing' : 'incoming';
        }
      }

      peers.add(
        FriendPeerModel(
          id: recordId,
          peerId: peerId,
          fullName: (p['full_name'] as String?) ?? 'Sinh viên CapGo',
          username: (p['username'] as String?) ?? 'sinhvien',
          className: (p['class_name'] as String?) ?? 'VKU',
          major: (p['major'] as String?) ?? 'Công nghệ thông tin',
          mutualFriends: 0,
          commonCourses: '',
          bio: (p['bio'] as String?) ?? 'Học cùng nhau, tiến bộ mỗi ngày.',
          status: status,
          direction: direction,
          isOnline: status == 'accepted',
        ),
      );
    }
    return peers;
  }

  @override
  Future<void> sendFriendRequest({
    required String currentUserId,
    required String peerId,
  }) async {
    if (!_canCallRemote || !_isUuid(currentUserId) || !_isUuid(peerId)) return;
    await _client.from('friendships').upsert(
      {
        'requester_id': currentUserId,
        'addressee_id': peerId,
        'status': 'pending',
      },
      onConflict: 'requester_id,addressee_id',
    );
  }

  @override
  Future<void> acceptFriendRequest({
    required String currentUserId,
    required String peerId,
  }) async {
    if (!_canCallRemote || !_isUuid(currentUserId) || !_isUuid(peerId)) return;
    await _client
        .from('friendships')
        .update({'status': 'accepted'})
        .eq('requester_id', peerId)
        .eq('addressee_id', currentUserId);
  }

  @override
  Future<void> rejectOrCancelFriendRequest({
    required String currentUserId,
    required String peerId,
  }) async {
    if (!_canCallRemote || !_isUuid(currentUserId) || !_isUuid(peerId)) return;
    await _client
        .from('friendships')
        .delete()
        .or(
          'and(requester_id.eq.$currentUserId,addressee_id.eq.$peerId),'
          'and(requester_id.eq.$peerId,addressee_id.eq.$currentUserId)',
        );
  }

  @override
  Future<List<ConversationModel>> fetchConversations(
    String currentUserId,
  ) async {
    if (!_canCallRemote || !_isUuid(currentUserId)) return const [];

    final convRows = await _client
        .from('conversations')
        .select('id, title, is_group, last_message_text, last_message_at, updated_at')
        .order('last_message_at', ascending: false)
        .limit(40);

    final convList = convRows as List;
    if (convList.isEmpty) return const [];

    final convIds = convList
        .map((c) => (c as Map<String, dynamic>)['id'] as String?)
        .whereType<String>()
        .toList();

    final membersByConv = <String, List<Map<String, dynamic>>>{};
    if (convIds.isNotEmpty) {
      try {
        final memRows = await _client
            .from('conversation_members')
            .select('conversation_id, user_id, unread_count, profiles(full_name)')
            .inFilter('conversation_id', convIds);
        for (final r in memRows as List) {
          final m = r as Map<String, dynamic>;
          final cid = m['conversation_id'] as String?;
          if (cid != null) {
            membersByConv.putIfAbsent(cid, () => []).add(m);
          }
        }
      } catch (_) {}
    }

    final result = <ConversationModel>[];
    for (final raw in convList) {
      final c = raw as Map<String, dynamic>;
      final cid = c['id'] as String;
      final isGroup = (c['is_group'] as bool?) ?? false;
      final members = membersByConv[cid] ?? const [];

      String title = (c['title'] as String?) ?? 'Trò chuyện';
      String? peerId;
      int unread = 0;

      for (final m in members) {
        final uid = m['user_id'] as String?;
        if (uid == currentUserId) {
          unread = (m['unread_count'] as int?) ?? 0;
        } else if (!isGroup && uid != null) {
          peerId = uid;
          final prof = m['profiles'] as Map<String, dynamic>?;
          final peerName = prof?['full_name'] as String?;
          if (peerName != null && peerName.isNotEmpty) {
            title = peerName;
          }
        }
      }

      final lastAtRaw =
          (c['last_message_at'] as String?) ?? (c['updated_at'] as String?);
      result.add(
        ConversationModel(
          id: cid,
          title: title,
          isGroup: isGroup,
          peerId: peerId,
          lastMessageText: (c['last_message_text'] as String?) ?? '',
          lastMessageAt:
              DateTime.tryParse(lastAtRaw ?? '')?.toLocal() ?? DateTime.now(),
          unreadCount: unread,
          permissionsMatrix: ChatLocalDataSourceImpl.defaultPermissions,
        ),
      );
    }
    return result;
  }

  @override
  Future<ConversationModel?> createOrGetDirectConversation({
    required String currentUserId,
    required FriendPeerEntity peer,
  }) async {
    if (!_canCallRemote ||
        !_isUuid(currentUserId) ||
        !_isUuid(peer.peerId)) {
      return null;
    }

    final existing = await fetchConversations(currentUserId);
    for (final c in existing) {
      if (!c.isGroup && c.peerId == peer.peerId) {
        return c;
      }
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final inserted = await _client
        .from('conversations')
        .insert({
          'title': peer.fullName,
          'is_group': false,
          'created_by': currentUserId,
          'last_message_text': 'Bắt đầu cuộc trò chuyện cùng ${peer.fullName}',
          'last_message_at': nowIso,
        })
        .select('id')
        .single();

    final convId = inserted['id'] as String;
    await _client.from('conversation_members').insert([
      {
        'conversation_id': convId,
        'user_id': currentUserId,
        'role': 'admin',
        'status': 'active',
      },
      {
        'conversation_id': convId,
        'user_id': peer.peerId,
        'role': 'member',
        'status': 'active',
      },
    ]);

    return ConversationModel(
      id: convId,
      title: peer.fullName,
      isGroup: false,
      peerId: peer.peerId,
      lastMessageText: 'Bắt đầu cuộc trò chuyện cùng ${peer.fullName}',
      lastMessageAt: DateTime.now(),
      permissionsMatrix: ChatLocalDataSourceImpl.defaultPermissions,
    );
  }

  @override
  Future<List<ChatMessageModel>> fetchMessages(String conversationId) async {
    if (!_canCallRemote || !_isUuid(conversationId)) return const [];
    final rows = await _client
        .from('messages')
        .select('*, profiles(full_name)')
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .limit(100);

    return (rows as List).map((raw) {
      final m = raw as Map<String, dynamic>;
      final prof = m['profiles'] as Map<String, dynamic>?;
      final mediaRaw = (m['media_urls'] as List?) ?? const [];
      return ChatMessageModel(
        id: m['id'] as String,
        conversationId: m['conversation_id'] as String,
        senderId: (m['sender_id'] as String?) ?? '',
        senderName: (prof?['full_name'] as String?) ?? 'Bạn học',
        content: (m['content'] as String?) ?? '',
        messageType: (m['message_type'] as String?) ?? 'text',
        mediaUrls: mediaRaw.map((e) => '$e').toList(),
        fileName: m['file_name'] as String?,
        fileSizeBytes: m['file_size_bytes'] as int?,
        isPinned: (m['is_pinned'] as bool?) ?? false,
        pinCategory: (m['pin_category'] as String?) ?? 'general',
        scheduledAt: m['scheduled_at'] != null
            ? DateTime.tryParse(m['scheduled_at'] as String)?.toLocal()
            : null,
        isSent: (m['is_sent'] as bool?) ?? true,
        createdAt: DateTime.tryParse((m['created_at'] as String?) ?? '')
                ?.toLocal() ??
            DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<void> sendMessage(ChatMessageModel msg) async {
    if (!_canCallRemote ||
        !_isUuid(msg.conversationId) ||
        !_isUuid(msg.senderId)) {
      return;
    }
    await _client.from('messages').upsert(msg.toSupabasePayload());
    if (msg.isSent) {
      await _client.from('conversations').update({
        'last_message_text': msg.content,
        'last_message_at': msg.createdAt.toUtc().toIso8601String(),
      }).eq('id', msg.conversationId);
    }
  }
}
