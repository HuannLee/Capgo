import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/avatar_cache_controller.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../feed/presentation/controllers/feed_controller.dart';
import '../../domain/entities/chat_entities.dart';
import '../controllers/chat_controller.dart';

/// Màn hình Khám phá bạn học, Lời mời kết bạn & Quản lý danh sách bạn bè.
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

  Future<void> _openCreateListDialog() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CreateFriendListDialog(),
    );
    if (name != null && name.trim().isNotEmpty) {
      await ref
          .read(friendsControllerProvider.notifier)
          .createList(name.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final onlineDot =
        isDark ? const Color(0xFF4CAF50) : const Color(0xFF2E7D32);
    final dividerColor = textPrimary.withValues(alpha: 0.08);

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

    final totalRequests =
        state.incomingRequests.length + state.outgoingRequests.length;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: canvas,
        appBar: AppBar(
          backgroundColor: canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Bạn bè & Khám phá',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: textPrimary,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(46),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: borderColor, width: 0.8),
                ),
              ),
              child: TabBar(
                labelColor: primary,
                unselectedLabelColor: secondaryText,
                indicatorColor: primary,
                indicatorWeight: 2.5,
                dividerColor: Colors.transparent,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                tabs: [
                  const Tab(text: 'Khám phá'),
                  Tab(text: 'Lời mời ($totalRequests)'),
                  Tab(text: 'Bạn bè (${state.acceptedFriends.length})'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Khám phá bạn học
            RefreshIndicator(
              color: primary,
              onRefresh: () async {
                await ref.read(friendsControllerProvider.notifier).load();
                await ref.read(avatarCacheProvider.notifier).refreshAll();
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  // Pill Search Field
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(fontSize: 13.5, color: textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Tìm theo tên, lớp hoặc ngành học',
                        hintStyle: TextStyle(color: hintText, fontSize: 13),
                        filled: true,
                        fillColor: softFill,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: hintText,
                        ),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 17,
                                  color: secondaryText,
                                ),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide(
                            color: primary.withValues(alpha: 0.5),
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Segmented Control Filter Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: _SegmentedScopeFilterBar(
                      currentFilter: _scopeFilter,
                      trackColor: softFill,
                      activeColor: surface,
                      borderColor: borderColor,
                      activeText: textPrimary,
                      inactiveText: secondaryText,
                      isDark: isDark,
                      onSelect: (val) => setState(() => _scopeFilter = val),
                    ),
                  ),

                  if (discovery.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                      child: EmptyStateView(
                        icon: Icons.person_search_outlined,
                        title: emptyTitle,
                        subtitle:
                            'Mời bạn cùng nhóm tạo tài khoản CapGo hoặc kéo xuống để làm mới danh sách.',
                      ),
                    )
                  else
                    for (var i = 0; i < discovery.length; i++) ...[
                      _DiscoveryPeerRow(
                        peer: discovery[i],
                        sameClass: isSameClass(discovery[i]),
                        sameMajor: isSameMajor(discovery[i]),
                        primary: primary,
                        primaryOnFill: primaryOnFill,
                        borderColor: borderColor,
                        textPrimary: textPrimary,
                        secondaryText: secondaryText,
                        isDark: isDark,
                        onTap: () => context.push(
                          '/chat/peer/${discovery[i].peerId}',
                        ),
                        onSendRequest: () => ref
                            .read(friendsControllerProvider.notifier)
                            .sendRequest(discovery[i].peerId),
                        onAcceptRequest: () => ref
                            .read(friendsControllerProvider.notifier)
                            .acceptRequest(discovery[i].peerId),
                        onCancelRequest: () => ref
                            .read(friendsControllerProvider.notifier)
                            .rejectOrCancel(discovery[i].peerId),
                      ),
                      if (i < discovery.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 72,
                          endIndent: 16,
                          color: dividerColor,
                        ),
                    ],
                ],
              ),
            ),

            // Tab 2: Lời mời kết bạn
            RefreshIndicator(
              color: primary,
              onRefresh: () async {
                await ref.read(friendsControllerProvider.notifier).load();
                await ref.read(avatarCacheProvider.notifier).refreshAll();
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  Text(
                    'Đã nhận · ${state.incomingRequests.length}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (state.incomingRequests.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        'Không có lời mời mới.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: secondaryText,
                        ),
                      ),
                    )
                  else
                    for (final p in state.incomingRequests) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () =>
                                  context.push('/chat/peer/${p.peerId}'),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.fullName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14.5,
                                            color: textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${p.className} · ${p.major}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => ref
                                        .read(friendsControllerProvider.notifier)
                                        .rejectOrCancel(p.peerId),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: textPrimary,
                                      side: BorderSide(color: borderColor),
                                      minimumSize: const Size(0, 38),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: const Text(
                                      'Từ chối',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () => ref
                                        .read(friendsControllerProvider.notifier)
                                        .acceptRequest(p.peerId),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: primary,
                                      foregroundColor: primaryOnFill,
                                      minimumSize: const Size(0, 38),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: const Text(
                                      'Chấp nhận',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 16),
                  Text(
                    'Đã gửi · ${state.outgoingRequests.length}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (state.outgoingRequests.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        'Chưa có lời mời nào đang chờ phản hồi.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: secondaryText,
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var i = 0;
                              i < state.outgoingRequests.length;
                              i++) ...[
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => context.push(
                                  '/chat/peer/${state.outgoingRequests[i].peerId}',
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  child: Row(
                                    children: [
                                      LiveUserAvatar(
                                        userId:
                                            state.outgoingRequests[i].peerId,
                                        fallbackName:
                                            state.outgoingRequests[i].fullName,
                                        radius: 21,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              state.outgoingRequests[i]
                                                  .fullName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                                color: textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              state.outgoingRequests[i]
                                                  .className,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: secondaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => ref
                                            .read(friendsControllerProvider
                                                .notifier)
                                            .rejectOrCancel(
                                              state.outgoingRequests[i].peerId,
                                            ),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.danger,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                        ),
                                        child: const Text(
                                          'Thu hồi',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (i < state.outgoingRequests.length - 1)
                              Divider(
                                height: 1,
                                thickness: 1,
                                indent: 68,
                                endIndent: 14,
                                color: dividerColor,
                              ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Tab 3: Quản lý danh sách bạn bè & nhóm riêng
            RefreshIndicator(
              color: primary,
              onRefresh: () async {
                await ref.read(friendsControllerProvider.notifier).load();
                await ref.read(avatarCacheProvider.notifier).refreshAll();
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Nhóm của bạn',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: textPrimary,
                          ),
                        ),
                        Material(
                          color:
                              primary.withValues(alpha: isDark ? 0.18 : 0.12),
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: _openCreateListDialog,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add_rounded,
                                    size: 15,
                                    color: primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Tạo nhóm',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (state.friendLists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Chưa có nhóm bạn riêng nào.',
                        style: TextStyle(fontSize: 12.5, color: secondaryText),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: state.friendLists
                            .map(
                              (l) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: softFill,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Text(
                                  '${l.name} · ${l.memberIds.length}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: Text(
                      'Danh sách bạn bè',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  if (state.acceptedFriends.isEmpty)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
                      child: EmptyStateView(
                        icon: Icons.people_outline,
                        title: 'Bạn chưa có bạn bè nào',
                        subtitle:
                            'Chuyển sang tab Khám phá để gửi lời mời kết bạn cùng sinh viên VKU nhé.',
                      ),
                    )
                  else
                    for (var i = 0; i < state.acceptedFriends.length; i++) ...[
                      _AcceptedFriendRow(
                        friend: state.acceptedFriends[i],
                        canvas: canvas,
                        surface: surface,
                        borderColor: borderColor,
                        primary: primary,
                        textPrimary: textPrimary,
                        secondaryText: secondaryText,
                        onlineDot: onlineDot,
                        onTap: () => context.push(
                          '/chat/peer/${state.acceptedFriends[i].peerId}',
                        ),
                        onMessageTap: () async {
                          final conv = await ref
                              .read(conversationsControllerProvider.notifier)
                              .openDirectChat(state.acceptedFriends[i]);
                          if (conv != null && context.mounted) {
                            context.push('/chat/room/${conv.id}');
                          }
                        },
                      ),
                      if (i < state.acceptedFriends.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 72,
                          endIndent: 16,
                          color: dividerColor,
                        ),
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

class _CreateFriendListDialog extends StatefulWidget {
  const _CreateFriendListDialog();

  @override
  State<_CreateFriendListDialog> createState() =>
      _CreateFriendListDialogState();
}

class _CreateFriendListDialogState extends State<_CreateFriendListDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return AlertDialog(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: borderColor),
      ),
      title: Text(
        'Tạo nhóm bạn riêng',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
      ),
      content: SingleChildScrollView(
        child: TextField(
          controller: _ctrl,
          autofocus: true,
          style: TextStyle(fontSize: 14, color: textPrimary),
          decoration: const InputDecoration(
            hintText: 'VD: Câu lạc bộ Mobile',
          ),
          onSubmitted: (value) {
            Navigator.of(context).pop(value.trim());
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: secondaryText),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: primaryOnFill,
            shape: const StadiumBorder(),
          ),
          child: const Text('Tạo nhóm'),
        ),
      ],
    );
  }
}

class _SegmentedScopeFilterBar extends StatelessWidget {
  final String currentFilter;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<String> onSelect;

  const _SegmentedScopeFilterBar({
    required this.currentFilter,
    required this.trackColor,
    required this.activeColor,
    required this.borderColor,
    required this.activeText,
    required this.inactiveText,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      ('suggested', 'Có thể biết'),
      ('major', 'Cùng ngành'),
      ('class', 'Cùng lớp'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        children: items.map((entry) {
          final active = currentFilter == entry.$1;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(entry.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active ? activeColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.28 : 0.07),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  entry.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                    color: active ? activeText : inactiveText,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DiscoveryPeerRow extends StatelessWidget {
  final FriendPeerEntity peer;
  final bool sameClass;
  final bool sameMajor;
  final Color primary;
  final Color primaryOnFill;
  final Color borderColor;
  final Color textPrimary;
  final Color secondaryText;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onSendRequest;
  final VoidCallback onAcceptRequest;
  final VoidCallback onCancelRequest;

  const _DiscoveryPeerRow({
    required this.peer,
    required this.sameClass,
    required this.sameMajor,
    required this.primary,
    required this.primaryOnFill,
    required this.borderColor,
    required this.textPrimary,
    required this.secondaryText,
    required this.isDark,
    required this.onTap,
    required this.onSendRequest,
    required this.onAcceptRequest,
    required this.onCancelRequest,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            LiveUserAvatar(
              userId: peer.peerId,
              fallbackName: peer.fullName,
              radius: 23,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    peer.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${peer.className} · ${peer.major}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: secondaryText,
                    ),
                  ),
                  if (sameClass || sameMajor) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        sameClass
                            ? 'Cùng lớp ${peer.className}'
                            : 'Cùng ngành ${peer.major}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (peer.status == 'pending' && peer.direction == 'outgoing')
              OutlinedButton(
                onPressed: onCancelRequest,
                style: OutlinedButton.styleFrom(
                  foregroundColor: textPrimary,
                  side: BorderSide(color: borderColor),
                  minimumSize: const Size(84, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Đã gửi',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              )
            else if (peer.status == 'pending' && peer.direction == 'incoming')
              FilledButton(
                onPressed: onAcceptRequest,
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: primaryOnFill,
                  minimumSize: const Size(84, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Chấp nhận',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              )
            else
              FilledButton(
                onPressed: onSendRequest,
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: primaryOnFill,
                  minimumSize: const Size(84, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Kết bạn',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AcceptedFriendRow extends StatelessWidget {
  final FriendPeerEntity friend;
  final Color canvas;
  final Color surface;
  final Color borderColor;
  final Color primary;
  final Color textPrimary;
  final Color secondaryText;
  final Color onlineDot;
  final VoidCallback onTap;
  final VoidCallback onMessageTap;

  const _AcceptedFriendRow({
    required this.friend,
    required this.canvas,
    required this.surface,
    required this.borderColor,
    required this.primary,
    required this.textPrimary,
    required this.secondaryText,
    required this.onlineDot,
    required this.onTap,
    required this.onMessageTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                LiveUserAvatar(
                  userId: friend.peerId,
                  fallbackName: friend.fullName,
                  radius: 23,
                ),
                if (friend.isOnline)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: onlineDot,
                        shape: BoxShape.circle,
                        border: Border.all(color: canvas, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${friend.className} · ${friend.major}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: surface,
              shape: CircleBorder(
                side: BorderSide(color: borderColor, width: 1),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onMessageTap,
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 18,
                    color: primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Màn hình Hồ sơ bạn học.
class PeerProfileScreen extends ConsumerWidget {
  final String peerId;
  const PeerProfileScreen({super.key, required this.peerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final onlineDot =
        isDark ? const Color(0xFF4CAF50) : const Color(0xFF2E7D32);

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
        backgroundColor: canvas,
        appBar: AppBar(
          backgroundColor: canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Hồ sơ bạn học',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
        ),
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
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Hồ sơ bạn học',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Profile Summary Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    LiveUserAvatar(
                      userId: target.peerId,
                      fallbackName: target.fullName,
                      radius: 36,
                    ),
                    if (target.isOnline)
                      Positioned(
                        right: 2,
                        bottom: 2,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: onlineDot,
                            shape: BoxShape.circle,
                            border: Border.all(color: surface, width: 2.5),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  target.fullName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '@${target.username} · ${target.className}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: secondaryText,
                  ),
                ),
                if (target.bio.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    target.bio,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: textPrimary,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ProfileStatItem(
                          value: '${peerPosts.length}',
                          label: 'Bài viết',
                          textPrimary: textPrimary,
                          secondaryText: secondaryText,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: borderColor,
                      ),
                      Expanded(
                        child: _ProfileStatItem(
                          value: '${target.mutualFriends}',
                          label: 'Bạn chung',
                          textPrimary: textPrimary,
                          secondaryText: secondaryText,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: borderColor,
                      ),
                      Expanded(
                        child: _ProfileStatItem(
                          value: '4',
                          label: 'Cộng đồng',
                          textPrimary: textPrimary,
                          secondaryText: secondaryText,
                        ),
                      ),
                    ],
                  ),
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
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textPrimary,
                          disabledForegroundColor: secondaryText,
                          side: BorderSide(color: borderColor),
                          minimumSize: const Size(0, 42),
                          shape: const StadiumBorder(),
                        ),
                        icon: Icon(
                          target.status == 'accepted'
                              ? Icons.check_rounded
                              : Icons.person_add_outlined,
                          size: 18,
                        ),
                        label: Text(
                          target.status == 'accepted'
                              ? 'Đã kết bạn'
                              : (target.status == 'pending'
                                  ? 'Đang chờ'
                                  : 'Thêm bạn bè'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          final conv = await ref
                              .read(conversationsControllerProvider.notifier)
                              .openDirectChat(target);
                          if (conv != null && context.mounted) {
                            context.push('/chat/room/${conv.id}');
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: primaryOnFill,
                          minimumSize: const Size(0, 42),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                        ),
                        label: const Text(
                          'Nhắn tin',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'Bài viết của ${target.fullName}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (peerPosts.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Text(
                'Người bạn này chưa có bài viết công khai nào gần đây.',
                style: TextStyle(fontSize: 13, color: secondaryText),
              ),
            )
          else
            for (final p in peerPosts) ...[
              Material(
                color: surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.push('/feed/comments/${p.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: primary.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            p.topic,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),
                        if (p.content.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            p.content,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              color: textPrimary,
                            ),
                          ),
                        ],
                        if (p.imageUrls.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: capGoImage(
                              p.imageUrls.first,
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorWidget: const SizedBox.shrink(),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          '${p.likesCount} thích · ${p.commentsCount} bình luận',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _ProfileStatItem extends StatelessWidget {
  final String value;
  final String label;
  final Color textPrimary;
  final Color secondaryText;

  const _ProfileStatItem({
    required this.value,
    required this.label,
    required this.textPrimary,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: secondaryText,
          ),
        ),
      ],
    );
  }
}