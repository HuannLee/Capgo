import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/env_config.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../auth/data/datasources/auth_local_datasource.dart';
import '../../domain/entities/chat_entities.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_local_datasource.dart';
import '../datasources/chat_remote_datasource.dart';
import '../models/chat_models.dart';

class ChatRepositoryImpl implements ChatRepository {
  static const _demoEmail = 'demo@vku.udn.vn';
  static const _demoId = '00000000-0000-4000-8000-000000000001';

  final ChatLocalDataSource _local;
  final SyncEngine _syncEngine;
  final ChatRemoteDataSource? _remote;
  final NetworkInfo? _networkInfo;
  final bool? _isDemoOverride;
  final Uuid _uuid = const Uuid();

  ChatRepositoryImpl({
    required ChatLocalDataSource local,
    required SyncEngine syncEngine,
    ChatRemoteDataSource? remote,
    NetworkInfo? networkInfo,
    bool? isDemoOverride,
  })  : _local = local,
        _syncEngine = syncEngine,
        _remote = remote,
        _networkInfo = networkInfo,
        _isDemoOverride = isDemoOverride;

  String get _currentUserId {
    if (EnvConfig.isSupabaseConfigured) {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid != null) return uid;
    }
    return _demoId;
  }

  String get _currentUserName {
    if (EnvConfig.isSupabaseConfigured) {
      final name = Supabase.instance.client.auth.currentUser
          ?.userMetadata?['full_name'] as String?;
      if (name != null && name.isNotEmpty) return name;
    }
    return 'Nguyễn An';
  }

  Future<bool> _isDemoUser() async {
    if (_isDemoOverride != null) return _isDemoOverride;
    if (EnvConfig.isSupabaseConfigured) {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        return user.email?.trim().toLowerCase() == _demoEmail;
      }
    }
    if (sl.isRegistered<AuthLocalDataSource>()) {
      final cached = await sl<AuthLocalDataSource>().getCachedUser();
      if (cached != null) {
        return cached.email.trim().toLowerCase() == _demoEmail;
      }
    }
    return false;
  }

  Future<bool> _isOnline() async {
    if (_networkInfo == null) return false;
    return _networkInfo.isConnected;
  }

  Future<void> _ensureSeeded() async {
    if (await _isDemoUser()) {
      await _local.seedChatDataIfEmpty(_currentUserId, _currentUserName);
    }
  }

  @override
  Future<Either<Failure, List<ConversationEntity>>> getConversations({
    String filter = 'all',
  }) async {
    try {
      await _ensureSeeded();
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          final remoteConvs = await _remote.fetchConversations(_currentUserId);
          if (remoteConvs.isNotEmpty) {
            await _local.upsertConversations(remoteConvs);
          }
        } catch (_) {}
      }
      final list = await _local.getConversations(filter: filter);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải danh sách tin nhắn: $e'));
    }
  }

  @override
  Future<Either<Failure, ConversationEntity?>> getConversationById(
    String conversationId,
  ) async {
    try {
      await _ensureSeeded();
      final conv = await _local.getConversationById(conversationId);
      return Right(conv);
    } catch (e) {
      return Left(CacheFailure('Không thể tải thông tin cuộc trò chuyện: $e'));
    }
  }

  @override
  Future<Either<Failure, ConversationEntity>> createDirectConversation(
    FriendPeerEntity peer,
  ) async {
    try {
      await _ensureSeeded();
      final all = await _local.getConversations();
      for (final c in all) {
        if (!c.isGroup && c.peerId == peer.peerId) {
          return Right(c);
        }
      }

      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          final remoteConv = await _remote.createOrGetDirectConversation(
            currentUserId: _currentUserId,
            peer: peer,
          );
          if (remoteConv != null) {
            await _local.upsertConversation(remoteConv);
            return Right(remoteConv);
          }
        } catch (_) {}
      }

      final conv = ConversationModel(
        id: _uuid.v4(),
        title: peer.fullName,
        isGroup: false,
        peerId: peer.peerId,
        lastMessageText: 'Bắt đầu cuộc trò chuyện cùng ${peer.fullName}',
        lastMessageAt: DateTime.now(),
        permissionsMatrix: ChatLocalDataSourceImpl.defaultPermissions,
      );
      await _local.upsertConversation(conv);
      await _syncEngine.enqueue(
        tableName: 'conversations',
        recordId: conv.id,
        operation: SyncOperation.upsert,
        payload: conv.toSupabasePayload(_currentUserId),
      );
      return Right(conv);
    } catch (e) {
      return Left(CacheFailure('Không thể tạo cuộc trò chuyện: $e'));
    }
  }

  @override
  Future<Either<Failure, ConversationEntity>> createGroupConversation({
    required String name,
    required List<FriendPeerEntity> members,
    required String creatorId,
    required String creatorName,
  }) async {
    try {
      await _ensureSeeded();
      final convId = _uuid.v4();
      final uid = creatorId.isEmpty ? _currentUserId : creatorId;
      final uname = creatorName.isEmpty ? _currentUserName : creatorName;
      final conv = ConversationModel(
        id: convId,
        title: name,
        isGroup: true,
        lastMessageText: '$uname đã tạo nhóm $name (${members.length + 1} thành viên)',
        lastMessageAt: DateTime.now(),
        permissionsMatrix: ChatLocalDataSourceImpl.defaultPermissions,
      );
      await _local.upsertConversation(conv);

      await _local.upsertMember(
        GroupMemberModel(
          id: _uuid.v4(),
          conversationId: convId,
          userId: uid,
          fullName: uname,
          className: 'CNTT 24A',
          role: 'admin',
          status: 'active',
        ),
      );
      for (final m in members) {
        await _local.upsertMember(
          GroupMemberModel(
            id: _uuid.v4(),
            conversationId: convId,
            userId: m.peerId,
            fullName: m.fullName,
            className: m.className,
            role: 'member',
            status: 'active',
          ),
        );
      }

      var syncedRemotely = false;
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          await _remote.createGroupConversation(
            conversationId: conv.id,
            title: conv.title,
            creatorId: uid,
            memberIds: members.map((m) => m.peerId).toList(),
            lastMessageText: conv.lastMessageText,
          );
          syncedRemotely = true;
        } catch (_) {}
      }
      if (!syncedRemotely) {
        await _syncEngine.enqueue(
          tableName: 'conversations',
          recordId: conv.id,
          operation: SyncOperation.upsert,
          payload: conv.toSupabasePayload(uid),
        );
      }
      return Right(conv);
    } catch (e) {
      return Left(CacheFailure('Không thể tạo nhóm mới: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateGroupPermissions({
    required String conversationId,
    required Map<String, Map<String, bool>> matrix,
    required bool requireApproval,
  }) async {
    try {
      final conv = await _local.getConversationById(conversationId);
      if (conv == null) {
        return const Left(CacheFailure('Không tìm thấy nhóm chat.'));
      }
      final updated = ConversationModel(
        id: conv.id,
        title: conv.title,
        isGroup: conv.isGroup,
        peerId: conv.peerId,
        lastMessageText: conv.lastMessageText,
        lastMessageAt: conv.lastMessageAt,
        unreadCount: conv.unreadCount,
        permissionsMatrix: matrix,
        requireApproval: requireApproval,
      );
      await _local.upsertConversation(updated);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể lưu phân quyền nhóm: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> markConversationRead(
    String conversationId,
  ) async {
    try {
      final conv = await _local.getConversationById(conversationId);
      if (conv == null) return const Right(unit);
      await _local.upsertConversation(
        ConversationModel(
          id: conv.id,
          title: conv.title,
          isGroup: conv.isGroup,
          peerId: conv.peerId,
          lastMessageText: conv.lastMessageText,
          lastMessageAt: conv.lastMessageAt,
          unreadCount: 0,
          permissionsMatrix: conv.permissionsMatrix,
          requireApproval: conv.requireApproval,
        ),
      );
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Lỗi cập nhật đã đọc: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> leaveGroup(String conversationId) async {
    try {
      await _local.deleteConversation(conversationId);
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          await _remote.leaveGroup(
            conversationId: conversationId,
            userId: _currentUserId,
          );
        } catch (_) {}
      }
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể rời nhóm: $e'));
    }
  }

  @override
  Future<Either<Failure, List<ChatMessageEntity>>> getMessages(
    String conversationId,
  ) async {
    try {
      await _ensureSeeded();
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          final remoteMsgs = await _remote.fetchMessages(conversationId);
          if (remoteMsgs.isNotEmpty) {
            await _local.upsertMessages(remoteMsgs);
          }
        } catch (_) {}
      }
      final list = await _local.getMessages(conversationId);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải tin nhắn: $e'));
    }
  }

  @override
  Future<Either<Failure, ChatMessageEntity>> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String content,
    String messageType = 'text',
    List<String> mediaUrls = const [],
    String? fileName,
    int? fileSizeBytes,
    DateTime? scheduledAt,
  }) async {
    try {
      final isScheduled =
          scheduledAt != null && scheduledAt.isAfter(DateTime.now());
      final uid = senderId.isEmpty ? _currentUserId : senderId;
      final uname = senderName.isEmpty ? _currentUserName : senderName;

      final msg = ChatMessageModel(
        id: _uuid.v4(),
        conversationId: conversationId,
        senderId: uid,
        senderName: uname,
        content: content,
        messageType: messageType,
        mediaUrls: mediaUrls,
        fileName: fileName,
        fileSizeBytes: fileSizeBytes,
        scheduledAt: scheduledAt,
        isSent: !isScheduled,
        createdAt: DateTime.now(),
      );
      await _local.upsertMessage(msg);
      final isDemo = await _isDemoUser();
      var syncedRemotely = false;
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          await _remote.sendMessage(msg);
          syncedRemotely = true;
        } catch (_) {}
      }
      if (!syncedRemotely) {
        await _syncEngine.enqueue(
          tableName: 'messages',
          recordId: msg.id,
          operation: SyncOperation.upsert,
          payload: msg.toSupabasePayload(),
        );
      }
      return Right(msg);
    } catch (e) {
      return Left(CacheFailure('Không thể gửi tin nhắn: $e'));
    }
  }

  @override
  Future<Either<Failure, ChatMessageEntity>> toggleLikeMessage(
    String messageId,
  ) async {
    try {
      final existing = await _local.getMessageById(messageId);
      if (existing == null) {
        return const Left(CacheFailure('Không tìm thấy tin nhắn.'));
      }
      final nextLiked = !existing.isLiked;
      final updated = ChatMessageModel(
        id: existing.id,
        conversationId: existing.conversationId,
        senderId: existing.senderId,
        senderName: existing.senderName,
        content: existing.content,
        messageType: existing.messageType,
        mediaUrls: existing.mediaUrls,
        fileName: existing.fileName,
        fileSizeBytes: existing.fileSizeBytes,
        isPinned: existing.isPinned,
        pinCategory: existing.pinCategory,
        scheduledAt: existing.scheduledAt,
        isSent: existing.isSent,
        likesCount: (existing.likesCount + (nextLiked ? 1 : -1)).clamp(0, 9999),
        isLiked: nextLiked,
        createdAt: existing.createdAt,
      );
      await _local.upsertMessage(updated);
      return Right(updated);
    } catch (e) {
      return Left(CacheFailure('Không thể thả tim tin nhắn: $e'));
    }
  }

  @override
  Future<Either<Failure, ChatMessageEntity>> togglePinMessage(
    String messageId, {
    String category = 'decision',
  }) async {
    try {
      final existing = await _local.getMessageById(messageId);
      if (existing == null) {
        return const Left(CacheFailure('Không tìm thấy tin nhắn.'));
      }
      final updated = ChatMessageModel(
        id: existing.id,
        conversationId: existing.conversationId,
        senderId: existing.senderId,
        senderName: existing.senderName,
        content: existing.content,
        messageType: existing.messageType,
        mediaUrls: existing.mediaUrls,
        fileName: existing.fileName,
        fileSizeBytes: existing.fileSizeBytes,
        isPinned: !existing.isPinned,
        pinCategory: existing.isPinned ? 'general' : category,
        scheduledAt: existing.scheduledAt,
        isSent: existing.isSent,
        likesCount: existing.likesCount,
        isLiked: existing.isLiked,
        createdAt: existing.createdAt,
      );
      await _local.upsertMessage(updated);
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          await _remote.updateMessagePin(
            messageId: updated.id,
            isPinned: updated.isPinned,
            pinCategory: updated.pinCategory,
          );
        } catch (_) {}
      }
      return Right(updated);
    } catch (e) {
      return Left(CacheFailure('Không thể ghim tin nhắn: $e'));
    }
  }

  @override
  Future<Either<Failure, List<ChatMessageEntity>>> getScheduledMessages() async {
    try {
      await _ensureSeeded();
      final list = await _local.getScheduledMessages();
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải tin nhắn hẹn giờ: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> sendScheduledNow(String messageId) async {
    try {
      final existing = await _local.getMessageById(messageId);
      if (existing == null) return const Right(unit);
      final sent = ChatMessageModel(
        id: existing.id,
        conversationId: existing.conversationId,
        senderId: existing.senderId,
        senderName: existing.senderName,
        content: existing.content,
        messageType: existing.messageType,
        mediaUrls: existing.mediaUrls,
        fileName: existing.fileName,
        fileSizeBytes: existing.fileSizeBytes,
        isPinned: existing.isPinned,
        pinCategory: existing.pinCategory,
        scheduledAt: null,
        isSent: true,
        likesCount: existing.likesCount,
        isLiked: existing.isLiked,
        createdAt: DateTime.now(),
      );
      await _local.upsertMessage(sent);
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          await _remote.sendMessage(sent);
        } catch (_) {}
      }
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể gửi ngay tin hẹn giờ: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> cancelScheduledMessage(String messageId) async {
    try {
      await _local.deleteMessage(messageId);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể hủy tin hẹn giờ: $e'));
    }
  }

  @override
  Future<Either<Failure, List<ChatMessageEntity>>> searchMessages(
    String query,
  ) async {
    try {
      await _ensureSeeded();
      final list = await _local.searchMessages(query);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Tìm kiếm tin nhắn lỗi: $e'));
    }
  }

  @override
  Future<Either<Failure, List<GroupMemberEntity>>> getGroupMembers(
    String conversationId,
  ) async {
    try {
      await _ensureSeeded();
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          final remoteMembers = await _remote.fetchGroupMembers(conversationId);
          for (final m in remoteMembers) {
            await _local.upsertMember(m);
          }
        } catch (_) {}
      }
      final list = await _local.getGroupMembers(conversationId);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải thành viên nhóm: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> approveMember(String memberId) async {
    try {
      final m = await _local.getMemberById(memberId);
      if (m == null) return const Right(unit);
      await _local.upsertMember(
        GroupMemberModel(
          id: m.id,
          conversationId: m.conversationId,
          userId: m.userId,
          fullName: m.fullName,
          className: 'CNTT 24A',
          role: m.role,
          status: 'active',
        ),
      );
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể phê duyệt thành viên: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> rejectMember(String memberId) async {
    try {
      await _local.deleteMember(memberId);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể từ chối thành viên: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateMemberRole(
    String memberId,
    String role,
  ) async {
    try {
      final m = await _local.getMemberById(memberId);
      if (m == null) return const Right(unit);
      await _local.upsertMember(
        GroupMemberModel(
          id: m.id,
          conversationId: m.conversationId,
          userId: m.userId,
          fullName: m.fullName,
          className: m.className,
          role: role,
          status: m.status,
        ),
      );
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể đổi vai trò: $e'));
    }
  }

  @override
  Future<Either<Failure, List<GroupPollEntity>>> getPolls(
    String conversationId,
  ) async {
    try {
      await _ensureSeeded();
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          final remotePolls = await _remote.fetchPolls(
            conversationId,
            _currentUserId,
          );
          for (final p in remotePolls) {
            await _local.upsertPoll(p);
          }
        } catch (_) {}
      }
      final list = await _local.getPolls(conversationId);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải bình chọn: $e'));
    }
  }

  @override
  Future<Either<Failure, GroupPollEntity>> createPoll({
    required String conversationId,
    required String creatorName,
    required String question,
    required List<String> optionTexts,
    bool allowMultiple = false,
    bool isAnonymous = false,
  }) async {
    try {
      final opts = List.generate(
        optionTexts.length,
        (i) => PollOptionEntity(id: '${i + 1}', text: optionTexts[i], votes: 0),
      );
      final poll = GroupPollModel(
        id: _uuid.v4(),
        conversationId: conversationId,
        creatorName: creatorName.isEmpty ? _currentUserName : creatorName,
        question: question,
        options: opts,
        allowMultiple: allowMultiple,
        isAnonymous: isAnonymous,
        closesAt: DateTime.now().add(const Duration(days: 1)),
        createdAt: DateTime.now(),
      );
      await _local.upsertPoll(poll);
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          await _remote.upsertPoll(
            poll: poll,
            creatorId: _currentUserId,
            currentUserId: _currentUserId,
          );
        } catch (_) {}
      }
      return Right(poll);
    } catch (e) {
      return Left(CacheFailure('Không thể tạo bình chọn: $e'));
    }
  }

  @override
  Future<Either<Failure, GroupPollEntity>> votePoll({
    required String pollId,
    required String optionId,
  }) async {
    try {
      final poll = await _local.getPollById(pollId);
      if (poll == null) {
        return const Left(CacheFailure('Không tìm thấy bình chọn.'));
      }
      final updatedOpts = poll.options.map((opt) {
        if (opt.id == optionId) {
          final nextVoted = !opt.votedByMe;
          return opt.copyWith(
            votedByMe: nextVoted,
            votes: (opt.votes + (nextVoted ? 1 : -1)).clamp(0, 9999),
          );
        }
        if (!poll.allowMultiple && opt.votedByMe) {
          return opt.copyWith(
            votedByMe: false,
            votes: (opt.votes - 1).clamp(0, 9999),
          );
        }
        return opt;
      }).toList();

      final updated = GroupPollModel(
        id: poll.id,
        conversationId: poll.conversationId,
        creatorName: poll.creatorName,
        question: poll.question,
        options: updatedOpts,
        allowMultiple: poll.allowMultiple,
        isAnonymous: poll.isAnonymous,
        closesAt: poll.closesAt,
        isClosed: poll.isClosed,
        createdAt: poll.createdAt,
      );
      await _local.upsertPoll(updated);
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          await _remote.upsertPoll(
            poll: updated,
            creatorId: _currentUserId,
            currentUserId: _currentUserId,
          );
        } catch (_) {}
      }
      return Right(updated);
    } catch (e) {
      return Left(CacheFailure('Không thể ghi nhận phiếu bầu: $e'));
    }
  }

  @override
  Future<Either<Failure, List<FriendPeerEntity>>> getFriendsAndPeers() async {
    try {
      await _ensureSeeded();
      final isDemo = await _isDemoUser();
      if (!isDemo && _remote != null && await _isOnline()) {
        try {
          final remotePeers = await _remote.fetchDiscoverablePeersAndFriendships(
            _currentUserId,
          );
          await _local.replacePeers(remotePeers);
          return Right(remotePeers);
        } catch (_) {}
      }
      final list = await _local.getPeers();
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải danh sách bạn học: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> sendFriendRequest(String peerId) async {
    try {
      final p = await _local.getPeerByPeerId(peerId);
      if (p != null) {
        await _local.upsertPeer(
          FriendPeerModel(
            id: p.id,
            peerId: p.peerId,
            fullName: p.fullName,
            username: p.username,
            className: p.className,
            major: p.major,
            mutualFriends: p.mutualFriends,
            commonCourses: p.commonCourses,
            bio: p.bio,
            status: 'pending',
            direction: 'outgoing',
            isOnline: p.isOnline,
          ),
        );
      }
      if (_remote != null && await _isOnline()) {
        await _remote.sendFriendRequest(
          currentUserId: _currentUserId,
          peerId: peerId,
        );
      }
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể gửi lời mời kết bạn: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> acceptFriendRequest(String peerId) async {
    try {
      final p = await _local.getPeerByPeerId(peerId);
      if (p != null) {
        await _local.upsertPeer(
          FriendPeerModel(
            id: p.id,
            peerId: p.peerId,
            fullName: p.fullName,
            username: p.username,
            className: p.className,
            major: p.major,
            mutualFriends: p.mutualFriends,
            commonCourses: p.commonCourses,
            bio: p.bio,
            status: 'accepted',
            direction: 'none',
            isOnline: true,
          ),
        );
      }
      if (_remote != null && await _isOnline()) {
        await _remote.acceptFriendRequest(
          currentUserId: _currentUserId,
          peerId: peerId,
        );
      }
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể chấp nhận lời mời: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> rejectOrCancelFriendRequest(
    String peerId,
  ) async {
    try {
      final p = await _local.getPeerByPeerId(peerId);
      if (p != null) {
        await _local.upsertPeer(
          FriendPeerModel(
            id: p.id,
            peerId: p.peerId,
            fullName: p.fullName,
            username: p.username,
            className: p.className,
            major: p.major,
            mutualFriends: p.mutualFriends,
            commonCourses: p.commonCourses,
            bio: p.bio,
            status: 'suggested',
            direction: 'none',
            isOnline: false,
          ),
        );
      }
      if (_remote != null && await _isOnline()) {
        await _remote.rejectOrCancelFriendRequest(
          currentUserId: _currentUserId,
          peerId: peerId,
        );
      }
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể hủy lời mời: $e'));
    }
  }

  @override
  Future<Either<Failure, List<FriendListEntity>>> getFriendLists() async {
    try {
      await _ensureSeeded();
      final list = await _local.getFriendLists();
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải nhóm bạn bè: $e'));
    }
  }

  @override
  Future<Either<Failure, FriendListEntity>> createFriendList(String name) async {
    try {
      final list = FriendListModel(
        id: _uuid.v4(),
        name: name,
        memberIds: const [],
      );
      await _local.upsertFriendList(list);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tạo nhóm bạn: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> togglePeerInFriendList({
    required String listId,
    required String peerId,
  }) async {
    try {
      final existing = await _local.getFriendListById(listId);
      if (existing == null) return const Right(unit);
      final ids = [...existing.memberIds];
      if (ids.contains(peerId)) {
        ids.remove(peerId);
      } else {
        ids.add(peerId);
      }
      await _local.upsertFriendList(
        FriendListModel(id: existing.id, name: existing.name, memberIds: ids),
      );
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể cập nhật nhóm bạn: $e'));
    }
  }
}
