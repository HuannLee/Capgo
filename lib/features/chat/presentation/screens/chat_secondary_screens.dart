import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/chat_entities.dart';
import '../../domain/usecases/chat_usecases.dart';
import '../controllers/chat_controller.dart';

/// Màn hình Tìm kiếm tin nhắn.
class ChatSearchScreen extends ConsumerStatefulWidget {
  const ChatSearchScreen({super.key});

  @override
  ConsumerState<ChatSearchScreen> createState() => _ChatSearchScreenState();
}

class _ChatSearchScreenState extends ConsumerState<ChatSearchScreen> {
  final _ctrl = TextEditingController();
  List<ChatMessageEntity> _msgMatches = const [];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _onSearch(String q) async {
    if (q.trim().isEmpty) {
      setState(() => _msgMatches = const []);
      return;
    }
    final res = await sl<ManageMessagesUseCase>().search(q.trim());
    if (!mounted) return;
    res.fold((_) {}, (list) => setState(() => _msgMatches = list));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final onlineDot =
        isDark ? const Color(0xFF4CAF50) : const Color(0xFF2E7D32);
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final q = _ctrl.text.trim().toLowerCase();
    final peers = ref
        .watch(friendsControllerProvider)
        .peers
        .where((p) => q.isEmpty || p.fullName.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Tìm kiếm tin nhắn',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // Pill Search Field
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: TextField(
              controller: _ctrl,
              onChanged: _onSearch,
              autofocus: true,
              style: TextStyle(fontSize: 13.5, color: textPrimary),
              decoration: InputDecoration(
                hintText: 'Tìm tên người dùng hoặc nội dung tin nhắn...',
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
                suffixIcon: _ctrl.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 17,
                          color: secondaryText,
                        ),
                        onPressed: () {
                          _ctrl.clear();
                          _onSearch('');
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

          // Users Section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Text(
              'Người dùng',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: secondaryText,
              ),
            ),
          ),
          if (peers.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Text(
                'Không tìm thấy người dùng phù hợp.',
                style: TextStyle(fontSize: 12.5, color: secondaryText),
              ),
            )
          else
            for (var i = 0; i < peers.length; i++) ...[
              InkWell(
                onTap: () => context.push('/chat/peer/${peers[i].peerId}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          LiveUserAvatar(
                            userId: peers[i].peerId,
                            fallbackName: peers[i].fullName,
                            radius: 21,
                          ),
                          if (peers[i].isOnline)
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
                              peers[i].fullName,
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
                              peers[i].isOnline
                                  ? 'Đang hoạt động'
                                  : peers[i].className,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: peers[i].isOnline
                                    ? onlineDot
                                    : secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: hintText,
                      ),
                    ],
                  ),
                ),
              ),
              if (i < peers.length - 1)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 70,
                  endIndent: 16,
                  color: dividerColor,
                ),
            ],

          const SizedBox(height: 16),

          // Messages Section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Text(
              'Tin nhắn (${_msgMatches.length} kết quả)',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: secondaryText,
              ),
            ),
          ),
          if (q.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Text(
                'Nhập từ khóa để tìm trong lịch sử trò chuyện.',
                style: TextStyle(fontSize: 12.5, color: secondaryText),
              ),
            )
          else if (_msgMatches.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: EmptyStateView(
                icon: Icons.search_off_rounded,
                title: 'Không có tin nhắn khớp',
                subtitle: 'Thử từ khóa ngắn hơn.',
              ),
            )
          else
            for (var i = 0; i < _msgMatches.length; i++) ...[
              InkWell(
                onTap: () => context.push(
                  '/chat/room/${_msgMatches[i].conversationId}',
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: softFill,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 17,
                          color: primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _msgMatches[i].senderName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _msgMatches[i].content,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: hintText,
                      ),
                    ],
                  ),
                ),
              ),
              if (i < _msgMatches.length - 1)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 64,
                  endIndent: 16,
                  color: dividerColor,
                ),
            ],
        ],
      ),
    );
  }
}

/// Màn hình Tin nhắn mới.
class NewMessageScreen extends ConsumerWidget {
  const NewMessageScreen({super.key});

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
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final peers = ref.watch(friendsControllerProvider).peers;

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Tin nhắn mới',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // Create Group Action Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
            child: Material(
              color: softFill,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: borderColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.push('/chat/create-group'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: primary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.group_add_rounded,
                          size: 20,
                          color: primaryOnFill,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tạo nhóm mới',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Học và trao đổi cùng bạn bè',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 22,
                        color: secondaryText,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Text(
              'Gợi ý liên hệ',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: textPrimary,
              ),
            ),
          ),

          for (var i = 0; i < peers.length; i++) ...[
            InkWell(
              onTap: () async {
                final conv = await ref
                    .read(conversationsControllerProvider.notifier)
                    .openDirectChat(peers[i]);
                if (conv != null && context.mounted) {
                  context.pushReplacement('/chat/room/${conv.id}');
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        LiveUserAvatar(
                          userId: peers[i].peerId,
                          fallbackName: peers[i].fullName,
                          radius: 22,
                        ),
                        if (peers[i].isOnline)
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
                            peers[i].fullName,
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
                            '${peers[i].className} · Bạn cùng trường',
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
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: borderColor),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 17,
                        color: primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (i < peers.length - 1)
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
    );
  }
}

/// Màn hình Tạo nhóm mới.
class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _nameCtrl = TextEditingController();
  final Set<String> _selectedIds = {};

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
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
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final peers = ref.watch(friendsControllerProvider).peers;
    final selectedPeers =
        peers.where((p) => _selectedIds.contains(p.peerId)).toList();

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Tạo nhóm',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tên nhóm',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Nhóm UI/UX',
                    hintStyle: TextStyle(color: hintText, fontSize: 13.5),
                    filled: true,
                    fillColor: softFill,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Đã chọn · ${selectedPeers.length} người',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: dividerColor),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: peers.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                thickness: 1,
                indent: 72,
                endIndent: 16,
                color: dividerColor,
              ),
              itemBuilder: (_, i) {
                final p = peers[i];
                final checked = _selectedIds.contains(p.peerId);
                return InkWell(
                  onTap: () {
                    setState(() {
                      if (checked) {
                        _selectedIds.remove(p.peerId);
                      } else {
                        _selectedIds.add(p.peerId);
                      }
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        LiveUserAvatar(
                          userId: p.peerId,
                          fallbackName: p.fullName,
                          radius: 21,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                p.className,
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
                        const SizedBox(width: 10),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: checked ? primary : Colors.transparent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: checked ? primary : borderColor,
                              width: 1.6,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: checked
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 15,
                                  color: primaryOnFill,
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: surface,
              border: Border(top: BorderSide(color: borderColor, width: 0.8)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final user = ref.read(authControllerProvider).user;
                      final err = await ref
                          .read(conversationsControllerProvider.notifier)
                          .createGroup(
                            name: _nameCtrl.text,
                            members: selectedPeers,
                            creatorId: user?.id ?? '',
                            creatorName: user?.fullName ?? 'Nguyễn An',
                            onCreated: (conv) {
                              context.pushReplacement('/chat/room/${conv.id}');
                            },
                          );
                      if (err != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(err),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: primaryOnFill,
                      minimumSize: const Size(double.infinity, 48),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      'Tạo nhóm (${selectedPeers.length + 1} thành viên)',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Màn hình Tin nhắn hẹn giờ.
class ScheduledMessagesScreen extends ConsumerWidget {
  const ScheduledMessagesScreen({super.key});

  void _openComposeSheet(BuildContext context, WidgetRef ref) {
    final convs = ref.read(conversationsControllerProvider).conversations;
    if (convs.isEmpty) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ComposeScheduledMessageSheet(conversations: convs),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final items = ref.watch(scheduledMessagesControllerProvider);

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Tin nhắn hẹn giờ',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primary,
        foregroundColor: primaryOnFill,
        elevation: 2,
        shape: const StadiumBorder(),
        onPressed: () => _openComposeSheet(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Soạn tin nhắn hẹn giờ',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
        children: [
          Text(
            'Tin nhắn được gửi tự động, kể cả khi bạn không mở CapGo.',
            style: TextStyle(fontSize: 12.5, color: secondaryText),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            const EmptyStateView(
              icon: Icons.schedule_send_outlined,
              title: 'Chưa có tin nhắn hẹn giờ',
              subtitle:
                  'Lên lịch nhắc lịch học nhóm hoặc gửi tài liệu đúng giờ.',
            )
          else
            for (final msg in items) ...[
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: primary.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 13,
                                color: primary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                msg.scheduledAt != null
                                    ? '${msg.scheduledAt!.hour.toString().padLeft(2, '0')}:${msg.scheduledAt!.minute.toString().padLeft(2, '0')} · Đã lên lịch'
                                    : 'Đã lên lịch',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (msg.fileName != null)
                          Icon(
                            Icons.attach_file_rounded,
                            size: 16,
                            color: secondaryText,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      msg.content,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => ref
                              .read(scheduledMessagesControllerProvider.notifier)
                              .cancel(msg.id),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                          ),
                          child: const Text(
                            'Hủy',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: () => ref
                              .read(scheduledMessagesControllerProvider.notifier)
                              .sendNow(msg.id),
                          style: FilledButton.styleFrom(
                            backgroundColor: primary.withValues(
                              alpha: isDark ? 0.22 : 0.14,
                            ),
                            foregroundColor: primary,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Gửi ngay',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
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

class _ComposeScheduledMessageSheet extends ConsumerStatefulWidget {
  final List<ConversationEntity> conversations;

  const _ComposeScheduledMessageSheet({required this.conversations});

  @override
  ConsumerState<_ComposeScheduledMessageSheet> createState() =>
      _ComposeScheduledMessageSheetState();
}

class _ComposeScheduledMessageSheetState
    extends ConsumerState<_ComposeScheduledMessageSheet> {
  late String _selectedConvId;
  int _delayHours = 1;
  final _textCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedConvId = widget.conversations.first.id;
  }

  @override
  void dispose() {
    _textCtrl.dispose();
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

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: borderColor)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Soạn tin nhắn hẹn giờ',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedConvId,
              dropdownColor: surface,
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: const InputDecoration(labelText: 'Gửi tới'),
              items: widget.conversations
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.id,
                      child: Text(
                        c.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedConvId = v);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _delayHours,
              dropdownColor: surface,
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: const InputDecoration(labelText: 'Thời gian gửi'),
              items: const [
                DropdownMenuItem(value: 1, child: Text('Sau 1 giờ')),
                DropdownMenuItem(value: 4, child: Text('Sau 4 giờ')),
                DropdownMenuItem(value: 24, child: Text('Ngày mai (08:00)')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _delayHours = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _textCtrl,
              maxLines: 3,
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: const InputDecoration(
                hintText: 'Nhập nội dung nhắc nhóm...',
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  final user = ref.read(authControllerProvider).user;
                  final err = await ref
                      .read(scheduledMessagesControllerProvider.notifier)
                      .scheduleMessage(
                        conversationId: _selectedConvId,
                        senderId: user?.id ?? '',
                        senderName: user?.fullName ?? 'Nguyễn An',
                        content: _textCtrl.text,
                        scheduledAt:
                            DateTime.now().add(Duration(hours: _delayHours)),
                      );
                  if (err == null && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: primaryOnFill,
                  minimumSize: const Size(double.infinity, 48),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'Lên lịch gửi',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}