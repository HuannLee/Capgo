import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/ai/chat_ai_summarizer.dart';
import '../../../../core/ai/ocr_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../study/domain/schedule_event.dart';
import '../../../study/presentation/providers/study_schedule_providers.dart';
import '../../domain/entities/chat_entities.dart';
import '../controllers/chat_controller.dart';
import '../widgets/chat_ai_sheets.dart';

/// Màn hình 03.04 (Chat 1-1), 03.14 (Chat nhóm), 03.05/03.06 (Ảnh), 03.27 (Công cụ nhóm) + AI Offline.
class ChatRoomScreen extends ConsumerStatefulWidget {
  final String conversationId;
  const ChatRoomScreen({super.key, required this.conversationId});

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final _msgController = TextEditingController();
  final _scrollController = ScrollController();
  bool _dismissedUnreadAiBanner = false;
  bool _dismissedSmartReplies = false;
  bool _hasDraftText = false;

  @override
  void initState() {
    super.initState();
    _msgController.addListener(_onDraftChanged);
  }

  void _onDraftChanged() {
    final hasText = _msgController.text.trim().isNotEmpty;
    if (hasText != _hasDraftText) {
      setState(() => _hasDraftText = hasText);
    }
  }

  @override
  void dispose() {
    _msgController.removeListener(_onDraftChanged);
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatDateChip(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(date).inDays;
    if (diff == 0) return 'Hôm nay';
    if (diff == 1) return 'Hôm qua';
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    return '$dd/$mm/${dt.year}';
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
    _scrollToBottom();
  }

  /// Chọn & xem trước nhiều ảnh (03.05 / 03.06 / 03.05a / 03.06a)
  Future<void> _pickAndPreviewImages() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 85);
    if (files.isEmpty || !mounted) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBg = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final captionCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: dialogBg,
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
      _scrollToBottom();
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
    _scrollToBottom();
  }

  List<ChatMessageInput> _mapInputs(
    List<ChatMessageEntity> messages,
    String currentUserId,
  ) {
    return messages.map((m) {
      final isMe = m.senderId == currentUserId ||
          (currentUserId.isEmpty && m.senderName == 'Nguyễn An');
      return ChatMessageInput(
        id: m.id,
        senderName: m.senderName,
        content: m.content,
        messageType: m.messageType,
        fileName: m.fileName,
        mediaCount: m.mediaUrls.length,
        createdAt: m.createdAt,
        isPinned: m.isPinned,
        isFromMe: isMe,
      );
    }).toList();
  }

  void _openAiSummarySheet({bool preferUnread = false}) {
    final state = ref.read(chatRoomControllerProvider(widget.conversationId));
    final user = ref.read(authControllerProvider).user;
    final currentUserId = user?.id ?? '';

    if (state.messages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa có tin nhắn nào để tóm tắt.')),
      );
      return;
    }

    final mapped = _mapInputs(state.messages, currentUserId);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChatAiSummarySheet(
        conversationTitle: state.conversation?.title ?? 'Cuộc trò chuyện',
        allMessages: mapped,
        initialUnreadCount: state.initialUnreadCount,
        preferUnread: preferUnread,
        onPinSummary: (summaryText) async {
          await ref
              .read(chatRoomControllerProvider(widget.conversationId).notifier)
              .sendAndPinSummary(
                senderId: currentUserId,
                senderName: user?.fullName ?? 'Nguyễn An',
                summaryText: summaryText,
              );
          _scrollToBottom();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Đã gửi và ghim tóm tắt lên nhóm')),
            );
          }
        },
        onSaveSchedule: (schedule, editedTitle, start) async {
          if (currentUserId.isEmpty || !sl.isRegistered<AppDatabase>()) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Cần đăng nhập trên thiết bị để lưu vào Lịch học.'),
                ),
              );
            }
            return false;
          }
          final res = await ref.read(scheduleRepositoryProvider).add(
                userId: currentUserId,
                title: editedTitle,
                start: start,
                end: start.add(const Duration(hours: 1)),
                reminder: ScheduleReminder.fifteenMinutes,
                metadata: ScheduleEventMetadata(
                  notes:
                      'AI trích xuất từ ${schedule.sourceSender}: ${schedule.sourceExcerpt}',
                ),
              );
          return res.fold(
            (failure) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(failure.message)),
                );
              }
              return false;
            },
            (_) {
              ref.invalidate(scheduleEventsProvider(currentUserId));
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã lưu "$editedTitle" vào Lịch học offline'),
                  ),
                );
              }
              return true;
            },
          );
        },
      ),
    );
  }

  Future<void> _scanImageMessageWithMlKit(ChatMessageEntity m) async {
    final src = m.mediaUrls.firstWhere(
      (u) => u.trim().isNotEmpty,
      orElse: () => '',
    );
    if (src.isEmpty) return;

    File? tempFile;
    String? targetPath;

    if (File(src).existsSync()) {
      targetPath = src;
    } else if (src.startsWith('data:image/')) {
      final commaIdx = src.indexOf(',');
      if (commaIdx > 0 && commaIdx + 1 < src.length) {
        try {
          final bytes = base64Decode(src.substring(commaIdx + 1));
          tempFile = File(
            '${Directory.systemTemp.path}/capgo_ocr_${DateTime.now().microsecondsSinceEpoch}.jpg',
          );
          await tempFile.writeAsBytes(bytes, flush: true);
          targetPath = tempFile.path;
        } catch (_) {
          targetPath = null;
        }
      }
    }

    if (targetPath == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ảnh này chưa có bản cục bộ trên máy để quét offline.'),
          ),
        );
      }
      return;
    }

    final ownOcr = !sl.isRegistered<OcrService>();
    final ocrService = ownOcr ? OcrService() : sl<OcrService>();
    try {
      final result = await ocrService.processFilePath(targetPath);
      if (!mounted) return;
      final user = ref.read(authControllerProvider).user;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ChatOcrResultSheet(
          ocrResult: result,
          onSendToChat: (text) async {
            await ref
                .read(chatRoomControllerProvider(widget.conversationId).notifier)
                .sendMessage(
                  senderId: user?.id ?? '',
                  senderName: user?.fullName ?? 'Nguyễn An',
                  content: '[Văn bản quét từ ảnh]\n$text',
                );
            _scrollToBottom();
          },
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể nhận diện chữ từ ảnh này.')),
        );
      }
    } finally {
      if (tempFile != null && await tempFile.exists()) {
        await tempFile.delete();
      }
      if (ownOcr) {
        await ocrService.dispose();
      }
    }
  }

  /// BottomSheet 03.27 - Công cụ nhóm
  void _openGroupToolsSheet() {
    final cid = widget.conversationId;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: textPrimary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Công cụ nhóm',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tiện ích quản lý & học tập cùng nhóm',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: softFill,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Text(
                          'Đóng',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 64,
                ),
                children: [
                  _ToolGridBtn(
                    icon: Icons.poll_outlined,
                    title: 'Bình chọn',
                    subtitle: 'Tạo & xem kết quả',
                    surface: surface,
                    borderColor: borderColor,
                    iconBg: isDark
                        ? const Color(0xFF3A2E24)
                        : const Color(0xFFEFE3D4),
                    iconFg: isDark
                        ? const Color(0xFFD7A37B)
                        : AppColors.primary,
                    textPrimary: textPrimary,
                    secondaryText: secondaryText,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      context.push('/chat/group/$cid/polls');
                    },
                  ),
                  _ToolGridBtn(
                    icon: Icons.schedule_send_outlined,
                    title: 'Tin hẹn giờ',
                    subtitle: 'Lên lịch tin nhắn',
                    surface: surface,
                    borderColor: borderColor,
                    iconBg: isDark
                        ? const Color(0xFF263324)
                        : const Color(0xFFE8F0E3),
                    iconFg: isDark
                        ? const Color(0xFF8FB57E)
                        : const Color(0xFF5E7A52),
                    textPrimary: textPrimary,
                    secondaryText: secondaryText,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      context.push('/chat/scheduled');
                    },
                  ),
                  _ToolGridBtn(
                    icon: Icons.group_outlined,
                    title: 'Thành viên',
                    subtitle: 'Vai trò & phê duyệt',
                    surface: surface,
                    borderColor: borderColor,
                    iconBg: isDark
                        ? const Color(0xFF352D24)
                        : const Color(0xFFF2EAE0),
                    iconFg: isDark
                        ? AppColors.darkPrimary
                        : const Color(0xFF8E6240),
                    textPrimary: textPrimary,
                    secondaryText: secondaryText,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      context.push('/chat/group/$cid/members');
                    },
                  ),
                  _ToolGridBtn(
                    icon: Icons.push_pin_outlined,
                    title: 'Tin đã ghim',
                    subtitle: 'Thông tin quan trọng',
                    surface: surface,
                    borderColor: borderColor,
                    iconBg: isDark
                        ? const Color(0xFF412826)
                        : const Color(0xFFFDECEB),
                    iconFg: isDark
                        ? const Color(0xFFEE7B76)
                        : const Color(0xFFD9534F),
                    textPrimary: textPrimary,
                    secondaryText: secondaryText,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      context.push('/chat/group/$cid/pinned');
                    },
                  ),
                  _ToolGridBtn(
                    icon: Icons.admin_panel_settings_outlined,
                    title: 'Phân quyền',
                    subtitle: 'Ma trận quyền nhóm',
                    surface: surface,
                    borderColor: borderColor,
                    iconBg: isDark
                        ? const Color(0xFF232D3B)
                        : const Color(0xFFE8EEF5),
                    iconFg: isDark
                        ? const Color(0xFF8AB0DF)
                        : const Color(0xFF4F709C),
                    textPrimary: textPrimary,
                    secondaryText: secondaryText,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      context.push('/chat/group/$cid/permissions');
                    },
                  ),
                  _ToolGridBtn(
                    icon: Icons.folder_copy_outlined,
                    title: 'Kho ảnh & File',
                    subtitle: 'Nội dung đã chia sẻ',
                    surface: surface,
                    borderColor: borderColor,
                    iconBg: isDark
                        ? const Color(0xFF332720)
                        : const Color(0xFFF3E8DC),
                    iconFg: isDark ? AppColors.darkPrimary : AppColors.primary,
                    textPrimary: textPrimary,
                    secondaryText: secondaryText,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      context.push('/chat/group/$cid/media');
                    },
                  ),
                  _ToolGridBtn(
                    icon: Icons.auto_awesome_rounded,
                    title: 'Tóm tắt AI',
                    subtitle: 'Tóm tắt offline bằng Isolate',
                    surface: surface,
                    borderColor: borderColor,
                    iconBg: isDark
                        ? const Color(0xFF3A2E24)
                        : const Color(0xFFEFE3D4),
                    iconFg: isDark ? AppColors.darkPrimary : AppColors.primary,
                    textPrimary: textPrimary,
                    secondaryText: secondaryText,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _openAiSummarySheet(preferUnread: true);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final composerBg =
        isDark ? const Color(0xFF1E1916) : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final myBubbleBg = isDark ? const Color(0xFF8D5C3A) : AppColors.primary;
    final myBubbleText = isDark ? const Color(0xFFFAF7F2) : Colors.white;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final onlineDot =
        isDark ? const Color(0xFF4CAF50) : const Color(0xFF2E7D32);
    final groupBg =
        isDark ? const Color(0xFF332720) : const Color(0xFFF3E8DC);
    final heartColor =
        isDark ? const Color(0xFFEE7B76) : const Color(0xFFD9534F);

    final state = ref.watch(chatRoomControllerProvider(widget.conversationId));
    final friends = ref.watch(friendsControllerProvider);
    final currentUserId = ref.watch(authControllerProvider).user?.id ?? '';
    final conv = state.conversation;
    final pinned = state.pinnedMessages;

    final isPeerOnline = conv != null &&
        !conv.isGroup &&
        conv.peerId != null &&
        friends.acceptedFriends
            .any((p) => p.peerId == conv.peerId && p.isOnline);

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: borderColor),
        ),
        title: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (conv?.isGroup == true) {
              context.push('/chat/group/${widget.conversationId}/info');
            } else if (conv?.peerId != null) {
              context.push('/chat/peer/${conv!.peerId}');
            }
          },
          child: Row(
            children: [
              if (conv?.isGroup == true)
                CircleAvatar(
                  radius: 19,
                  backgroundColor: groupBg,
                  child: Icon(
                    Icons.groups_outlined,
                    size: 20,
                    color: primary,
                  ),
                )
              else
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    LiveUserAvatar(
                      userId: conv?.peerId,
                      fallbackName: conv?.title ?? 'Trò chuyện',
                      radius: 19,
                    ),
                    if (isPeerOnline)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: onlineDot,
                            shape: BoxShape.circle,
                            border: Border.all(color: canvas, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conv?.title ?? 'Trò chuyện',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      conv?.isGroup == true
                          ? 'Nhóm học tập · Chạm xem thông tin'
                          : (isPeerOnline ? 'Đang hoạt động' : 'Bạn học VKU'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: (conv?.isGroup != true && isPeerOnline)
                            ? onlineDot
                            : secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          _HeaderRoomButton(
            tooltip: 'Tóm tắt AI Offline',
            icon: Icons.auto_awesome_rounded,
            surface: surface,
            borderColor: borderColor,
            iconColor: primary,
            onTap: () => _openAiSummarySheet(preferUnread: true),
          ),
          const SizedBox(width: 8),
          _HeaderRoomButton(
            tooltip: 'Gọi video nhóm',
            icon: Icons.videocam_outlined,
            surface: surface,
            borderColor: borderColor,
            iconColor: textPrimary,
            onTap: () => context.push('/chat/call/${widget.conversationId}'),
          ),
          const SizedBox(width: 8),
          _HeaderRoomButton(
            tooltip: conv?.isGroup == true ? 'Công cụ nhóm' : 'Tin hẹn giờ',
            icon: Icons.more_vert_rounded,
            surface: surface,
            borderColor: borderColor,
            iconColor: textPrimary,
            onTap: () {
              if (conv?.isGroup == true) {
                _openGroupToolsSheet();
              } else {
                context.push('/chat/scheduled');
              }
            },
          ),
          const SizedBox(width: 14),
        ],
      ),
      body: Column(
        children: [
          // Pinned message floating card
          if (pinned.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
              child: Material(
                color: surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: borderColor, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.push(
                    '/chat/group/${widget.conversationId}/pinned',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 3,
                          height: 32,
                          decoration: BoxDecoration(
                            color: primary,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.push_pin_rounded,
                                    size: 12,
                                    color: primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Tin đã ghim',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                pinned.first.content,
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
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: hintText,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Unread AI Summary Banner
          if (state.initialUnreadCount > 0 &&
              !_dismissedUnreadAiBanner &&
              state.messages.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
              child: Material(
                color: softFill,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: borderColor, width: 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: primary,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Tóm tắt ${state.initialUnreadCount} tin chưa đọc bằng AI Offline',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () =>
                            _openAiSummarySheet(preferUnread: true),
                        style: TextButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: primaryOnFill,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 30),
                          shape: const StadiumBorder(),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Tóm tắt',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ẩn gợi ý',
                        constraints:
                            const BoxConstraints(minWidth: 28, minHeight: 28),
                        padding: const EdgeInsets.all(4),
                        style: IconButton.styleFrom(
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: hintText,
                        ),
                        onPressed: () =>
                            setState(() => _dismissedUnreadAiBanner = true),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Message stream
          Expanded(
            child: state.isLoading
                ? Center(child: CircularProgressIndicator(color: primary))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    itemCount: state.messages.length,
                    itemBuilder: (_, idx) {
                      final messages = state.messages;
                      final m = messages[idx];
                      final prev = idx > 0 ? messages[idx - 1] : null;
                      final next = idx + 1 < messages.length
                          ? messages[idx + 1]
                          : null;

                      final isMe = m.senderId == currentUserId ||
                          (currentUserId.isEmpty &&
                              m.senderName == 'Nguyễn An');
                      final showDateChip = prev == null ||
                          !_isSameDay(prev.createdAt, m.createdAt);
                      final isFirstOfCluster = prev == null ||
                          prev.senderId != m.senderId ||
                          !_isSameDay(prev.createdAt, m.createdAt);
                      final isLastOfCluster = next == null ||
                          next.senderId != m.senderId ||
                          !_isSameDay(next.createdAt, m.createdAt);

                      final hh = m.createdAt.hour.toString().padLeft(2, '0');
                      final mm = m.createdAt.minute.toString().padLeft(2, '0');

                      return Column(
                        children: [
                          if (showDateChip)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: softFill,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    _formatDateChip(m.createdAt),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: secondaryText,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: m.likesCount > 0
                                  ? 14
                                  : (isLastOfCluster ? 10 : 4),
                            ),
                            child: isMe
                                ? Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: _MessageBubble(
                                          message: m,
                                          isMe: true,
                                          isDark: isDark,
                                          surface: surface,
                                          softFill: softFill,
                                          borderColor: borderColor,
                                          primary: primary,
                                          primaryOnFill: primaryOnFill,
                                          myBubbleBg: myBubbleBg,
                                          myBubbleText: myBubbleText,
                                          textPrimary: textPrimary,
                                          secondaryText: secondaryText,
                                          heartColor: heartColor,
                                          onLongPress: () =>
                                              _showMessageActions(m),
                                        ),
                                      ),
                                      if (isLastOfCluster)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 4,
                                            right: 4,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '$hh:$mm',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  color: hintText,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.done_all_rounded,
                                                size: 13,
                                                color: primary,
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  )
                                : Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Avatar luôn nằm ở đoạn hội thoại đầu tiên của cụm tin liên tiếp
                                      if (isFirstOfCluster)
                                        LiveUserAvatar(
                                          userId: m.senderId,
                                          fallbackName: m.senderName,
                                          radius: 14,
                                        )
                                      else
                                        const SizedBox(width: 28),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            if (conv?.isGroup == true &&
                                                isFirstOfCluster)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 4,
                                                  bottom: 4,
                                                ),
                                                child: Text(
                                                  m.senderName,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: primary,
                                                  ),
                                                ),
                                              ),
                                            _MessageBubble(
                                              message: m,
                                              isMe: false,
                                              isDark: isDark,
                                              surface: surface,
                                              softFill: softFill,
                                              borderColor: borderColor,
                                              primary: primary,
                                              primaryOnFill: primaryOnFill,
                                              myBubbleBg: myBubbleBg,
                                              myBubbleText: myBubbleText,
                                              textPrimary: textPrimary,
                                              secondaryText: secondaryText,
                                              heartColor: heartColor,
                                              onLongPress: () =>
                                                  _showMessageActions(m),
                                            ),
                                            if (isLastOfCluster)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 4,
                                                  left: 4,
                                                ),
                                                child: Text(
                                                  '$hh:$mm',
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: hintText,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
          ),

          // Smart Reply Offline Strip
          Builder(
            builder: (context) {
              if (state.isLoading ||
                  state.messages.isEmpty ||
                  _dismissedSmartReplies ||
                  _hasDraftText) {
                return const SizedBox.shrink();
              }
              ChatMessageEntity? lastReal;
              for (var i = state.messages.length - 1; i >= 0; i--) {
                if (state.messages[i].messageType != 'system') {
                  lastReal = state.messages[i];
                  break;
                }
              }
              final lastIsMe = lastReal == null ||
                  lastReal.senderId == currentUserId ||
                  (currentUserId.isEmpty &&
                      lastReal.senderName == 'Nguyễn An');
              if (lastIsMe) return const SizedBox.shrink();

              final tail = state.messages.length > 6
                  ? state.messages.sublist(state.messages.length - 6)
                  : state.messages;
              final replies = ChatAiSummarizer.generateSmartReplies(
                _mapInputs(tail, currentUserId),
              );
              final user = ref.read(authControllerProvider).user;

              return Container(
                height: 40,
                padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
                decoration: BoxDecoration(
                  color: canvas,
                  border: Border(top: BorderSide(color: borderColor, width: 0.6)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: replies.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (_, idx) {
                          final reply = replies[idx];
                          return Material(
                            color: surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                              side: BorderSide(color: borderColor, width: 0.9),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () async {
                                await ref
                                    .read(
                                      chatRoomControllerProvider(
                                        widget.conversationId,
                                      ).notifier,
                                    )
                                    .sendMessage(
                                      senderId: user?.id ?? '',
                                      senderName:
                                          user?.fullName ?? 'Nguyễn An',
                                      content: reply,
                                    );
                                _scrollToBottom();
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 5,
                                ),
                                child: Text(
                                  reply,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    IconButton(
                      tooltip: 'Ẩn gợi ý trả lời',
                      constraints:
                          const BoxConstraints(minWidth: 26, minHeight: 26),
                      padding: const EdgeInsets.all(2),
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: hintText,
                      ),
                      onPressed: () =>
                          setState(() => _dismissedSmartReplies = true),
                    ),
                  ],
                ),
              );
            },
          ),

          // Docked Pill Composer
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: composerBg,
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Chọn ảnh',
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    padding: const EdgeInsets.all(6),
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(Icons.image_outlined, size: 20, color: primary),
                    onPressed: _pickAndPreviewImages,
                  ),
                  IconButton(
                    tooltip: 'Đính kèm tài liệu',
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    padding: const EdgeInsets.all(6),
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(
                      Icons.attach_file_rounded,
                      size: 20,
                      color: primary,
                    ),
                    onPressed: _pickFile,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: softFill,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _msgController,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendText(),
                        style: TextStyle(fontSize: 13.5, color: textPrimary),
                        decoration: InputDecoration(
                          hintText: 'Nhắn tin...',
                          hintStyle: TextStyle(fontSize: 13.5, color: hintText),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _sendText,
                      child: Tooltip(
                        message: 'Gửi',
                        child: SizedBox(
                          width: 38,
                          height: 38,
                          child: Icon(
                            Icons.send_rounded,
                            size: 18,
                            color: primaryOnFill,
                          ),
                        ),
                      ),
                    ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final heartColor =
        isDark ? const Color(0xFFEE7B76) : const Color(0xFFD9534F);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                m.isLiked ? Icons.favorite_rounded : Icons.favorite_border,
                color: heartColor,
              ),
              title: Text(m.isLiked ? 'Bỏ thả tim' : 'Thả tim tin nhắn'),
              onTap: () {
                Navigator.of(ctx).pop();
                ref
                    .read(
                      chatRoomControllerProvider(widget.conversationId).notifier,
                    )
                    .toggleLike(m.id);
              },
            ),
            ListTile(
              leading: Icon(Icons.push_pin_outlined, color: primary),
              title: Text(
                m.isPinned
                    ? 'Bỏ ghim khỏi bảng tin'
                    : 'Ghim lên Bảng thông tin nhóm',
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                ref
                    .read(
                      chatRoomControllerProvider(widget.conversationId).notifier,
                    )
                    .togglePin(m.id);
              },
            ),
            if (m.mediaUrls.isNotEmpty)
              ListTile(
                leading: Icon(Icons.document_scanner_outlined, color: primary),
                title: const Text('Quét chữ từ ảnh (ML Kit Offline)'),
                subtitle: const Text('Nhận diện văn bản trực tiếp trên thiết bị'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _scanImageMessageWithMlKit(m);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _HeaderRoomButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color surface;
  final Color borderColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _HeaderRoomButton({
    required this.tooltip,
    required this.icon,
    required this.surface,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: surface,
        shape: CircleBorder(side: BorderSide(color: borderColor, width: 1)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 18, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessageEntity message;
  final bool isMe;
  final bool isDark;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color primaryOnFill;
  final Color myBubbleBg;
  final Color myBubbleText;
  final Color textPrimary;
  final Color secondaryText;
  final Color heartColor;
  final VoidCallback onLongPress;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.isDark,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.primaryOnFill,
    required this.myBubbleBg,
    required this.myBubbleText,
    required this.textPrimary,
    required this.secondaryText,
    required this.heartColor,
    required this.onLongPress,
  });

  String _formatFileSize(int? bytes) {
    if (bytes == null || bytes <= 0) return 'Tài liệu đính kèm';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.of(context).size.width * 0.74;
    final bubbleRadius = isMe
        ? const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(5),
          )
        : const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(5),
            bottomRight: Radius.circular(18),
          );

    return GestureDetector(
      onLongPress: onLongPress,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            constraints: BoxConstraints(maxWidth: maxWidth),
            decoration: BoxDecoration(
              color: isMe ? myBubbleBg : surface,
              borderRadius: bubbleRadius,
              border: isMe ? null : Border.all(color: borderColor, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.mediaUrls.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: message.mediaUrls.map((url) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: capGoImage(
                          url,
                          width: 160,
                          height: 120,
                          fit: BoxFit.cover,
                        ),
                      );
                    }).toList(),
                  ),
                  if (message.content.isNotEmpty) const SizedBox(height: 8),
                ],
                if (message.fileName != null)
                  Container(
                    margin: EdgeInsets.only(
                      bottom: message.content.isNotEmpty ? 8 : 0,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isMe
                          ? Colors.white.withValues(alpha: 0.16)
                          : (isDark
                              ? primary.withValues(alpha: 0.14)
                              : primary.withValues(alpha: 0.09)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: isMe
                                ? Colors.white.withValues(alpha: 0.22)
                                : primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.insert_drive_file_outlined,
                            size: 16,
                            color: isMe ? Colors.white : primaryOnFill,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                message.fileName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isMe ? myBubbleText : textPrimary,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                _formatFileSize(message.fileSizeBytes),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: isMe
                                      ? myBubbleText.withValues(alpha: 0.8)
                                      : secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                if (message.content.isNotEmpty)
                  Text(
                    message.content,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: isMe ? myBubbleText : textPrimary,
                    ),
                  ),
              ],
            ),
          ),
          if (message.likesCount > 0)
            Positioned(
              bottom: -10,
              left: isMe ? 10 : null,
              right: isMe ? null : 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: borderColor, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(alpha: isDark ? 0.25 : 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Text(
                  '♥ ${message.likesCount}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: heartColor,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ToolGridBtn extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color surface;
  final Color borderColor;
  final Color iconBg;
  final Color iconFg;
  final Color textPrimary;
  final Color secondaryText;
  final VoidCallback onTap;

  const _ToolGridBtn({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.surface,
    required this.borderColor,
    required this.iconBg,
    required this.iconFg,
    required this.textPrimary,
    required this.secondaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: iconFg, size: 18),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
