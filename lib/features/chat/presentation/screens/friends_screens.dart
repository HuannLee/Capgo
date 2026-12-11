import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/avatar_cache_controller.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../feed/presentation/controllers/feed_controller.dart';
import '../../domain/entities/chat_entities.dart';
import '../controllers/chat_controller.dart';

/// Màn hình 03.23 (Khám phá bạn học), 03.24 (Lời mời kết bạn) & 03.26 (Quản lý danh sách bạn bè).
class FriendsHubScreen extends ConsumerStatefulWidget {
  const FriendsHubScreen({super.key});

  @override
  ConsumerState<FriendsHubScreen> createState() => _FriendsHubScreenState();
}

class _FriendsHubScreenState extends ConsumerState<FriendsHubScreen> {
  String _scopeFilter = 'suggested';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openCreateListDialog() {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgMain,
        title: const Text('Tạo nhóm bạn riêng'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'VD: Câu lạc bộ Mobile'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isNotEmpty) {
                await ref
                    .read(friendsControllerProvider.notifier)
                    .createList(ctrl.text.trim());
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Tạo nhóm'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final me = ref.watch(authControllerProvider).user;
    final myMajor = me?.major.trim() ?? '';
    final myClass = me?.className.trim() ?? '';
    final state = ref.watch(friendsControllerProvider);
    final q = _searchCtrl.text.trim().toLowerCase();

    bool isSameClass(FriendPeerEntity p) =>
        myClass.isNotEmpty &&
        p.className.trim().toLowerCase() == myClass.toLowerCase();

    bool isSameMajor(FriendPeerEntity p) =>
        myMajor.isNotEmpty &&
        p.major.trim().toLowerCase() == myMajor.toLowerCase();

    final discovery = state.discoveryPeers.where((p) {
      if (q.isNotEmpty &&
          !('${p.fullName} ${p.username} ${p.className} ${p.major}'
              .toLowerCase()
              .contains(q))) {
        return false;
      }
      if (_scopeFilter == 'major') return isSameMajor(p);
      if (_scopeFilter == 'class') return isSameClass(p);
      return true;
    }).toList();

    if (_scopeFilter == 'suggested') {
      discovery.sort((a, b) {
        int score(FriendPeerEntity p) =>
            (isSameClass(p) ? 2 : 0) + (isSameMajor(p) ? 1 : 0);
        return score(b).compareTo(score(a));
      });
    }

    final emptyTitle = switch (_scopeFilter) {
      'major' => 'Chưa có bạn khác cùng ngành'
          '${myMajor.isNotEmpty ? ' $myMajor' : ''}',
      'class' => 'Chưa có bạn khác cùng lớp'
          '${myClass.isNotEmpty ? ' $myClass' : ''}',
      _ => 'Chưa có bạn học khác trên hệ thống',
    };

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bạn bè & Khám phá'),
          bottom: TabBar(
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            tabs: [
              const Tab(text: 'Khám phá'),
              Tab(
                  text:
                      'Lời mời (${state.incomingRequests.length + state.outgoingRequests.length})'),
              Tab(text: 'Bạn bè (${state.acceptedFriends.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: 03.23 Khám phá bạn học
            RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                await ref.read(friendsControllerProvider.notifier).load();
                await ref.read(avatarCacheProvider.notifier).refreshAll();
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Tìm theo tên, lớp hoặc ngành học',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ('suggested', 'Có thể biết'),
                        ('major', 'Cùng ngành'),
                        ('class', 'Cùng lớp'),
                      ].map((e) {
                        final active = _scopeFilter == e.$1;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(e.$2),
                            selected: active,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: active
                                  ? Colors.white
                                  : (isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                setState(() => _scopeFilter = e.$1),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (discovery.isEmpty)
                    EmptyStateView(
                      icon: Icons.person_search_outlined,
                      title: emptyTitle,
                      subtitle:
                          'Mời bạn cùng nhóm tạo tài khoản CapGo hoặc kéo xuống để làm mới danh sách.',
                    )
                  else
                    for (final p in discovery) ...[
                      PaperCard(
                        onTap: () => context.push('/chat/peer/${p.peerId}'),
                        child: Row(
                          children: [
                            LiveUserAvatar(
                              userId: p.peerId,
                              fallbackName: p.fullName,
                              radius: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.fullName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${p.className} · ${p.major}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  if (isSameClass(p) || isSameMajor(p))
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        isSameClass(p)
                                            ? 'Cùng lớp ${p.className}'
                                            : 'Cùng ngành ${p.major}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (p.status == 'pending' &&
                                p.direction == 'outgoing')
                              OutlinedButton(
                                onPressed: () => ref
                                    .read(friendsControllerProvider.notifier)
                                    .rejectOrCancel(p.peerId),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(84, 34),
                                ),
                                child: const Text(
                                  'Đã gửi',
                                  style: TextStyle(fontSize: 12),
                                ),
                              )
                            else if (p.status == 'pending' &&
                                p.direction == 'incoming')
                              ElevatedButton(
                                onPressed: () => ref
                                    .read(friendsControllerProvider.notifier)
                                    .acceptRequest(p.peerId),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(84, 34),
                                ),
                                child: const Text(
                                  'Chấp nhận',
                                  style: TextStyle(fontSize: 12),
                                ),
                              )
                            else
                              ElevatedButton(
                                onPressed: () => ref
                                    .read(friendsControllerProvider.notifier)
                                    .sendRequest(p.peerId),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(84, 34),
                                ),
                                child: const Text(
                                  'Kết bạn',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),

            // Tab 2: 03.24 Lời mời kết bạn
            RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                await ref.read(friendsControllerProvider.notifier).load();
                await ref.read(avatarCacheProvider.notifier).refreshAll();
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Đã nhận · ${state.incomingRequests.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (state.incomingRequests.isEmpty)
                    const Text(
                      'Không có lời mời mới.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    )
                  else
                    for (final p in state.incomingRequests) ...[
                      PaperCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                LiveUserAvatar(
                                  userId: p.peerId,
                                  fallbackName: p.fullName,
                                  radius: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.fullName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                      Text(
                                        '${p.className} · ${p.major}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => ref
                                        .read(friendsControllerProvider.notifier)
                                        .rejectOrCancel(p.peerId),
                                    child: const Text('Từ chối'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => ref
                                        .read(friendsControllerProvider.notifier)
                                        .acceptRequest(p.peerId),
                                    child: const Text('Chấp nhận'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 14),
                  Text(
                    'Đã gửi · ${state.outgoingRequests.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final p in state.outgoingRequests) ...[
                    PaperCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: LiveUserAvatar(
                          userId: p.peerId,
                          fallbackName: p.fullName,
                          radius: 20,
                        ),
                        title: Text(
                          p.fullName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(p.className),
                        trailing: TextButton(
                          onPressed: () => ref
                              .read(friendsControllerProvider.notifier)
                              .rejectOrCancel(p.peerId),
                          child: const Text(
                            'Thu hồi',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),

            // Tab 3: 03.26 Quản lý danh sách bạn bè & nhóm riêng
            RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                await ref.read(friendsControllerProvider.notifier).load();
                await ref.read(avatarCacheProvider.notifier).refreshAll();
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Nhóm của bạn',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _openCreateListDialog,
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Tạo nhóm'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: state.friendLists
                        .map(
                          (l) => Chip(
                            backgroundColor: AppColors.bgWarm,
                            label: Text('${l.name} · ${l.memberIds.length}'),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Danh sách bạn bè',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  if (state.acceptedFriends.isEmpty)
                    const EmptyStateView(
                      icon: Icons.people_outline,
                      title: 'Bạn chưa có bạn bè nào',
                      subtitle:
                          'Chuyển sang tab Khám phá để gửi lời mời kết bạn cùng sinh viên VKU nhé.',
                    )
                  else
                    for (final f in state.acceptedFriends) ...[
                      PaperCard(
                        onTap: () => context.push('/chat/peer/${f.peerId}'),
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: LiveUserAvatar(
                            userId: f.peerId,
                            fallbackName: f.fullName,
                            radius: 20,
                          ),
                          title: Text(
                            f.fullName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text('${f.className} · ${f.major}'),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.chat_bubble_outline,
                              color: AppColors.primary,
                            ),
                            onPressed: () async {
                              final conv = await ref
                                  .read(conversationsControllerProvider.notifier)
                                  .openDirectChat(f);
                              if (conv != null && context.mounted) {
                                context.push('/chat/room/${conv.id}');
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Màn hình 03.25 - Hồ sơ bạn học
class PeerProfileScreen extends ConsumerWidget {
  final String peerId;
  const PeerProfileScreen({super.key, required this.peerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final peers = ref.watch(friendsControllerProvider).peers;
    FriendPeerEntity? peer;
    for (final p in peers) {
      if (p.peerId == peerId) {
        peer = p;
        break;
      }
    }

    if (peer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hồ sơ bạn học')),
        body: const EmptyStateView(
          icon: Icons.person_off_outlined,
          title: 'Không tìm thấy hồ sơ',
          subtitle: 'Thông tin bạn học không tồn tại.',
        ),
      );
    }
    final target = peer;
    final peerPosts = ref
        .watch(feedControllerProvider)
        .posts
        .where((p) => p.authorId == target.peerId)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Hồ sơ bạn học')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            child: Column(
              children: [
                LiveUserAvatar(
                  userId: target.peerId,
                  fallbackName: target.fullName,
                  radius: 34,
                ),
                const SizedBox(height: 10),
                Text(
                  target.fullName,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w700),
                ),
                Text(
                  '@${target.username} · ${target.className}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                if (target.bio.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(target.bio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13)),
                ],
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text('${peerPosts.length}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16)),
                        const Text('Bài viết',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                    Column(
                      children: [
                        Text('${target.mutualFriends}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16)),
                        const Text('Bạn chung',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                    const Column(
                      children: [
                        Text('4',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16)),
                        Text('Cộng đồng',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: target.status == 'accepted'
                            ? null
                            : () => ref
                                .read(friendsControllerProvider.notifier)
                                .sendRequest(target.peerId),
                        icon: Icon(
                          target.status == 'accepted'
                              ? Icons.check
                              : Icons.person_add_outlined,
                          size: 18,
                        ),
                        label: Text(
                          target.status == 'accepted'
                              ? 'Đã kết bạn'
                              : (target.status == 'pending'
                                  ? 'Đang chờ'
                                  : 'Thêm bạn bè'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final conv = await ref
                              .read(conversationsControllerProvider.notifier)
                              .openDirectChat(target);
                          if (conv != null && context.mounted) {
                            context.push('/chat/room/${conv.id}');
                          }
                        },
                        icon: const Icon(Icons.chat_bubble_outline, size: 18),
                        label: const Text('Nhắn tin'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Bài viết của ${target.fullName}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (peerPosts.isEmpty)
            const PaperCard(
              child: Text(
                'Người bạn này chưa có bài viết công khai nào gần đây.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            )
          else
            for (final p in peerPosts) ...[
              PaperCard(
                onTap: () => context.push('/feed/comments/${p.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.topic,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    if (p.content.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        p.content,
                        style: const TextStyle(fontSize: 13, height: 1.4),
                      ),
                    ],
                    if (p.imageUrls.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: capGoImage(
                          p.imageUrls.first,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorWidget: const SizedBox.shrink(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      '${p.likesCount} thích · ${p.commentsCount} bình luận',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
