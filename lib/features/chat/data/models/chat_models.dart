import 'dart:convert';

import '../../domain/entities/chat_entities.dart';

class ConversationModel extends ConversationEntity {
  const ConversationModel({
    required super.id,
    required super.title,
    required super.isGroup,
    super.peerId,
    required super.lastMessageText,
    required super.lastMessageAt,
    super.unreadCount,
    super.permissionsMatrix,
    super.requireApproval,
  });

  factory ConversationModel.fromLocalMap(Map<String, dynamic> map) {
    final permsRaw = (map['permissions_json'] as String?) ?? '{}';
    final decoded = jsonDecode(permsRaw) as Map<String, dynamic>;
    final matrix = <String, Map<String, bool>>{};
    for (final entry in decoded.entries) {
      if (entry.value is Map) {
        matrix[entry.key] = (entry.value as Map).map(
          (k, v) => MapEntry('$k', v == true),
        );
      }
    }

    return ConversationModel(
      id: map['id'] as String,
      title: (map['title'] as String?) ?? 'Trò chuyện',
      isGroup: ((map['is_group'] as int?) ?? 0) == 1,
      peerId: map['peer_id'] as String?,
      lastMessageText: (map['last_message_text'] as String?) ?? '',
      lastMessageAt:
          DateTime.tryParse((map['last_message_at'] as String?) ?? '') ??
              DateTime.now(),
      unreadCount: (map['unread_count'] as int?) ?? 0,
      permissionsMatrix: matrix,
      requireApproval: ((map['require_approval'] as int?) ?? 1) == 1,
    );
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'id': id,
      'title': title,
      'is_group': isGroup ? 1 : 0,
      'peer_id': peerId,
      'last_message_text': lastMessageText,
      'last_message_at': lastMessageAt.toUtc().toIso8601String(),
      'unread_count': unreadCount,
      'permissions_json': jsonEncode(permissionsMatrix),
      'require_approval': requireApproval ? 1 : 0,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toSupabasePayload(String createdBy) {
    return {
      'id': id,
      'title': title,
      'is_group': isGroup,
      'created_by': createdBy,
      'permissions_matrix': permissionsMatrix,
      'last_message_text': lastMessageText,
      'last_message_at': lastMessageAt.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}

class GroupMemberModel extends GroupMemberEntity {
  const GroupMemberModel({
    required super.id,
    required super.conversationId,
    required super.userId,
    required super.fullName,
    required super.className,
    required super.role,
    required super.status,
  });

  factory GroupMemberModel.fromLocalMap(Map<String, dynamic> map) {
    return GroupMemberModel(
      id: map['id'] as String,
      conversationId: map['conversation_id'] as String,
      userId: map['user_id'] as String,
      fullName: (map['full_name'] as String?) ?? 'Thành viên',
      className: (map['class_name'] as String?) ?? 'CNTT 24A',
      role: (map['role'] as String?) ?? 'member',
      status: (map['status'] as String?) ?? 'active',
    );
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'user_id': userId,
      'full_name': fullName,
      'class_name': className,
      'role': role,
      'status': status,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}

class ChatMessageModel extends ChatMessageEntity {
  const ChatMessageModel({
    required super.id,
    required super.conversationId,
    required super.senderId,
    required super.senderName,
    required super.content,
    super.messageType,
    super.mediaUrls,
    super.fileName,
    super.fileSizeBytes,
    super.isPinned,
    super.pinCategory,
    super.scheduledAt,
    super.isSent,
    super.likesCount,
    super.isLiked,
    required super.createdAt,
  });

  factory ChatMessageModel.fromLocalMap(Map<String, dynamic> map) {
    final mediaRaw = (map['media_urls_json'] as String?) ?? '[]';
    return ChatMessageModel(
      id: map['id'] as String,
      conversationId: map['conversation_id'] as String,
      senderId: (map['sender_id'] as String?) ?? '',
      senderName: (map['sender_name'] as String?) ?? 'Bạn',
      content: (map['content'] as String?) ?? '',
      messageType: (map['message_type'] as String?) ?? 'text',
      mediaUrls: (jsonDecode(mediaRaw) as List).map((e) => '$e').toList(),
      fileName: map['file_name'] as String?,
      fileSizeBytes: map['file_size_bytes'] as int?,
      isPinned: ((map['is_pinned'] as int?) ?? 0) == 1,
      pinCategory: (map['pin_category'] as String?) ?? 'general',
      scheduledAt: map['scheduled_at'] != null
          ? DateTime.tryParse(map['scheduled_at'] as String)
          : null,
      isSent: ((map['is_sent'] as int?) ?? 1) == 1,
      likesCount: (map['likes_count'] as int?) ?? 0,
      isLiked: ((map['is_liked'] as int?) ?? 0) == 1,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'sender_id': senderId,
      'sender_name': senderName,
      'content': content,
      'message_type': messageType,
      'media_urls_json': jsonEncode(mediaUrls),
      'file_name': fileName,
      'file_size_bytes': fileSizeBytes,
      'is_pinned': isPinned ? 1 : 0,
      'pin_category': pinCategory,
      'scheduled_at': scheduledAt?.toUtc().toIso8601String(),
      'is_sent': isSent ? 1 : 0,
      'likes_count': likesCount,
      'is_liked': isLiked ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toSupabasePayload() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'sender_id': senderId,
      'content': content,
      'message_type': messageType,
      'media_urls': mediaUrls,
      'file_name': fileName,
      'file_size_bytes': fileSizeBytes,
      'is_pinned': isPinned,
      'pin_category': pinCategory,
      'scheduled_at': scheduledAt?.toUtc().toIso8601String(),
      'is_sent': isSent,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}

class GroupPollModel extends GroupPollEntity {
  const GroupPollModel({
    required super.id,
    required super.conversationId,
    required super.creatorName,
    required super.question,
    required super.options,
    super.allowMultiple,
    super.isAnonymous,
    super.closesAt,
    super.isClosed,
    required super.createdAt,
  });

  factory GroupPollModel.fromLocalMap(Map<String, dynamic> map) {
    final optsRaw = (map['options_json'] as String?) ?? '[]';
    final opts = (jsonDecode(optsRaw) as List).map((item) {
      final m = item as Map<String, dynamic>;
      return PollOptionEntity(
        id: (m['id'] as String?) ?? '1',
        text: (m['text'] as String?) ?? '',
        votes: (m['votes'] as int?) ?? 0,
        votedByMe: (m['voted_by_me'] as bool?) ?? false,
      );
    }).toList();

    return GroupPollModel(
      id: map['id'] as String,
      conversationId: map['conversation_id'] as String,
      creatorName: (map['creator_name'] as String?) ?? 'Nguyễn An',
      question: (map['question'] as String?) ?? '',
      options: opts,
      allowMultiple: ((map['allow_multiple'] as int?) ?? 0) == 1,
      isAnonymous: ((map['is_anonymous'] as int?) ?? 0) == 1,
      closesAt: map['closes_at'] != null
          ? DateTime.tryParse(map['closes_at'] as String)
          : null,
      isClosed: ((map['is_closed'] as int?) ?? 0) == 1,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toLocalMap() {
    final optsPayload = options
        .map(
          (o) => {
            'id': o.id,
            'text': o.text,
            'votes': o.votes,
            'voted_by_me': o.votedByMe,
          },
        )
        .toList();
    return {
      'id': id,
      'conversation_id': conversationId,
      'creator_name': creatorName,
      'question': question,
      'options_json': jsonEncode(optsPayload),
      'allow_multiple': allowMultiple ? 1 : 0,
      'is_anonymous': isAnonymous ? 1 : 0,
      'closes_at': closesAt?.toUtc().toIso8601String(),
      'is_closed': isClosed ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}

class FriendPeerModel extends FriendPeerEntity {
  const FriendPeerModel({
    required super.id,
    required super.peerId,
    required super.fullName,
    required super.username,
    required super.className,
    required super.major,
    super.mutualFriends,
    super.commonCourses,
    super.bio,
    required super.status,
    required super.direction,
    super.isOnline,
  });

  factory FriendPeerModel.fromLocalMap(Map<String, dynamic> map) {
    return FriendPeerModel(
      id: map['id'] as String,
      peerId: map['peer_id'] as String,
      fullName: (map['peer_name'] as String?) ?? 'Bạn học',
      username: (map['peer_username'] as String?) ?? 'sinhvien',
      className: (map['class_name'] as String?) ?? 'CNTT 24A',
      major: (map['major'] as String?) ?? 'Công nghệ thông tin',
      mutualFriends: (map['mutual_friends'] as int?) ?? 0,
      commonCourses: (map['common_courses'] as String?) ?? '',
      bio: (map['bio'] as String?) ?? '',
      status: (map['status'] as String?) ?? 'suggested',
      direction: (map['direction'] as String?) ?? 'none',
      isOnline: ((map['is_online'] as int?) ?? 0) == 1,
    );
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'id': id,
      'peer_id': peerId,
      'peer_name': fullName,
      'peer_username': username,
      'class_name': className,
      'major': major,
      'mutual_friends': mutualFriends,
      'common_courses': commonCourses,
      'bio': bio,
      'status': status,
      'direction': direction,
      'is_online': isOnline ? 1 : 0,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}

class FriendListModel extends FriendListEntity {
  const FriendListModel({
    required super.id,
    required super.name,
    required super.memberIds,
  });

  factory FriendListModel.fromLocalMap(Map<String, dynamic> map) {
    final raw = (map['member_ids_json'] as String?) ?? '[]';
    return FriendListModel(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? 'Nhóm bạn',
      memberIds: (jsonDecode(raw) as List).map((e) => '$e').toList(),
    );
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'id': id,
      'name': name,
      'member_ids_json': jsonEncode(memberIds),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}
