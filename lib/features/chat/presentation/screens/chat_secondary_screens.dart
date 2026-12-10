import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/chat_entities.dart';
import '../../domain/usecases/chat_usecases.dart';
import '../controllers/chat_controller.dart';

/// Màn hình 03.02 - Tìm kiếm tin nhắn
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
    final q = _ctrl.text.trim().toLowerCase();
    final peers = ref
        .watch(friendsControllerProvider)
        .peers
        .where((p) => q.isEmpty || p.fullName.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Tìm kiếm tin nhắn')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _ctrl,
            onChanged: _onSearch,
            decoration: const InputDecoration(
              hintText: 'Tìm tên người dùng hoặc nội dung tin nhắn...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Người dùng',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 8),
          for (final p in peers) ...[
            PaperCard(
              onTap: () => context.push('/chat/peer/${p.peerId}'),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.bgWarm,
                  child: Text(p.fullName[0],
                      style: const TextStyle(color: AppColors.primary)),
                ),
                title: Text(p.fullName,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(p.isOnline ? 'Đang hoạt động' : p.className),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 10),
          Text(
            'Tin nhắn (${_msgMatches.length} kết quả)',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 8),
          if (q.isEmpty)
            const Text('Nhập từ khóa để tìm trong lịch sử trò chuyện.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
          else if (_msgMatches.isEmpty)
            const EmptyStateView(
              icon: Icons.search_off,
              title: 'Không có tin nhắn khớp',
              subtitle: 'Thử từ khóa ngắn hơn.',
            )
          else
            for (final m in _msgMatches) ...[
              PaperCard(
                onTap: () => context.push('/chat/room/${m.conversationId}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.senderName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(m.content, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

/// Màn hình 03.03 - Tin nhắn mới
class NewMessageScreen extends ConsumerWidget {
  const NewMessageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final peers = ref.watch(friendsControllerProvider).peers;

    return Scaffold(
      appBar: AppBar(title: const Text('Tin nhắn mới')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            backgroundColor: AppColors.bgWarm,
            onTap: () => context.push('/chat/create-group'),
            child: const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.primary,
                child: Icon(Icons.group_add, color: Colors.white),
              ),
              title: Text('Tạo nhóm mới',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Học và trao đổi cùng bạn bè'),
              trailing: Icon(Icons.chevron_right),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Gợi ý liên hệ',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 10),
          for (final p in peers) ...[
            PaperCard(
              onTap: () async {
                final conv = await ref
                    .read(conversationsControllerProvider.notifier)
                    .openDirectChat(p);
                if (conv != null && context.mounted) {
                  context.pushReplacement('/chat/room/${conv.id}');
                }
              },
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.bgSoft,
                  child: Text(p.fullName[0],
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700)),
                ),
                title: Text(p.fullName,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${p.className} · Bạn cùng trường'),
                trailing: const Icon(Icons.chat_bubble_outline,
                    size: 18, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

/// Màn hình 03.13 - Tạo nhóm mới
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
    final peers = ref.watch(friendsControllerProvider).peers;
    final selectedPeers =
        peers.where((p) => _selectedIds.contains(p.peerId)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Tạo nhóm')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tên nhóm',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(hintText: 'Nhóm UI/UX'),
                ),
                const SizedBox(height: 12),
                Text(
                  'Đã chọn · ${selectedPeers.length} người',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: peers.length,
              itemBuilder: (_, i) {
                final p = peers[i];
                final checked = _selectedIds.contains(p.peerId);
                return CheckboxListTile(
                  value: checked,
                  activeColor: AppColors.primary,
                  title: Text(p.fullName,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(p.className),
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _selectedIds.add(p.peerId);
                      } else {
                        _selectedIds.remove(p.peerId);
                      }
                    });
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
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
                          backgroundColor: AppColors.danger),
                    );
                  }
                },
                child: Text('Tạo nhóm (${selectedPeers.length + 1} thành viên)'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Màn hình 03.22 - Tin nhắn hẹn giờ
class ScheduledMessagesScreen extends ConsumerWidget {
  const ScheduledMessagesScreen({super.key});

  void _openComposeSheet(BuildContext context, WidgetRef ref) {
    final convs = ref.read(conversationsControllerProvider).conversations;
    if (convs.isEmpty) return;
    var selectedConvId = convs.first.id;
    final textCtrl = TextEditingController();
    int delayHours = 2;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgMain,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Soạn tin nhắn hẹn giờ',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedConvId,
                decoration: const InputDecoration(labelText: 'Gửi tới'),
                items: convs
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.title)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => selectedConvId = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: delayHours,
                decoration: const InputDecoration(labelText: 'Thời gian gửi'),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Sau 1 giờ')),
                  DropdownMenuItem(value: 4, child: Text('Sau 4 giờ')),
                  DropdownMenuItem(value: 24, child: Text('Ngày mai (08:00)')),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => delayHours = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: textCtrl,
                maxLines: 3,
                decoration:
                    const InputDecoration(hintText: 'Nhập nội dung nhắc nhóm...'),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () async {
                  final user = ref.read(authControllerProvider).user;
                  final err = await ref
                      .read(scheduledMessagesControllerProvider.notifier)
                      .scheduleMessage(
                        conversationId: selectedConvId,
                        senderId: user?.id ?? '',
                        senderName: user?.fullName ?? 'Nguyễn An',
                        content: textCtrl.text,
                        scheduledAt:
                            DateTime.now().add(Duration(hours: delayHours)),
                      );
                  if (err == null && ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Lên lịch gửi'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(scheduledMessagesControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tin nhắn hẹn giờ')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openComposeSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Soạn tin nhắn hẹn giờ'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Tin nhắn được gửi tự động, kể cả khi bạn không mở CapGo.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            const EmptyStateView(
              icon: Icons.schedule_send_outlined,
              title: 'Chưa có tin nhắn hẹn giờ',
              subtitle: 'Lên lịch nhắc lịch học nhóm hoặc gửi tài liệu đúng giờ.',
            )
          else
            for (final msg in items) ...[
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          msg.scheduledAt != null
                              ? '${msg.scheduledAt!.hour.toString().padLeft(2, '0')}:${msg.scheduledAt!.minute.toString().padLeft(2, '0')} · Đã lên lịch'
                              : 'Đã lên lịch',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            fontSize: 12,
                          ),
                        ),
                        if (msg.fileName != null)
                          const Icon(Icons.attach_file, size: 15),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(msg.content, style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => ref
                              .read(scheduledMessagesControllerProvider.notifier)
                              .cancel(msg.id),
                          child: const Text('Hủy',
                              style: TextStyle(color: AppColors.danger)),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: () => ref
                              .read(scheduledMessagesControllerProvider.notifier)
                              .sendNow(msg.id),
                          child: const Text('Gửi ngay'),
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
