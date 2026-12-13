import 'package:equatable/equatable.dart';

class ConversationEntity extends Equatable {
  final String id;
  final String title;
  final bool isGroup;
  final String? peerId;
  final String lastMessageText;
  final DateTime lastMessageAt;
  final int unreadCount;
  final Map<String, Map<String, bool>> permissionsMatrix;
  final bool requireApproval;

  const ConversationEntity({
    required this.id,
    required this.title,
    required this.isGroup,
    this.peerId,
    required this.lastMessageText,
    required this.lastMessageAt,
    this.unreadCount = 0,
    this.permissionsMatrix = const {},
    this.requireApproval = true,
  });

  ConversationEntity copyWith({
    String? title,
    String? lastMessageText,
    DateTime? lastMessageAt,
    int? unreadCount,
    Map<String, Map<String, bool>>? permissionsMatrix,
    bool? requireApproval,
  }) {
    return ConversationEntity(
      id: id,
      title: title ?? this.title,
      isGroup: isGroup,
      peerId: peerId,
      lastMessageText: lastMessageText ?? this.lastMessageText,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      permissionsMatrix: permissionsMatrix ?? this.permissionsMatrix,
      requireApproval: requireApproval ?? this.requireApproval,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        isGroup,
        peerId,
        lastMessageText,
        lastMessageAt,
        unreadCount,
        permissionsMatrix,
        requireApproval,
      ];
}

class GroupMemberEntity extends Equatable {
  final String id;
  final String conversationId;
  final String userId;
  final String fullName;
  final String className;
  final String role; // admin | moderator | member
  final String status; // active | pending | removed

  const GroupMemberEntity({
    required this.id,
    required this.conversationId,
    required this.userId,
    required this.fullName,
    required this.className,
    required this.role,
    required this.status,
  });

  GroupMemberEntity copyWith({String? role, String? status}) {
    return GroupMemberEntity(
      id: id,
      conversationId: conversationId,
      userId: userId,
      fullName: fullName,
      className: className,
      role: role ?? this.role,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [
        id,
        conversationId,
        userId,
        fullName,
        className,
        role,
        status,
      ];
}

class ChatMessageEntity extends Equatable {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String content;
  final String messageType; // text | image | file | poll | system
  final List<String> mediaUrls;
  final String? fileName;
  final int? fileSizeBytes;
  final bool isPinned;
  final String pinCategory; // decision | document | general
  final DateTime? scheduledAt;
  final bool isSent;
  final int likesCount;
  final bool isLiked;
  final DateTime createdAt;

  const ChatMessageEntity({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.content,
    this.messageType = 'text',
    this.mediaUrls = const [],
    this.fileName,
    this.fileSizeBytes,
    this.isPinned = false,
    this.pinCategory = 'general',
    this.scheduledAt,
    this.isSent = true,
    this.likesCount = 0,
    this.isLiked = false,
    required this.createdAt,
  });

  ChatMessageEntity copyWith({
    bool? isPinned,
    String? pinCategory,
    bool? isSent,
    DateTime? scheduledAt,
    int? likesCount,
    bool? isLiked,
  }) {
    return ChatMessageEntity(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      content: content,
      messageType: messageType,
      mediaUrls: mediaUrls,
      fileName: fileName,
      fileSizeBytes: fileSizeBytes,
      isPinned: isPinned ?? this.isPinned,
      pinCategory: pinCategory ?? this.pinCategory,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isSent: isSent ?? this.isSent,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        conversationId,
        senderId,
        senderName,
        content,
        messageType,
        mediaUrls,
        fileName,
        fileSizeBytes,
        isPinned,
        pinCategory,
        scheduledAt,
        isSent,
        likesCount,
        isLiked,
        createdAt,
      ];
}

class PollOptionEntity extends Equatable {
  final String id;
  final String text;
  final int votes;
  final bool votedByMe;

  const PollOptionEntity({
    required this.id,
    required this.text,
    required this.votes,
    this.votedByMe = false,
  });

  PollOptionEntity copyWith({int? votes, bool? votedByMe}) {
    return PollOptionEntity(
      id: id,
      text: text,
      votes: votes ?? this.votes,
      votedByMe: votedByMe ?? this.votedByMe,
    );
  }

  @override
  List<Object?> get props => [id, text, votes, votedByMe];
}

class GroupPollEntity extends Equatable {
  final String id;
  final String conversationId;
  final String creatorName;
  final String question;
  final List<PollOptionEntity> options;
  final bool allowMultiple;
  final bool isAnonymous;
  final DateTime? closesAt;
  final bool isClosed;
  final DateTime createdAt;

  const GroupPollEntity({
    required this.id,
    required this.conversationId,
    required this.creatorName,
    required this.question,
    required this.options,
    this.allowMultiple = false,
    this.isAnonymous = false,
    this.closesAt,
    this.isClosed = false,
    required this.createdAt,
  });

  int get totalVotes => options.fold(0, (sum, o) => sum + o.votes);

  @override
  List<Object?> get props => [
        id,
        conversationId,
        creatorName,
        question,
        options,
        allowMultiple,
        isAnonymous,
        closesAt,
        isClosed,
        createdAt,
      ];
}

class FriendPeerEntity extends Equatable {
  final String id;
  final String peerId;
  final String fullName;
  final String username;
  final String className;
  final String major;
  final int mutualFriends;
  final String commonCourses;
  final String bio;
  final String status; // suggested | pending | accepted
  final String direction; // none | incoming | outgoing
  final bool isOnline;

  const FriendPeerEntity({
    required this.id,
    required this.peerId,
    required this.fullName,
    required this.username,
    required this.className,
    required this.major,
    this.mutualFriends = 0,
    this.commonCourses = '',
    this.bio = '',
    required this.status,
    required this.direction,
    this.isOnline = false,
  });

  FriendPeerEntity copyWith({String? status, String? direction}) {
    return FriendPeerEntity(
      id: id,
      peerId: peerId,
      fullName: fullName,
      username: username,
      className: className,
      major: major,
      mutualFriends: mutualFriends,
      commonCourses: commonCourses,
      bio: bio,
      status: status ?? this.status,
      direction: direction ?? this.direction,
      isOnline: isOnline,
    );
  }

  @override
  List<Object?> get props => [
        id,
        peerId,
        fullName,
        username,
        className,
        major,
        mutualFriends,
        commonCourses,
        bio,
        status,
        direction,
        isOnline,
      ];
}

class FriendListEntity extends Equatable {
  final String id;
  final String name;
  final List<String> memberIds;

  const FriendListEntity({
    required this.id,
    required this.name,
    required this.memberIds,
  });

  @override
  List<Object?> get props => [id, name, memberIds];
}
