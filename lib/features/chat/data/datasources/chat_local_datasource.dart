import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/chat_entities.dart';
import '../models/chat_models.dart';

abstract class ChatLocalDataSource {
  Future<void> seedChatDataIfEmpty(String currentUserId, String currentUserName);

  Future<List<ConversationModel>> getConversations({String filter = 'all'});
  Future<ConversationModel?> getConversationById(String id);
  Future<void> upsertConversation(ConversationModel conv);
  Future<void> deleteConversation(String id);

  Future<List<GroupMemberModel>> getGroupMembers(String conversationId);
  Future<GroupMemberModel?> getMemberById(String memberId);
  Future<void> upsertMember(GroupMemberModel member);
  Future<void> deleteMember(String memberId);

  Future<List<ChatMessageModel>> getMessages(String conversationId);
  Future<ChatMessageModel?> getMessageById(String id);
  Future<void> upsertMessage(ChatMessageModel message);
  Future<void> deleteMessage(String id);
  Future<List<ChatMessageModel>> getScheduledMessages();
  Future<List<ChatMessageModel>> searchMessages(String query);

  Future<List<GroupPollModel>> getPolls(String conversationId);
  Future<GroupPollModel?> getPollById(String pollId);
  Future<void> upsertPoll(GroupPollModel poll);

  Future<List<FriendPeerModel>> getPeers();
  Future<FriendPeerModel?> getPeerByPeerId(String peerId);
  Future<void> upsertPeer(FriendPeerModel peer);
  Future<void> replacePeers(List<FriendPeerModel> peers);
  Future<void> upsertConversations(List<ConversationModel> convs);
  Future<void> upsertMessages(List<ChatMessageModel> messages);

  Future<List<FriendListModel>> getFriendLists();
  Future<FriendListModel?> getFriendListById(String listId);
  Future<void> upsertFriendList(FriendListModel list);
}

class ChatLocalDataSourceImpl implements ChatLocalDataSource {
  final AppDatabase _db;
  ChatLocalDataSourceImpl(this._db);

  static const Map<String, Map<String, bool>> defaultPermissions = {
    'admin': {
      'post': true,
      'poll': true,
      'invite': true,
      'pin': true,
      'delete': true,
      'change_role': true,
      'approve': true,
    },
    'moderator': {
      'post': true,
      'poll': true,
      'invite': true,
      'pin': true,
      'delete': true,
      'change_role': false,
      'approve': true,
    },
    'member': {
      'post': true,
      'poll': true,
      'invite': false,
      'pin': false,
      'delete': false,
      'change_role': false,
      'approve': false,
    },
  };

  @override
  Future<void> seedChatDataIfEmpty(
    String currentUserId,
    String currentUserName,
  ) async {
    final db = await _db.database;
    final now = DateTime.now();

    final convCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM conversations_local'),
        ) ??
        0;
    if (convCount == 0) {
      final convs = [
        ConversationModel(
          id: 'conv-uiux-group',
          title: 'Nhóm UI/UX',
          isGroup: true,
          lastMessageText: 'Linh: Mình gửi prototype nhé.',
          lastMessageAt: now.subtract(const Duration(minutes: 5)),
          unreadCount: 3,
          permissionsMatrix: defaultPermissions,
          requireApproval: true,
        ),
        ConversationModel(
          id: 'conv-minhanh-dm',
          title: 'Minh Anh',
          isGroup: false,
          peerId: 'peer-minhanh',
          lastMessageText: 'Bạn: Mình chọn style này nhé.',
          lastMessageAt: now.subtract(const Duration(minutes: 12)),
          unreadCount: 2,
          permissionsMatrix: defaultPermissions,
        ),
        ConversationModel(
          id: 'conv-cntt-group',
          title: 'Nhóm lớp CNTT',
          isGroup: true,
          lastMessageText: 'Tuấn đã gửi một tài liệu.',
          lastMessageAt: now.subtract(const Duration(hours: 1)),
          unreadCount: 0,
          permissionsMatrix: defaultPermissions,
        ),
        ConversationModel(
          id: 'conv-tuan-dm',
          title: 'Tuấn Nguyễn',
          isGroup: false,
          peerId: 'peer-tuan',
          lastMessageText: 'Bạn: Cảm ơn bạn!',
          lastMessageAt: now.subtract(const Duration(hours: 3)),
          unreadCount: 0,
          permissionsMatrix: defaultPermissions,
        ),
      ];
      for (final c in convs) {
        await db.insert('conversations_local', c.toLocalMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }

    final memberCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM conversation_members_local'),
        ) ??
        0;
    if (memberCount == 0) {
      final members = [
        GroupMemberModel(
          id: 'gm-1',
          conversationId: 'conv-uiux-group',
          userId: currentUserId,
          fullName: currentUserName.isEmpty ? 'Nguyễn An' : currentUserName,
          className: 'CNTT 24A',
          role: 'admin',
          status: 'active',
        ),
        const GroupMemberModel(
          id: 'gm-2',
          conversationId: 'conv-uiux-group',
          userId: 'peer-linh',
          fullName: 'Linh Trần',
          className: 'CNTT 24A',
          role: 'moderator',
          status: 'active',
        ),
        const GroupMemberModel(
          id: 'gm-3',
          conversationId: 'conv-uiux-group',
          userId: 'peer-minhanh',
          fullName: 'Minh Anh',
          className: 'CNTT 24A',
          role: 'member',
          status: 'active',
        ),
        const GroupMemberModel(
          id: 'gm-4',
          conversationId: 'conv-uiux-group',
          userId: 'peer-tuan',
          fullName: 'Tuấn Nguyễn',
          className: 'CNTT 24A',
          role: 'member',
          status: 'active',
        ),
        const GroupMemberModel(
          id: 'gm-5-pending',
          conversationId: 'conv-uiux-group',
          userId: 'peer-huy',
          fullName: 'Huy Phạm',
          className: 'CNTT 24A · Được Tuấn mời',
          role: 'member',
          status: 'pending',
        ),
      ];
      for (final m in members) {
        await db.insert('conversation_members_local', m.toLocalMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }

    final msgCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM messages_local'),
        ) ??
        0;
    if (msgCount == 0) {
      final msgs = [
        ChatMessageModel(
          id: 'msg-dm-1',
          conversationId: 'conv-minhanh-dm',
          senderId: currentUserId,
          senderName: currentUserName,
          content: 'Chiều nay mình học nhóm ở thư viện nhé?',
          createdAt: now.subtract(const Duration(minutes: 20)),
        ),
        ChatMessageModel(
          id: 'msg-dm-2',
          conversationId: 'conv-minhanh-dm',
          senderId: 'peer-minhanh',
          senderName: 'Minh Anh',
          content:
              'Được nè, 14 giờ mình tới!\nMình tìm được góc này yên tĩnh lắm! Thư viện · Tầng 2',
          likesCount: 1,
          isLiked: true,
          createdAt: now.subtract(const Duration(minutes: 15)),
        ),
        ChatMessageModel(
          id: 'msg-dm-3',
          conversationId: 'conv-minhanh-dm',
          senderId: currentUserId,
          senderName: currentUserName,
          content: 'Nhớ giữ chỗ cho mình nha!',
          createdAt: now.subtract(const Duration(minutes: 12)),
        ),
        ChatMessageModel(
          id: 'msg-grp-1',
          conversationId: 'conv-uiux-group',
          senderId: currentUserId,
          senderName: currentUserName,
          content:
              'Chốt mood Paper & Coffee: Nền kem, nâu caramel và icon nét mảnh. Nộp prototype trước 23:59 thứ Sáu.',
          isPinned: true,
          pinCategory: 'decision',
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
        ChatMessageModel(
          id: 'msg-grp-2',
          conversationId: 'conv-uiux-group',
          senderId: 'peer-tuan',
          senderName: 'Tuấn Nguyễn',
          content: 'Mọi người kiểm tra luồng chat nhé.',
          messageType: 'file',
          fileName: 'Prototype_CapGo_v3.pdf',
          fileSizeBytes: 1258291,
          isPinned: true,
          pinCategory: 'document',
          createdAt: now.subtract(const Duration(minutes: 40)),
        ),
        ChatMessageModel(
          id: 'msg-grp-3',
          conversationId: 'conv-uiux-group',
          senderId: 'peer-linh',
          senderName: 'Linh Trần',
          content: 'Mình đã cập nhật các màn hình mới rồi đó.',
          createdAt: now.subtract(const Duration(minutes: 5)),
        ),
        // Tin nhắn hẹn giờ (03.22)
        ChatMessageModel(
          id: 'msg-sched-1',
          conversationId: 'conv-uiux-group',
          senderId: currentUserId,
          senderName: currentUserName,
          content:
              'Mọi người nhớ buổi góp ý prototype lúc 14:00 ở thư viện tầng 2 nhé!',
          scheduledAt: now.add(const Duration(hours: 4)),
          isSent: false,
          createdAt: now,
        ),
        ChatMessageModel(
          id: 'msg-sched-2',
          conversationId: 'conv-minhanh-dm',
          senderId: currentUserId,
          senderName: currentUserName,
          content:
              'Mình gửi bản cập nhật để bạn xem trước buổi học ngày mai nhé.',
          fileName: 'Prototype_CapGo_v4.pdf',
          fileSizeBytes: 2516582,
          scheduledAt: now.add(const Duration(hours: 11)),
          isSent: false,
          createdAt: now,
        ),
      ];
      for (final msg in msgs) {
        await db.insert('messages_local', msg.toLocalMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }

    final pollCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM group_polls_local'),
        ) ??
        0;
    if (pollCount == 0) {
      final poll = GroupPollModel(
        id: 'poll-uiux-1',
        conversationId: 'conv-uiux-group',
        creatorName: currentUserName.isEmpty ? 'Nguyễn An' : currentUserName,
        question: 'Cả nhóm ôn bài ở đâu chiều thứ Sáu?',
        options: const [
          PollOptionEntity(
            id: '1',
            text: 'Thư viện · Tầng 2',
            votes: 2,
            votedByMe: true,
          ),
          PollOptionEntity(id: '2', text: 'Phòng tự học A204', votes: 1),
          PollOptionEntity(id: '3', text: 'Quán cà phê gần trường', votes: 0),
        ],
        closesAt: now.add(const Duration(days: 1)),
        createdAt: now.subtract(const Duration(hours: 3)),
      );
      await db.insert('group_polls_local', poll.toLocalMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    final peerCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM friendships_local'),
        ) ??
        0;
    if (peerCount == 0) {
      const peers = [
        FriendPeerModel(
          id: 'fp-1',
          peerId: 'peer-minhanh',
          fullName: 'Minh Anh',
          username: 'minhanh',
          className: 'CNTT 24A',
          major: 'Công nghệ thông tin',
          mutualFriends: 12,
          commonCourses: 'Cùng học Thiết kế UI/UX · Nhóm UI/UX',
          bio: 'Yêu những thiết kế nhỏ, hữu ích cho mỗi ngày.',
          status: 'accepted',
          direction: 'none',
          isOnline: true,
        ),
        FriendPeerModel(
          id: 'fp-2',
          peerId: 'peer-tuan',
          fullName: 'Tuấn Nguyễn',
          username: 'tuannguyen',
          className: 'CNTT 24A',
          major: 'Công nghệ thông tin',
          mutualFriends: 9,
          commonCourses: 'Cùng học Cơ sở dữ liệu · Lập trình di động',
          bio: 'Thích code Flutter và uống cà phê muối.',
          status: 'pending',
          direction: 'outgoing',
          isOnline: true,
        ),
        FriendPeerModel(
          id: 'fp-3',
          peerId: 'peer-linh',
          fullName: 'Linh Trần',
          username: 'linhtran',
          className: 'CNTT 24A',
          major: 'Công nghệ thông tin',
          mutualFriends: 14,
          commonCourses: 'Cùng học Thiết kế UI/UX · Nhóm UI/UX',
          bio: 'Prototype & Design Systems enthusiast.',
          status: 'accepted',
          direction: 'none',
          isOnline: true,
        ),
        FriendPeerModel(
          id: 'fp-4',
          peerId: 'peer-huy',
          fullName: 'Huy Phạm',
          username: 'huypham',
          className: 'CNTT 24A',
          major: 'Công nghệ thông tin',
          mutualFriends: 8,
          commonCourses: 'Cùng học Cơ sở dữ liệu và Quản trị dự án',
          bio: 'Backend & PostgreSQL lover.',
          status: 'pending',
          direction: 'incoming',
          isOnline: true,
        ),
        FriendPeerModel(
          id: 'fp-5',
          peerId: 'peer-mai',
          fullName: 'Mai Nguyễn',
          username: 'mainguyen',
          className: 'CNTT 24B',
          major: 'Thiết kế số',
          mutualFriends: 4,
          commonCourses: 'Cùng quan tâm thiết kế và nhiếp ảnh',
          bio: 'Chụp ảnh film & làm đồ họa.',
          status: 'suggested',
          direction: 'none',
          isOnline: true,
        ),
      ];
      for (final p in peers) {
        await db.insert('friendships_local', p.toLocalMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }

    final listCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM friend_lists_local'),
        ) ??
        0;
    if (listCount == 0) {
      const lists = [
        FriendListModel(
          id: 'fl-1',
          name: 'CNTT 24A',
          memberIds: ['peer-minhanh', 'peer-tuan', 'peer-linh', 'peer-huy'],
        ),
        FriendListModel(
          id: 'fl-2',
          name: 'Nhóm UI/UX',
          memberIds: ['peer-minhanh', 'peer-linh'],
        ),
        FriendListModel(
          id: 'fl-3',
          name: 'Bạn thân',
          memberIds: ['peer-minhanh'],
        ),
      ];
      for (final l in lists) {
        await db.insert('friend_lists_local', l.toLocalMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }
  }

  String _formatLocalMessagePreview(
    ChatMessageModel m, {
    bool includeSender = false,
  }) {
    final trimmed = m.content.trim();
    final String body;
    if (m.messageType == 'image') {
      if (trimmed.isNotEmpty) {
        body = trimmed;
      } else {
        body = m.mediaUrls.length > 1
            ? 'Đã gửi ${m.mediaUrls.length} ảnh'
            : 'Đã gửi ảnh';
      }
    } else if (m.messageType == 'file') {
      body = 'Đã gửi ${m.fileName ?? 'tài liệu'}';
    } else {
      body = trimmed;
    }

    if (body.isEmpty) return '';
    if (includeSender && m.senderName.trim().isNotEmpty) {
      return '${m.senderName.trim()}: $body';
    }
    return body;
  }

  @override
  Future<List<ConversationModel>> getConversations({
    String filter = 'all',
  }) async {
    final db = await _db.database;
    String? where;
    if (filter == 'unread') {
      where = 'unread_count > 0';
    } else if (filter == 'group') {
      where = 'is_group = 1';
    }
    final rows = await db.query(
      'conversations_local',
      where: where,
      orderBy: 'last_message_at DESC',
    );
    final convs = rows.map(ConversationModel.fromLocalMap).toList();
    final hydrated = <ConversationModel>[];

    for (final conv in convs) {
      final latestRows = await db.query(
        'messages_local',
        where: 'conversation_id = ? AND is_sent = 1',
        whereArgs: [conv.id],
        orderBy: 'created_at DESC',
        limit: 1,
      );
      if (latestRows.isNotEmpty) {
        final latest = ChatMessageModel.fromLocalMap(latestRows.first);
        if (conv.lastMessageText.trim().isEmpty ||
            latest.createdAt.isAfter(conv.lastMessageAt)) {
          final preview = _formatLocalMessagePreview(
            latest,
            includeSender: conv.isGroup,
          );
          if (preview.isNotEmpty) {
            hydrated.add(
              ConversationModel(
                id: conv.id,
                title: conv.title,
                isGroup: conv.isGroup,
                peerId: conv.peerId,
                lastMessageText: preview,
                lastMessageAt: latest.createdAt.isAfter(conv.lastMessageAt)
                    ? latest.createdAt
                    : conv.lastMessageAt,
                unreadCount: conv.unreadCount,
                permissionsMatrix: conv.permissionsMatrix,
                requireApproval: conv.requireApproval,
              ),
            );
            continue;
          }
        }
      }
      hydrated.add(conv);
    }

    hydrated.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    return hydrated;
  }

  @override
  Future<ConversationModel?> getConversationById(String id) async {
    final db = await _db.database;
    final rows = await db.query(
      'conversations_local',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ConversationModel.fromLocalMap(rows.first);
  }

  @override
  Future<void> upsertConversation(ConversationModel conv) async {
    final db = await _db.database;
    await db.insert(
      'conversations_local',
      conv.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteConversation(String id) async {
    final db = await _db.database;
    await db.delete('conversations_local', where: 'id = ?', whereArgs: [id]);
    await db.delete('conversation_members_local',
        where: 'conversation_id = ?', whereArgs: [id]);
    await db.delete('messages_local',
        where: 'conversation_id = ?', whereArgs: [id]);
  }

  @override
  Future<List<GroupMemberModel>> getGroupMembers(String conversationId) async {
    final db = await _db.database;
    final rows = await db.query(
      'conversation_members_local',
      where: 'conversation_id = ? AND status != ?',
      whereArgs: [conversationId, 'removed'],
    );
    return rows.map(GroupMemberModel.fromLocalMap).toList();
  }

  @override
  Future<GroupMemberModel?> getMemberById(String memberId) async {
    final db = await _db.database;
    final rows = await db.query(
      'conversation_members_local',
      where: 'id = ?',
      whereArgs: [memberId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return GroupMemberModel.fromLocalMap(rows.first);
  }

  @override
  Future<void> upsertMember(GroupMemberModel member) async {
    final db = await _db.database;
    await db.insert(
      'conversation_members_local',
      member.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteMember(String memberId) async {
    final db = await _db.database;
    await db.delete(
      'conversation_members_local',
      where: 'id = ?',
      whereArgs: [memberId],
    );
  }

  @override
  Future<List<ChatMessageModel>> getMessages(String conversationId) async {
    final db = await _db.database;
    final rows = await db.query(
      'messages_local',
      where: 'conversation_id = ? AND is_sent = 1',
      whereArgs: [conversationId],
      orderBy: 'created_at ASC',
    );
    return rows.map(ChatMessageModel.fromLocalMap).toList();
  }

  @override
  Future<ChatMessageModel?> getMessageById(String id) async {
    final db = await _db.database;
    final rows = await db.query(
      'messages_local',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ChatMessageModel.fromLocalMap(rows.first);
  }

  @override
  Future<void> upsertMessage(ChatMessageModel message) async {
    final db = await _db.database;
    await db.insert(
      'messages_local',
      message.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (message.isSent) {
      final preview = message.messageType == 'image'
          ? '${message.senderName}: Đã gửi ${message.mediaUrls.length} ảnh'
          : (message.messageType == 'file'
              ? '${message.senderName}: Đã gửi ${message.fileName ?? 'tài liệu'}'
              : '${message.senderName}: ${message.content}');
      await db.update(
        'conversations_local',
        {
          'last_message_text': preview,
          'last_message_at': message.createdAt.toUtc().toIso8601String(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [message.conversationId],
      );
    }
  }

  @override
  Future<void> deleteMessage(String id) async {
    final db = await _db.database;
    await db.delete('messages_local', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<ChatMessageModel>> getScheduledMessages() async {
    final db = await _db.database;
    final rows = await db.query(
      'messages_local',
      where: 'is_sent = 0 AND scheduled_at IS NOT NULL',
      orderBy: 'scheduled_at ASC',
    );
    return rows.map(ChatMessageModel.fromLocalMap).toList();
  }

  @override
  Future<List<ChatMessageModel>> searchMessages(String query) async {
    final db = await _db.database;
    final q = '%${query.toLowerCase()}%';
    final rows = await db.query(
      'messages_local',
      where:
          'is_sent = 1 AND (LOWER(content) LIKE ? OR LOWER(sender_name) LIKE ? OR LOWER(file_name) LIKE ?)',
      whereArgs: [q, q, q],
      orderBy: 'created_at DESC',
    );
    return rows.map(ChatMessageModel.fromLocalMap).toList();
  }

  @override
  Future<List<GroupPollModel>> getPolls(String conversationId) async {
    final db = await _db.database;
    final rows = await db.query(
      'group_polls_local',
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
      orderBy: 'created_at DESC',
    );
    return rows.map(GroupPollModel.fromLocalMap).toList();
  }

  @override
  Future<GroupPollModel?> getPollById(String pollId) async {
    final db = await _db.database;
    final rows = await db.query(
      'group_polls_local',
      where: 'id = ?',
      whereArgs: [pollId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return GroupPollModel.fromLocalMap(rows.first);
  }

  @override
  Future<void> upsertPoll(GroupPollModel poll) async {
    final db = await _db.database;
    await db.insert(
      'group_polls_local',
      poll.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<FriendPeerModel>> getPeers() async {
    final db = await _db.database;
    final rows = await db.query('friendships_local', orderBy: 'peer_name ASC');
    return rows.map(FriendPeerModel.fromLocalMap).toList();
  }

  @override
  Future<FriendPeerModel?> getPeerByPeerId(String peerId) async {
    final db = await _db.database;
    final rows = await db.query(
      'friendships_local',
      where: 'peer_id = ?',
      whereArgs: [peerId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FriendPeerModel.fromLocalMap(rows.first);
  }

  @override
  Future<void> upsertPeer(FriendPeerModel peer) async {
    final db = await _db.database;
    await db.insert(
      'friendships_local',
      peer.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> replacePeers(List<FriendPeerModel> peers) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete('friendships_local');
      for (final peer in peers) {
        await txn.insert(
          'friendships_local',
          peer.toLocalMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> upsertConversations(List<ConversationModel> convs) async {
    final db = await _db.database;
    for (final c in convs) {
      var convToSave = c;
      if (c.lastMessageText.trim().isEmpty) {
        final existing = await getConversationById(c.id);
        if (existing != null && existing.lastMessageText.trim().isNotEmpty) {
          convToSave = ConversationModel(
            id: c.id,
            title: c.title,
            isGroup: c.isGroup,
            peerId: c.peerId,
            lastMessageText: existing.lastMessageText,
            lastMessageAt: c.lastMessageAt.isAfter(existing.lastMessageAt)
                ? c.lastMessageAt
                : existing.lastMessageAt,
            unreadCount: c.unreadCount,
            permissionsMatrix: c.permissionsMatrix,
            requireApproval: c.requireApproval,
          );
        }
      }
      await db.insert(
        'conversations_local',
        convToSave.toLocalMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  @override
  Future<void> upsertMessages(List<ChatMessageModel> messages) async {
    final db = await _db.database;
    final latestByConv = <String, ChatMessageModel>{};
    for (final m in messages) {
      await db.insert(
        'messages_local',
        m.toLocalMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (m.isSent) {
        final current = latestByConv[m.conversationId];
        if (current == null || m.createdAt.isAfter(current.createdAt)) {
          latestByConv[m.conversationId] = m;
        }
      }
    }

    for (final entry in latestByConv.entries) {
      final conv = await getConversationById(entry.key);
      if (conv == null) continue;
      final latest = entry.value;
      if (conv.lastMessageText.trim().isEmpty ||
          latest.createdAt.isAfter(conv.lastMessageAt)) {
        final preview = _formatLocalMessagePreview(
          latest,
          includeSender: conv.isGroup,
        );
        if (preview.isNotEmpty) {
          await db.update(
            'conversations_local',
            {
              'last_message_text': preview,
              'last_message_at': latest.createdAt.toUtc().toIso8601String(),
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [conv.id],
          );
        }
      }
    }
  }

  @override
  Future<List<FriendListModel>> getFriendLists() async {
    final db = await _db.database;
    final rows = await db.query('friend_lists_local', orderBy: 'name ASC');
    return rows.map(FriendListModel.fromLocalMap).toList();
  }

  @override
  Future<FriendListModel?> getFriendListById(String listId) async {
    final db = await _db.database;
    final rows = await db.query(
      'friend_lists_local',
      where: 'id = ?',
      whereArgs: [listId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FriendListModel.fromLocalMap(rows.first);
  }

  @override
  Future<void> upsertFriendList(FriendListModel list) async {
    final db = await _db.database;
    await db.insert(
      'friend_lists_local',
      list.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
