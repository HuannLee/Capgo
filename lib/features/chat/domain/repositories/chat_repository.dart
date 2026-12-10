import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/chat_entities.dart';

abstract class ChatRepository {
  Future<Either<Failure, List<ConversationEntity>>> getConversations({
    String filter = 'all',
  });

  Future<Either<Failure, ConversationEntity>> createDirectConversation(
    FriendPeerEntity peer,
  );

  Future<Either<Failure, ConversationEntity>> createGroupConversation({
    required String name,
    required List<FriendPeerEntity> members,
    required String creatorId,
    required String creatorName,
  });

  Future<Either<Failure, ConversationEntity?>> getConversationById(
    String conversationId,
  );

  Future<Either<Failure, Unit>> updateGroupPermissions({
    required String conversationId,
    required Map<String, Map<String, bool>> matrix,
    required bool requireApproval,
  });

  Future<Either<Failure, Unit>> markConversationRead(String conversationId);

  Future<Either<Failure, Unit>> leaveGroup(String conversationId);

  Future<Either<Failure, List<ChatMessageEntity>>> getMessages(
    String conversationId,
  );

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
  });

  Future<Either<Failure, ChatMessageEntity>> toggleLikeMessage(
    String messageId,
  );

  Future<Either<Failure, ChatMessageEntity>> togglePinMessage(
    String messageId, {
    String category = 'decision',
  });

  Future<Either<Failure, List<ChatMessageEntity>>> getScheduledMessages();

  Future<Either<Failure, Unit>> sendScheduledNow(String messageId);

  Future<Either<Failure, Unit>> cancelScheduledMessage(String messageId);

  Future<Either<Failure, List<ChatMessageEntity>>> searchMessages(String query);

  Future<Either<Failure, List<GroupMemberEntity>>> getGroupMembers(
    String conversationId,
  );

  Future<Either<Failure, Unit>> approveMember(String memberId);

  Future<Either<Failure, Unit>> rejectMember(String memberId);

  Future<Either<Failure, Unit>> updateMemberRole(
    String memberId,
    String role,
  );

  Future<Either<Failure, List<GroupPollEntity>>> getPolls(
    String conversationId,
  );

  Future<Either<Failure, GroupPollEntity>> createPoll({
    required String conversationId,
    required String creatorName,
    required String question,
    required List<String> optionTexts,
    bool allowMultiple = false,
    bool isAnonymous = false,
  });

  Future<Either<Failure, GroupPollEntity>> votePoll({
    required String pollId,
    required String optionId,
  });

  Future<Either<Failure, List<FriendPeerEntity>>> getFriendsAndPeers();

  Future<Either<Failure, Unit>> sendFriendRequest(String peerId);

  Future<Either<Failure, Unit>> acceptFriendRequest(String peerId);

  Future<Either<Failure, Unit>> rejectOrCancelFriendRequest(String peerId);

  Future<Either<Failure, List<FriendListEntity>>> getFriendLists();

  Future<Either<Failure, FriendListEntity>> createFriendList(String name);

  Future<Either<Failure, Unit>> togglePeerInFriendList({
    required String listId,
    required String peerId,
  });
}
