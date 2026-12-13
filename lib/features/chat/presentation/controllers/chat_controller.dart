import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/chat_entities.dart';
import '../../domain/usecases/chat_usecases.dart';

class ConversationsState {
  final bool isLoading;
  final String filter; // all | unread | group
  final List<ConversationEntity> conversations;

  const ConversationsState({
    this.isLoading = false,
    this.filter = 'all',
    this.conversations = const [],
  });

  ConversationsState copyWith({
    bool? isLoading,
    String? filter,
    List<ConversationEntity>? conversations,
  }) {
    return ConversationsState(
      isLoading: isLoading ?? this.isLoading,
      filter: filter ?? this.filter,
      conversations: conversations ?? this.conversations,
    );
  }
}

class ConversationsController extends Notifier<ConversationsState> {
  @override
  ConversationsState build() {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    Future.microtask(() => load(filter: 'all'));
    return const ConversationsState(isLoading: true);
  }

  Future<void> load({String? filter}) async {
    final targetFilter = filter ?? state.filter;
    if (!sl.isRegistered<GetConversationsUseCase>()) {
      state = state.copyWith(isLoading: false, filter: targetFilter);
      return;
    }
    state = state.copyWith(isLoading: true, filter: targetFilter);
    final res = await sl<GetConversationsUseCase>()(filter: targetFilter);
    res.fold(
      (_) => state = state.copyWith(isLoading: false),
      (list) => state = state.copyWith(isLoading: false, conversations: list),
    );
  }

  Future<ConversationEntity?> openDirectChat(FriendPeerEntity peer) async {
    final res = await sl<CreateDirectConversationUseCase>()(peer);
    return res.fold((_) => null, (conv) {
      load();
      return conv;
    });
  }

  Future<String?> createGroup({
    required String name,
    required List<FriendPeerEntity> members,
    required String creatorId,
    required String creatorName,
    required void Function(ConversationEntity conv) onCreated,
  }) async {
    final res = await sl<CreateGroupUseCase>()(
      name: name,
      members: members,
      creatorId: creatorId,
      creatorName: creatorName,
    );
    return res.fold(
      (f) => f.message,
      (conv) {
        load();
        onCreated(conv);
        return null;
      },
    );
  }
}

final conversationsControllerProvider =
    NotifierProvider<ConversationsController, ConversationsState>(
  ConversationsController.new,
);

class ChatRoomState {
  final bool isLoading;
  final ConversationEntity? conversation;
  final List<ChatMessageEntity> messages;
  final int initialUnreadCount;

  const ChatRoomState({
    this.isLoading = false,
    this.conversation,
    this.messages = const [],
    this.initialUnreadCount = 0,
  });

  List<ChatMessageEntity> get pinnedMessages =>
      messages.where((m) => m.isPinned).toList();

  ChatRoomState copyWith({
    bool? isLoading,
    ConversationEntity? conversation,
    List<ChatMessageEntity>? messages,
    int? initialUnreadCount,
  }) {
    return ChatRoomState(
      isLoading: isLoading ?? this.isLoading,
      conversation: conversation ?? this.conversation,
      messages: messages ?? this.messages,
      initialUnreadCount: initialUnreadCount ?? this.initialUnreadCount,
    );
  }
}

class ChatRoomController extends FamilyNotifier<ChatRoomState, String> {
  @override
  ChatRoomState build(String arg) {
    Future.microtask(load);
    return const ChatRoomState(isLoading: true);
  }

  Future<void> load() async {
    if (!sl.isRegistered<ManageMessagesUseCase>()) {
      state = state.copyWith(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true);
    final convRes = await sl<ManageGroupUseCase>().getGroup(arg);
    final conv = convRes.fold((_) => null, (c) => c);
    final unreadBeforeRead = conv?.unreadCount ?? 0;

    await sl<ManageMessagesUseCase>().markRead(arg);
    final msgRes = await sl<ManageMessagesUseCase>().getMessages(arg);

    final msgs = msgRes.fold((_) => <ChatMessageEntity>[], (m) => m);
    state = state.copyWith(
      isLoading: false,
      conversation: conv,
      messages: msgs,
      initialUnreadCount: state.initialUnreadCount > 0
          ? state.initialUnreadCount
          : unreadBeforeRead,
    );
    ref.read(conversationsControllerProvider.notifier).load();
  }

  Future<void> sendMessage({
    required String senderId,
    required String senderName,
    required String content,
    String messageType = 'text',
    List<String> mediaUrls = const [],
    String? fileName,
    int? fileSizeBytes,
  }) async {
    final res = await sl<SendMessageUseCase>()(
      conversationId: arg,
      senderId: senderId,
      senderName: senderName,
      content: content,
      messageType: messageType,
      mediaUrls: mediaUrls,
      fileName: fileName,
      fileSizeBytes: fileSizeBytes,
    );
    res.fold((_) {}, (created) {
      state = state.copyWith(messages: [...state.messages, created]);
      ref.read(conversationsControllerProvider.notifier).load();
    });
  }

  Future<void> toggleLike(String messageId) async {
    final res = await sl<ManageMessagesUseCase>().toggleLike(messageId);
    res.fold((_) {}, (updated) {
      state = state.copyWith(
        messages: [
          for (final m in state.messages) m.id == messageId ? updated : m,
        ],
      );
    });
  }

  Future<void> togglePin(String messageId, {String category = 'decision'}) async {
    final res = await sl<ManageMessagesUseCase>().togglePin(
      messageId,
      category: category,
    );
    res.fold((_) {}, (updated) {
      state = state.copyWith(
        messages: [
          for (final m in state.messages) m.id == messageId ? updated : m,
        ],
      );
    });
  }

  Future<ChatMessageEntity?> sendAndPinSummary({
    required String senderId,
    required String senderName,
    required String summaryText,
  }) async {
    if (!sl.isRegistered<SendMessageUseCase>() ||
        !sl.isRegistered<ManageMessagesUseCase>()) {
      return null;
    }
    final sendRes = await sl<SendMessageUseCase>()(
      conversationId: arg,
      senderId: senderId,
      senderName: senderName,
      content: summaryText,
    );
    final created = sendRes.fold((_) => null, (m) => m);
    if (created == null) return null;

    final pinRes = await sl<ManageMessagesUseCase>().togglePin(
      created.id,
      category: 'decision',
    );
    final pinnedMsg = pinRes.fold((_) => created, (u) => u);
    state = state.copyWith(messages: [...state.messages, pinnedMsg]);
    ref.read(conversationsControllerProvider.notifier).load();
    return pinnedMsg;
  }
}

final chatRoomControllerProvider =
    NotifierProvider.family<ChatRoomController, ChatRoomState, String>(
  ChatRoomController.new,
);

class GroupManagementState {
  final bool isLoading;
  final ConversationEntity? group;
  final List<GroupMemberEntity> members;
  final List<GroupPollEntity> polls;

  const GroupManagementState({
    this.isLoading = false,
    this.group,
    this.members = const [],
    this.polls = const [],
  });

  List<GroupMemberEntity> get activeMembers =>
      members.where((m) => m.status == 'active').toList();

  List<GroupMemberEntity> get pendingMembers =>
      members.where((m) => m.status == 'pending').toList();

  GroupManagementState copyWith({
    bool? isLoading,
    ConversationEntity? group,
    List<GroupMemberEntity>? members,
    List<GroupPollEntity>? polls,
  }) {
    return GroupManagementState(
      isLoading: isLoading ?? this.isLoading,
      group: group ?? this.group,
      members: members ?? this.members,
      polls: polls ?? this.polls,
    );
  }
}

class GroupManagementController
    extends FamilyNotifier<GroupManagementState, String> {
  @override
  GroupManagementState build(String arg) {
    Future.microtask(load);
    return const GroupManagementState(isLoading: true);
  }

  Future<void> load() async {
    if (!sl.isRegistered<ManageGroupUseCase>()) {
      state = state.copyWith(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true);
    final gRes = await sl<ManageGroupUseCase>().getGroup(arg);
    final mRes = await sl<ManageGroupUseCase>().getMembers(arg);
    final pRes = await sl<ManageGroupUseCase>().getPolls(arg);

    state = state.copyWith(
      isLoading: false,
      group: gRes.fold((_) => null, (g) => g),
      members: mRes.fold((_) => const [], (m) => m),
      polls: pRes.fold((_) => const [], (p) => p),
    );
  }

  Future<void> approveMember(String memberId) async {
    await sl<ManageGroupUseCase>().approveMember(memberId);
    await load();
  }

  Future<void> rejectMember(String memberId) async {
    await sl<ManageGroupUseCase>().rejectMember(memberId);
    await load();
  }

  Future<void> updateRole(String memberId, String role) async {
    await sl<ManageGroupUseCase>().updateRole(memberId, role);
    await load();
  }

  Future<void> savePermissions({
    required Map<String, Map<String, bool>> matrix,
    required bool requireApproval,
  }) async {
    await sl<ManageGroupUseCase>().updatePermissions(
      conversationId: arg,
      matrix: matrix,
      requireApproval: requireApproval,
    );
    await load();
  }

  Future<String?> createPoll({
    required String creatorName,
    required String question,
    required List<String> options,
    required bool allowMultiple,
    required bool isAnonymous,
  }) async {
    final res = await sl<CreatePollUseCase>()(
      conversationId: arg,
      creatorName: creatorName,
      question: question,
      optionTexts: options,
      allowMultiple: allowMultiple,
      isAnonymous: isAnonymous,
    );
    return res.fold(
      (f) => f.message,
      (created) {
        state = state.copyWith(polls: [created, ...state.polls]);
        return null;
      },
    );
  }

  Future<void> votePoll(String pollId, String optionId) async {
    final res = await sl<ManageGroupUseCase>().votePoll(
      pollId: pollId,
      optionId: optionId,
    );
    res.fold((_) {}, (updated) {
      state = state.copyWith(
        polls: [for (final p in state.polls) p.id == pollId ? updated : p],
      );
    });
  }

  Future<void> leaveGroup() async {
    await sl<ManageGroupUseCase>().leaveGroup(arg);
    ref.read(conversationsControllerProvider.notifier).load();
  }
}

final groupManagementControllerProvider =
    NotifierProvider.family<GroupManagementController, GroupManagementState, String>(
  GroupManagementController.new,
);

class ScheduledMessagesController extends Notifier<List<ChatMessageEntity>> {
  @override
  List<ChatMessageEntity> build() {
    Future.microtask(load);
    return const [];
  }

  Future<void> load() async {
    if (!sl.isRegistered<ManageMessagesUseCase>()) return;
    final res = await sl<ManageMessagesUseCase>().getScheduled();
    res.fold((_) {}, (list) => state = list);
  }

  Future<String?> scheduleMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String content,
    required DateTime scheduledAt,
  }) async {
    final res = await sl<SendMessageUseCase>()(
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      content: content,
      scheduledAt: scheduledAt,
    );
    return res.fold((f) => f.message, (_) {
      load();
      return null;
    });
  }

  Future<void> sendNow(String messageId) async {
    await sl<ManageMessagesUseCase>().sendScheduledNow(messageId);
    await load();
    ref.read(conversationsControllerProvider.notifier).load();
  }

  Future<void> cancel(String messageId) async {
    await sl<ManageMessagesUseCase>().cancelScheduled(messageId);
    await load();
  }
}

final scheduledMessagesControllerProvider =
    NotifierProvider<ScheduledMessagesController, List<ChatMessageEntity>>(
  ScheduledMessagesController.new,
);

class FriendsState {
  final bool isLoading;
  final List<FriendPeerEntity> peers;
  final List<FriendListEntity> friendLists;

  const FriendsState({
    this.isLoading = false,
    this.peers = const [],
    this.friendLists = const [],
  });

  List<FriendPeerEntity> get acceptedFriends =>
      peers.where((p) => p.status == 'accepted').toList();

  List<FriendPeerEntity> get incomingRequests =>
      peers.where((p) => p.status == 'pending' && p.direction == 'incoming').toList();

  List<FriendPeerEntity> get outgoingRequests =>
      peers.where((p) => p.status == 'pending' && p.direction == 'outgoing').toList();

  List<FriendPeerEntity> get discoveryPeers =>
      peers.where((p) => p.status != 'accepted').toList();

  FriendsState copyWith({
    bool? isLoading,
    List<FriendPeerEntity>? peers,
    List<FriendListEntity>? friendLists,
  }) {
    return FriendsState(
      isLoading: isLoading ?? this.isLoading,
      peers: peers ?? this.peers,
      friendLists: friendLists ?? this.friendLists,
    );
  }
}

class FriendsController extends Notifier<FriendsState> {
  @override
  FriendsState build() {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    Future.microtask(load);
    return const FriendsState(isLoading: true);
  }

  Future<void> load() async {
    if (!sl.isRegistered<ManageFriendsUseCase>()) {
      state = state.copyWith(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true);
    final pRes = await sl<ManageFriendsUseCase>().getPeers();
    final lRes = await sl<ManageFriendsUseCase>().getLists();
    state = state.copyWith(
      isLoading: false,
      peers: pRes.fold((_) => const [], (p) => p),
      friendLists: lRes.fold((_) => const [], (l) => l),
    );
  }

  Future<void> sendRequest(String peerId) async {
    await sl<ManageFriendsUseCase>().sendRequest(peerId);
    await load();
  }

  Future<void> acceptRequest(String peerId) async {
    await sl<ManageFriendsUseCase>().acceptRequest(peerId);
    await load();
  }

  Future<void> rejectOrCancel(String peerId) async {
    await sl<ManageFriendsUseCase>().rejectOrCancel(peerId);
    await load();
  }

  Future<void> createList(String name) async {
    await sl<ManageFriendsUseCase>().createList(name);
    await load();
  }

  Future<void> togglePeerInList(String listId, String peerId) async {
    await sl<ManageFriendsUseCase>().togglePeerInList(
      listId: listId,
      peerId: peerId,
    );
    await load();
  }
}

final friendsControllerProvider = NotifierProvider<FriendsController, FriendsState>(
  FriendsController.new,
);
