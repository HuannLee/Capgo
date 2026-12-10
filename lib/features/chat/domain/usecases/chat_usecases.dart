import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/chat_entities.dart';
import '../repositories/chat_repository.dart';

class GetConversationsUseCase {
  final ChatRepository _repository;
  const GetConversationsUseCase(this._repository);

  Future<Either<Failure, List<ConversationEntity>>> call({
    String filter = 'all',
  }) =>
      _repository.getConversations(filter: filter);
}

class CreateDirectConversationUseCase {
  final ChatRepository _repository;
  const CreateDirectConversationUseCase(this._repository);

  Future<Either<Failure, ConversationEntity>> call(FriendPeerEntity peer) =>
      _repository.createDirectConversation(peer);
}

class CreateGroupUseCase {
  final ChatRepository _repository;
  const CreateGroupUseCase(this._repository);

  Future<Either<Failure, ConversationEntity>> call({
    required String name,
    required List<FriendPeerEntity> members,
    required String creatorId,
    required String creatorName,
  }) async {
    if (name.trim().isEmpty) {
      return const Left(ValidationFailure('Vui lòng nhập tên nhóm chat.'));
    }
    if (members.isEmpty) {
      return const Left(
        ValidationFailure('Chọn ít nhất 1 thành viên để tạo nhóm.'),
      );
    }
    return _repository.createGroupConversation(
      name: name.trim(),
      members: members,
      creatorId: creatorId,
      creatorName: creatorName,
    );
  }
}

class SendMessageUseCase {
  final ChatRepository _repository;
  const SendMessageUseCase(this._repository);

  Future<Either<Failure, ChatMessageEntity>> call({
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
    if (content.trim().isEmpty &&
        mediaUrls.isEmpty &&
        (fileName == null || fileName.isEmpty)) {
      return const Left(
        ValidationFailure('Nội dung tin nhắn không được để trống.'),
      );
    }
    return _repository.sendMessage(
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      content: content.trim(),
      messageType: messageType,
      mediaUrls: mediaUrls,
      fileName: fileName,
      fileSizeBytes: fileSizeBytes,
      scheduledAt: scheduledAt,
    );
  }
}

class CreatePollUseCase {
  final ChatRepository _repository;
  const CreatePollUseCase(this._repository);

  Future<Either<Failure, GroupPollEntity>> call({
    required String conversationId,
    required String creatorName,
    required String question,
    required List<String> optionTexts,
    bool allowMultiple = false,
    bool isAnonymous = false,
  }) async {
    if (question.trim().isEmpty) {
      return const Left(
        ValidationFailure('Vui lòng nhập câu hỏi bình chọn.'),
      );
    }
    final validOptions =
        optionTexts.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (validOptions.length < 2) {
      return const Left(
        ValidationFailure('Bình chọn cần ít nhất 2 phương án hợp lệ.'),
      );
    }
    return _repository.createPoll(
      conversationId: conversationId,
      creatorName: creatorName,
      question: question.trim(),
      optionTexts: validOptions,
      allowMultiple: allowMultiple,
      isAnonymous: isAnonymous,
    );
  }
}

class ManageMessagesUseCase {
  final ChatRepository _repository;
  const ManageMessagesUseCase(this._repository);

  Future<Either<Failure, List<ChatMessageEntity>>> getMessages(
    String conversationId,
  ) =>
      _repository.getMessages(conversationId);

  Future<Either<Failure, ChatMessageEntity>> toggleLike(String messageId) =>
      _repository.toggleLikeMessage(messageId);

  Future<Either<Failure, ChatMessageEntity>> togglePin(
    String messageId, {
    String category = 'decision',
  }) =>
      _repository.togglePinMessage(messageId, category: category);

  Future<Either<Failure, List<ChatMessageEntity>>> getScheduled() =>
      _repository.getScheduledMessages();

  Future<Either<Failure, Unit>> sendScheduledNow(String messageId) =>
      _repository.sendScheduledNow(messageId);

  Future<Either<Failure, Unit>> cancelScheduled(String messageId) =>
      _repository.cancelScheduledMessage(messageId);

  Future<Either<Failure, List<ChatMessageEntity>>> search(String query) =>
      _repository.searchMessages(query);

  Future<Either<Failure, Unit>> markRead(String conversationId) =>
      _repository.markConversationRead(conversationId);
}

class ManageGroupUseCase {
  final ChatRepository _repository;
  const ManageGroupUseCase(this._repository);

  Future<Either<Failure, ConversationEntity?>> getGroup(
    String conversationId,
  ) =>
      _repository.getConversationById(conversationId);

  Future<Either<Failure, List<GroupMemberEntity>>> getMembers(
    String conversationId,
  ) =>
      _repository.getGroupMembers(conversationId);

  Future<Either<Failure, Unit>> approveMember(String memberId) =>
      _repository.approveMember(memberId);

  Future<Either<Failure, Unit>> rejectMember(String memberId) =>
      _repository.rejectMember(memberId);

  Future<Either<Failure, Unit>> updateRole(String memberId, String role) =>
      _repository.updateMemberRole(memberId, role);

  Future<Either<Failure, Unit>> updatePermissions({
    required String conversationId,
    required Map<String, Map<String, bool>> matrix,
    required bool requireApproval,
  }) =>
      _repository.updateGroupPermissions(
        conversationId: conversationId,
        matrix: matrix,
        requireApproval: requireApproval,
      );

  Future<Either<Failure, List<GroupPollEntity>>> getPolls(
    String conversationId,
  ) =>
      _repository.getPolls(conversationId);

  Future<Either<Failure, GroupPollEntity>> votePoll({
    required String pollId,
    required String optionId,
  }) =>
      _repository.votePoll(pollId: pollId, optionId: optionId);

  Future<Either<Failure, Unit>> leaveGroup(String conversationId) =>
      _repository.leaveGroup(conversationId);
}

class ManageFriendsUseCase {
  final ChatRepository _repository;
  const ManageFriendsUseCase(this._repository);

  Future<Either<Failure, List<FriendPeerEntity>>> getPeers() =>
      _repository.getFriendsAndPeers();

  Future<Either<Failure, Unit>> sendRequest(String peerId) =>
      _repository.sendFriendRequest(peerId);

  Future<Either<Failure, Unit>> acceptRequest(String peerId) =>
      _repository.acceptFriendRequest(peerId);

  Future<Either<Failure, Unit>> rejectOrCancel(String peerId) =>
      _repository.rejectOrCancelFriendRequest(peerId);

  Future<Either<Failure, List<FriendListEntity>>> getLists() =>
      _repository.getFriendLists();

  Future<Either<Failure, FriendListEntity>> createList(String name) async {
    if (name.trim().isEmpty) {
      return const Left(ValidationFailure('Vui lòng nhập tên nhóm bạn bè.'));
    }
    return _repository.createFriendList(name.trim());
  }

  Future<Either<Failure, Unit>> togglePeerInList({
    required String listId,
    required String peerId,
  }) =>
      _repository.togglePeerInFriendList(listId: listId, peerId: peerId);
}
