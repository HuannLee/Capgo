import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/avatar_cache_controller.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../domain/entities/chat_entities.dart';
import '../controllers/chat_controller.dart';

/// Màn hình 03.01 - Danh sách tin nhắn (Paper & Coffee hiện đại: header gọn, Segmented filter, danh sách full-width).
class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(date).inDays;

    if (diffDays <= 0) {
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    if (diffDays == 1) return 'Hôm qua';
    if (diffDays < 7) {
      return switch (dt.weekday) {
        DateTime.monday => 'Thứ 2',
        DateTime.tuesday => 'Thứ 3',
        DateTime.wednesday => 'Thứ 4',
        DateTime.thursday => 'Thứ 5',
        DateTime.friday => 'Thứ 6',
        DateTime.saturday => 'Thứ 7',
        _ => 'CN',
      };
    }
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    return '$dd/$mm';
  }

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
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final onlineDot =
        isDark ? const Color(0xFF4CAF50) : const Color(0xFF2E7D32);
    final groupBg =
        isDark ? const Color(0xFF332720) : const Color(0xFFF3E8DC);
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final state = ref.watch(conversationsControllerProvider);
    final friends = ref.watch(friendsControllerProvider);
    final activePeers =
        friends.acceptedFriends.where((p) => p.isOnline).toList();
    final onlinePeerIds = activePeers.map((p) => p.peerId).toSet();
    final incomingCount = friends.incomingRequests.length;
    final totalUnread = state.conversations.fold<int>(
      0,
      (sum, conv) => sum + conv.unreadCount,
    );

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            Text(
              'Tin nhắn',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: textPrimary,
              ),
            ),
            if (totalUnread > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: isDark ? 0.18 : 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$totalUnread',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          _HeaderCircleButton(
            tooltip: 'Bạn bè & Khám phá',
            surface: surface,
            borderColor: borderColor,
            iconColor: textPrimary,
            badgeCount: incomingCount,
            badgeColor: primary,
            badgeTextColor: primaryOnFill,
            badgeBorderColor: canvas,
            icon: Icons.group_outlined,
            onTap: () => context.push('/chat/friends'),
          ),
          const SizedBox(width: 8),
          _HeaderCircleButton(
            tooltip: 'Tin nhắn mới',
            surface: surface,
            borderColor: borderColor,
            iconColor: textPrimary,
            icon: Icons.edit_square,
            onTap: () => context.push('/chat/new'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: RefreshIndicator(
        color: primary,
        onRefresh: () async {
          await ref.read(conversationsControllerProvider.notifier).load();
          await ref.read(friendsControllerProvider.notifier).load();
          await ref.read(avatarCacheProvider.notifier).refreshAll();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            // Pill Search Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: Material(
                color: softFill,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => context.push('/chat/search'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: hintText,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Tìm bạn bè, nhóm, tin nhắn...',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: hintText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Active Online Peers Strip
            if (activePeers.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 9),
                child: Text(
                  'ĐANG HOẠT ĐỘNG',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: secondaryText,
                  ),
                ),
              ),
              SizedBox(
                height: 76,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: activePeers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (_, idx) {
                    final peer = activePeers[idx];
                    final trimmed = peer.fullName.trim();
                    final shortName =
                        trimmed.isEmpty ? 'Bạn' : trimmed.split(' ').last;
                    return GestureDetector(
                      onTap: () => context.push('/chat/peer/${peer.peerId}'),
                      child: SizedBox(
                        width: 54,
                        child: Column(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                LiveUserAvatar(
                                  userId: peer.peerId,
                                  fallbackName: peer.fullName,
                                  radius: 24,
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: onlineDot,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: canvas,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              shortName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Segmented Control Filter Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: _SegmentedChatFilterBar(
                currentFilter: state.filter,
                trackColor: softFill,
                activeColor: surface,
                borderColor: borderColor,
                activeText: textPrimary,
                inactiveText: secondaryText,
                isDark: isDark,
                onSelect: (filter) => ref
                    .read(conversationsControllerProvider.notifier)
                    .load(filter: filter),
              ),
            ),

            // Section Header + Scheduled Messages Pill
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'CUỘC TRÒ CHUYỆN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: secondaryText,
                    ),
                  ),
                  Material(
                    color: primary.withValues(alpha: isDark ? 0.16 : 0.12),
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => context.push('/chat/scheduled'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Tin hẹn giờ',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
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

            // Content: Loading | Empty | Full-Width Conversation Rows
            if (state.isLoading) ...[
              for (var i = 0; i < 3; i++)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 6),
                  child: LoadingSkeleton(height: 68),
                ),
            ] else if (state.conversations.isEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 36, 28, 24),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: softFill,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 28,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Chưa có cuộc trò chuyện nào',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Hãy kết bạn với bạn học VKU để bắt đầu nhắn tin hoặc tạo nhóm học tập mới.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => context.push('/chat/friends'),
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: primaryOnFill,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        'Tìm bạn & Kết bạn',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/chat/new'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textPrimary,
                        side: BorderSide(color: borderColor),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.edit_square, size: 16),
                      label: const Text(
                        'Tạo tin nhắn mới',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              for (var i = 0; i < state.conversations.length; i++) ...[
                _ConversationRow(
                  conv: state.conversations[i],
                  isOnline: !state.conversations[i].isGroup &&
                      state.conversations[i].peerId != null &&
                      onlinePeerIds.contains(state.conversations[i].peerId),
                  timeLabel: _formatTime(state.conversations[i].lastMessageAt),
                  canvas: canvas,
                  softFill: softFill,
                  groupBg: groupBg,
                  primary: primary,
                  primaryOnFill: primaryOnFill,
                  textPrimary: textPrimary,
                  secondaryText: secondaryText,
                  hintText: hintText,
                  onlineDot: onlineDot,
                  onTap: () => context.push(
                    '/chat/room/${state.conversations[i].id}',
                  ),
                ),
                if (i < state.conversations.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 78,
                    endIndent: 16,
                    color: dividerColor,
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color surface;
  final Color borderColor;
  final Color iconColor;
  final int badgeCount;
  final Color? badgeColor;
  final Color? badgeTextColor;
  final Color? badgeBorderColor;
  final VoidCallback onTap;

  const _HeaderCircleButton({
    required this.tooltip,
    required this.icon,
    required this.surface,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
    this.badgeCount = 0,
    this.badgeColor,
    this.badgeTextColor,
    this.badgeBorderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: surface,
            shape: CircleBorder(
              side: BorderSide(color: borderColor, width: 1),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 38,
                height: 38,
                child: Icon(icon, size: 19, color: iconColor),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: badgeColor ?? AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: badgeBorderColor ?? AppColors.bgMain,
                    width: 1.8,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$badgeCount',
                  style: TextStyle(
                    color: badgeTextColor ?? Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentedChatFilterBar extends StatelessWidget {
  final String currentFilter;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<String> onSelect;

  const _SegmentedChatFilterBar({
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
      ('all', 'Tất cả'),
      ('unread', 'Chưa đọc'),
      ('group', 'Nhóm'),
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

class _ConversationRow extends StatelessWidget {
  final ConversationEntity conv;
  final bool isOnline;
  final String timeLabel;
  final Color canvas;
  final Color softFill;
  final Color groupBg;
  final Color primary;
  final Color primaryOnFill;
  final Color textPrimary;
  final Color secondaryText;
  final Color hintText;
  final Color onlineDot;
  final VoidCallback onTap;

  const _ConversationRow({
    required this.conv,
    required this.isOnline,
    required this.timeLabel,
    required this.canvas,
    required this.softFill,
    required this.groupBg,
    required this.primary,
    required this.primaryOnFill,
    required this.textPrimary,
    required this.secondaryText,
    required this.hintText,
    required this.onlineDot,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isUnread = conv.unreadCount > 0;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            if (!conv.isGroup && conv.peerId != null)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  LiveUserAvatar(
                    userId: conv.peerId,
                    fallbackName: conv.title,
                    radius: 25,
                  ),
                  if (isOnline)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: onlineDot,
                          shape: BoxShape.circle,
                          border: Border.all(color: canvas, width: 2),
                        ),
                      ),
                    ),
                ],
              )
            else
              CircleAvatar(
                radius: 25,
                backgroundColor: conv.isGroup ? groupBg : softFill,
                child: Icon(
                  conv.isGroup ? Icons.groups_outlined : Icons.person_outline,
                  size: 24,
                  color: primary,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (conv.isGroup) ...[
                        Icon(
                          Icons.groups_outlined,
                          size: 14,
                          color: primary,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          conv.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight:
                                isUnread ? FontWeight.w700 : FontWeight.w600,
                            fontSize: 14.5,
                            color: textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    conv.lastMessageText.trim().isEmpty
                        ? 'Chưa có tin nhắn'
                        : conv.lastMessageText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isUnread ? FontWeight.w600 : FontWeight.w400,
                      color: isUnread ? textPrimary : secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  timeLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isUnread ? FontWeight.w700 : FontWeight.w500,
                    color: isUnread ? primary : hintText,
                  ),
                ),
                const SizedBox(height: 4),
                if (isUnread)
                  Container(
                    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${conv.unreadCount}',
                      style: TextStyle(
                        color: primaryOnFill,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
