import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/chat_entities.dart';
import '../controllers/chat_controller.dart';

/// Màn hình 03.04 (Chat 1-1), 03.14 (Chat nhóm), 03.05/03.06 (Ảnh), 03.27 (Công cụ nhóm).
class ChatRoomScreen extends ConsumerStatefulWidget {
  final String conversationId;
  const ChatRoomScreen({super.key, required this.conversationId});

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final _msgController = TextEditingController();

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;
    final user = ref.read(authControllerProvider).user;
    _msgController.clear();
    await ref
        .read(chatRoomControllerProvider(widget.conversationId).notifier)
        .sendMessage(
          senderId: user?.id ?? '',
          senderName: user?.fullName ?? 'Nguyễn An',
          content: text,
        );
  }

  /// Chọn & xem trước nhiều ảnh (03.05 / 03.06 / 03.05a / 03.06a)
  Future<void> _pickAndPreviewImages() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 85);
    if (files.isEmpty || !mounted) return;

    final captionCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgMain,
        title: Text('Xem trước ảnh (${files.length})'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: files.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(files[i].path),
                      width: 110,
                      height: 110,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: captionCtrl,
                decoration: const InputDecoration(
                  hintText: 'Thêm chú thích cho ảnh',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Gửi ${files.length} ảnh'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final user = ref.read(authControllerProvider).user;
      await ref
          .read(chatRoomControllerProvider(widget.conversationId).notifier)
          .sendMessage(
            senderId: user?.id ?? '',
            senderName: user?.fullName ?? 'Nguyễn An',
            content: captionCtrl.text.trim(),
            messageType: 'image',
            mediaUrls: files.map((f) => f.path).toList(),
          );
    }
    captionCtrl.dispose();
  }

  /// Chọn file đính kèm thật (PDF/DOCX...)
  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.isEmpty || !mounted) return;
    final picked = result.files.first;
    final user = ref.read(authControllerProvider).user;
    await ref
        .read(chatRoomControllerProvider(widget.conversationId).notifier)
        .sendMessage(
          senderId: user?.id ?? '',
          senderName: user?.fullName ?? 'Nguyễn An',
          content: 'Đã chia sẻ tài liệu.',
          messageType: 'file',
          fileName: picked.name,
          fileSizeBytes: picked.size,
        );
  }

  /// BottomSheet 03.27 - Công cụ nhóm
  void _openGroupToolsSheet() {
    final cid = widget.conversationId;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.bgMain,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Công cụ nhóm',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.3,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _ToolGridBtn(
                  icon: Icons.poll_outlined,
                  title: 'Bình chọn',
                  subtitle: 'Tạo & xem kết quả',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.push('/chat/group/$cid/polls');
                  },
                ),
                _ToolGridBtn(
                  icon: Icons.schedule_send_outlined,
                  title: 'Tin hẹn giờ',
                  subtitle: 'Lên lịch tin nhắn',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.push('/chat/scheduled');
                  },
                ),
                _ToolGridBtn(
                  icon: Icons.group_outlined,
                  title: 'Thành viên',
                  subtitle: 'Vai trò & phê duyệt',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.push('/chat/group/$cid/members');
                  },
                ),
                _ToolGridBtn(
                  icon: Icons.push_pin_outlined,
                  title: 'Tin đã ghim',
                  subtitle: 'Thông tin quan trọng',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.push('/chat/group/$cid/pinned');
                  },
                ),
                _ToolGridBtn(
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Phân quyền',
                  subtitle: 'Ma trận quyền nhóm',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.push('/chat/group/$cid/permissions');
                  },
                ),
                _ToolGridBtn(
                  icon: Icons.folder_copy_outlined,
                  title: 'Kho ảnh & File',
                  subtitle: 'Nội dung đã chia sẻ',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.push('/chat/group/$cid/media');
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatRoomControllerProvider(widget.conversationId));
    final currentUserId = ref.watch(authControllerProvider).user?.id ?? '';
    final conv = state.conversation;
    final pinned = state.pinnedMessages;

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: () {
            if (conv?.isGroup == true) {
              context.push('/chat/group/${widget.conversationId}/info');
            } else if (conv?.peerId != null) {
              context.push('/chat/peer/${conv!.peerId}');
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                conv?.title ?? 'Trò chuyện',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              Text(
                conv?.isGroup == true ? 'Nhóm học tập · Chạm xem thông tin' : 'Đang hoạt động',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Gọi video nhóm (Chặng 3 WebRTC)',
            icon: const Icon(Icons.videocam_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tính năng Gọi video WebRTC sẽ được kích hoạt ở Chặng 3 (TV1-04).'),
                ),
              );
            },
          ),
          IconButton(
            tooltip: conv?.isGroup == true ? 'Công cụ nhóm' : 'Tin hẹn giờ',
            icon: const Icon(Icons.more_vert),
            onPressed: () {
              if (conv?.isGroup == true) {
                _openGroupToolsSheet();
              } else {
                context.push('/chat/scheduled');
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (pinned.isNotEmpty)
            InkWell(
              onTap: () =>
                  context.push('/chat/group/${widget.conversationId}/pinned'),
              child: Container(
                width: double.infinity,
                color: AppColors.bgWarm,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.push_pin,
                        size: 15, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tin nhắn đã ghim: ${pinned.first.content}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 16),
                  ],
                ),
              ),
            ),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: state.messages.length,
                    itemBuilder: (_, idx) {
                      final m = state.messages[idx];
                      final isMe = m.senderId == currentUserId ||
                          m.senderName == 'Nguyễn An';
                      return _MessageBubble(
                        message: m,
                        isMe: isMe,
                        onLongPress: () => _showMessageActions(m),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.bgWhite,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Chọn ảnh',
                    icon: const Icon(Icons.image_outlined,
                        color: AppColors.primary),
                    onPressed: _pickAndPreviewImages,
                  ),
                  IconButton(
                    tooltip: 'Đính kèm tài liệu',
                    icon: const Icon(Icons.attach_file,
                        color: AppColors.textSecondary),
                    onPressed: _pickFile,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      onSubmitted: (_) => _sendText(),
                      decoration: const InputDecoration(
                        hintText: 'Nhắn tin...',
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Gửi',
                    icon: const Icon(Icons.send_rounded,
                        color: AppColors.primary),
                    onPressed: _sendText,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMessageActions(ChatMessageEntity m) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.bgMain,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                m.isLiked ? Icons.favorite : Icons.favorite_border,
                color: AppColors.danger,
              ),
              title: Text(m.isLiked ? 'Bỏ thả tim' : 'Thả tim tin nhắn'),
              onTap: () {
                Navigator.of(ctx).pop();
                ref
                    .read(
                        chatRoomControllerProvider(widget.conversationId).notifier)
                    .toggleLike(m.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.push_pin_outlined,
                  color: AppColors.primary),
              title: Text(
                m.isPinned
                    ? 'Bỏ ghim khỏi bảng tin'
                    : 'Ghim lên Bảng thông tin nhóm',
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                ref
                    .read(
                        chatRoomControllerProvider(widget.conversationId).notifier)
                    .togglePin(m.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessageEntity message;
  final bool isMe;
  final VoidCallback onLongPress;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final hh = message.createdAt.hour.toString().padLeft(2, '0');
    final mm = message.createdAt.minute.toString().padLeft(2, '0');

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.76,
          ),
          decoration: BoxDecoration(
            color: isMe ? AppColors.primary : AppColors.bgWhite,
            borderRadius: BorderRadius.circular(14),
            border: isMe ? null : Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMe)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    message.senderName,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              if (message.mediaUrls.isNotEmpty) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: message.mediaUrls.map((p) {
                    final f = File(p);
                    if (!f.existsSync()) return const SizedBox.shrink();
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(f, width: 140, height: 110, fit: BoxFit.cover),
                    );
                  }).toList(),
                ),
                if (message.content.isNotEmpty) const SizedBox(height: 6),
              ],
              if (message.fileName != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isMe ? Colors.white24 : AppColors.bgSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.insert_drive_file_outlined,
                        size: 16,
                        color: isMe ? Colors.white : AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          message.fileName!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isMe ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (message.content.isNotEmpty)
                Text(
                  message.content,
                  style: TextStyle(
                    fontSize: 13,
                    color: isMe ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$hh:$mm${isMe ? ' · Đã xem' : ''}',
                    style: TextStyle(
                      fontSize: 10,
                      color: isMe ? AppColors.bgWarm : AppColors.textHint,
                    ),
                  ),
                  if (message.likesCount > 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      '♥ ${message.likesCount}',
                      style: TextStyle(
                        fontSize: 10,
                        color: isMe ? Colors.white : AppColors.danger,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolGridBtn extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ToolGridBtn({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.bgWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 12)),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
