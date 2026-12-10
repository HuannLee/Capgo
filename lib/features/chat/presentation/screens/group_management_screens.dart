import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/chat_controller.dart';

/// Màn hình 03.15 - Thông tin nhóm
class GroupInfoScreen extends ConsumerWidget {
  final String conversationId;
  const GroupInfoScreen({super.key, required this.conversationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(groupManagementControllerProvider(conversationId));
    final group = state.group;

    return Scaffold(
      appBar: AppBar(title: const Text('Thông tin nhóm')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            backgroundColor: AppColors.bgWarm,
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.groups, size: 30, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Text(
                  group?.title ?? 'Nhóm UI/UX',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${state.activeMembers.length} thành viên · Tạo bởi bạn',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.folder_copy_outlined,
                      color: AppColors.primary),
                  title: const Text('Ảnh, tài liệu và liên kết'),
                  subtitle: const Text('Xem nội dung nhóm đã chia sẻ'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      context.push('/chat/group/$conversationId/media'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.push_pin_outlined,
                      color: AppColors.primary),
                  title: const Text('Bảng thông tin ghim'),
                  subtitle: const Text('Quyết định & tài liệu quan trọng'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      context.push('/chat/group/$conversationId/pinned'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.poll_outlined,
                      color: AppColors.primary),
                  title: const Text('Bình chọn nhóm'),
                  subtitle:
                      Text('${state.polls.length} bình chọn đang theo dõi'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      context.push('/chat/group/$conversationId/polls'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.group_outlined,
                      color: AppColors.primary),
                  title: Text(
                      'Quản lý thành viên (${state.activeMembers.length})'),
                  subtitle: state.pendingMembers.isNotEmpty
                      ? Text(
                          '${state.pendingMembers.length} yêu cầu chờ phê duyệt',
                          style: const TextStyle(color: AppColors.primary))
                      : null,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      context.push('/chat/group/$conversationId/members'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.admin_panel_settings_outlined,
                      color: AppColors.primary),
                  title: const Text('Phân quyền quản trị nhóm'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      context.push('/chat/group/$conversationId/permissions'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              await ref
                  .read(groupManagementControllerProvider(conversationId)
                      .notifier)
                  .leaveGroup();
              if (context.mounted) context.go('/chat');
            },
            icon: const Icon(Icons.exit_to_app, color: AppColors.danger),
            label: const Text('Rời nhóm',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}

/// Màn hình 03.16 - Kho hình ảnh & File nhóm
class GroupSharedMediaScreen extends ConsumerWidget {
  final String conversationId;
  const GroupSharedMediaScreen({super.key, required this.conversationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final msgs = ref.watch(chatRoomControllerProvider(conversationId)).messages;
    final images = msgs.where((m) => m.mediaUrls.isNotEmpty).toList();
    final files = msgs.where((m) => m.fileName != null).toList();
    final links =
        msgs.where((m) => m.content.contains('http')).toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Nội dung đã chia sẻ'),
          bottom: const TabBar(
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Ảnh'),
              Tab(text: 'Tài liệu'),
              Tab(text: 'Liên kết'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            images.isEmpty
                ? const EmptyStateView(
                    icon: Icons.photo_library_outlined,
                    title: 'Chưa có ảnh chia sẻ',
                    subtitle: 'Ảnh gửi trong nhóm sẽ tự động lưu tại đây.',
                  )
                : GridView.count(
                    crossAxisCount: 3,
                    padding: const EdgeInsets.all(12),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    children: [
                      for (final m in images)
                        for (final path in m.mediaUrls)
                          if (File(path).existsSync())
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(File(path), fit: BoxFit.cover),
                            ),
                    ],
                  ),
            files.isEmpty
                ? const EmptyStateView(
                    icon: Icons.description_outlined,
                    title: 'Chưa có tài liệu',
                    subtitle: 'Tệp PDF, DOCX gửi trong nhóm sẽ hiện tại đây.',
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final f in files) ...[
                        PaperCard(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.picture_as_pdf,
                                color: AppColors.primary),
                            title: Text(f.fileName ?? 'Tài liệu',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle: Text('Gửi bởi ${f.senderName}'),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
            links.isEmpty
                ? const EmptyStateView(
                    icon: Icons.link,
                    title: 'Chưa có liên kết',
                    subtitle: 'Các đường dẫn Figma/tài liệu gửi trong nhóm sẽ hiện ở đây.',
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final l in links)
                        PaperCard(child: Text(l.content)),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}

/// Màn hình 03.17 - Quản lý thành viên nhóm
class GroupMembersScreen extends ConsumerWidget {
  final String conversationId;
  const GroupMembersScreen({super.key, required this.conversationId});

  String _roleLabel(String role) {
    return switch (role) {
      'admin' => 'Quản trị viên',
      'moderator' => 'Điều phối viên',
      _ => 'Thành viên',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(groupManagementControllerProvider(conversationId));

    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý thành viên nhóm')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (state.pendingMembers.isNotEmpty) ...[
            Text(
              'Yêu cầu tham gia · ${state.pendingMembers.length}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 8),
            for (final m in state.pendingMembers) ...[
              PaperCard(
                backgroundColor: AppColors.bgWarm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.fullName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(m.className,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => ref
                                .read(groupManagementControllerProvider(
                                        conversationId)
                                    .notifier)
                                .rejectMember(m.id),
                            child: const Text('Từ chối'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => ref
                                .read(groupManagementControllerProvider(
                                        conversationId)
                                    .notifier)
                                .approveMember(m.id),
                            child: const Text('Phê duyệt'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
          Text(
            'Thành viên · ${state.activeMembers.length}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 8),
          for (final m in state.activeMembers) ...[
            PaperCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.bgWarm,
                  child: Text(m.fullName[0],
                      style: const TextStyle(color: AppColors.primary)),
                ),
                title: Text(m.fullName,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(_roleLabel(m.role)),
                trailing: m.role == 'admin'
                    ? const Chip(label: Text('Admin'))
                    : PopupMenuButton<String>(
                        onSelected: (role) => ref
                            .read(groupManagementControllerProvider(
                                    conversationId)
                                .notifier)
                            .updateRole(m.id, role),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'moderator',
                            child: Text('Đặt làm Điều phối viên'),
                          ),
                          PopupMenuItem(
                            value: 'member',
                            child: Text('Đặt làm Thành viên'),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

/// Màn hình 03.18 - Phân quyền quản trị nhóm (Ma trận quyền 3 vai trò)
class GroupPermissionsScreen extends ConsumerStatefulWidget {
  final String conversationId;
  const GroupPermissionsScreen({super.key, required this.conversationId});

  @override
  ConsumerState<GroupPermissionsScreen> createState() =>
      _GroupPermissionsScreenState();
}

class _GroupPermissionsScreenState
    extends ConsumerState<GroupPermissionsScreen> {
  static const _labels = [
    ('post', 'Đăng tin nhắn'),
    ('poll', 'Tạo bình chọn'),
    ('invite', 'Mời thành viên'),
    ('pin', 'Ghim nội dung'),
    ('delete', 'Xóa nội dung'),
    ('change_role', 'Đổi vai trò'),
    ('approve', 'Duyệt thành viên mới'),
  ];

  late Map<String, Map<String, bool>> _matrix;
  late bool _requireApproval;
  bool _initialized = false;

  void _initFromState(GroupManagementState state) {
    if (_initialized) return;
    final src = state.group?.permissionsMatrix ?? {};
    _matrix = {
      'moderator': Map<String, bool>.from(src['moderator'] ?? {}),
      'member': Map<String, bool>.from(src['member'] ?? {}),
    };
    _requireApproval = state.group?.requireApproval ?? true;
    _initialized = true;
  }

  @override
  Widget build(BuildContext context) {
    final state =
        ref.watch(groupManagementControllerProvider(widget.conversationId));
    _initFromState(state);

    return Scaffold(
      appBar: AppBar(title: const Text('Phân quyền nhóm')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Phân công rõ ràng, làm việc nhẹ nhàng',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Điều phối viên hỗ trợ quản lý nội dung; quyền của Quản trị viên được giữ cố định.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              children: [
                const Row(
                  children: [
                    Expanded(
                        flex: 3,
                        child: Text('Quyền hạn',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 12))),
                    Expanded(
                        child: Center(
                            child: Text('Quản trị',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11)))),
                    Expanded(
                        child: Center(
                            child: Text('Điều phối',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11)))),
                    Expanded(
                        child: Center(
                            child: Text('Thành viên',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11)))),
                  ],
                ),
                const Divider(),
                for (final item in _labels)
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(item.$2,
                            style: const TextStyle(fontSize: 12)),
                      ),
                      const Expanded(
                        child: Center(
                          child: Icon(Icons.check,
                              size: 18, color: AppColors.success),
                        ),
                      ),
                      Expanded(
                        child: Checkbox(
                          value: _matrix['moderator']?[item.$1] ?? false,
                          activeColor: AppColors.primary,
                          onChanged: (v) => setState(() {
                            _matrix['moderator']?[item.$1] = v ?? false;
                          }),
                        ),
                      ),
                      Expanded(
                        child: Checkbox(
                          value: _matrix['member']?[item.$1] ?? false,
                          activeColor: AppColors.primary,
                          onChanged: (v) => setState(() {
                            _matrix['member']?[item.$1] = v ?? false;
                          }),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PaperCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Yêu cầu quản trị viên phê duyệt'),
              value: _requireApproval,
              activeThumbColor: AppColors.primary,
              onChanged: (v) => setState(() => _requireApproval = v),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              await ref
                  .read(groupManagementControllerProvider(
                          widget.conversationId)
                      .notifier)
                  .savePermissions(
                    matrix: _matrix,
                    requireApproval: _requireApproval,
                  );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã lưu phân quyền nhóm!'),
                    backgroundColor: AppColors.success,
                  ),
                );
                context.pop();
              }
            },
            child: const Text('Lưu phân quyền'),
          ),
        ],
      ),
    );
  }
}

/// Màn hình 03.19 (Tạo bình chọn) & 03.20 (Kết quả bình chọn)
class GroupPollsScreen extends ConsumerWidget {
  final String conversationId;
  const GroupPollsScreen({super.key, required this.conversationId});

  void _openCreatePollDialog(BuildContext context, WidgetRef ref) {
    final qCtrl = TextEditingController();
    final o1Ctrl = TextEditingController();
    final o2Ctrl = TextEditingController();
    final o3Ctrl = TextEditingController();
    var allowMultiple = false;
    var isAnonymous = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AppColors.bgMain,
          title: const Text('Tạo bình chọn'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: qCtrl,
                  decoration: const InputDecoration(labelText: 'Câu hỏi *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: o1Ctrl,
                  decoration: const InputDecoration(labelText: 'Phương án 1 *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: o2Ctrl,
                  decoration: const InputDecoration(labelText: 'Phương án 2 *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: o3Ctrl,
                  decoration: const InputDecoration(labelText: 'Phương án 3'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cho phép chọn nhiều',
                      style: TextStyle(fontSize: 13)),
                  value: allowMultiple,
                  onChanged: (v) => setModalState(() => allowMultiple = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Bỏ phiếu ẩn danh',
                      style: TextStyle(fontSize: 13)),
                  value: isAnonymous,
                  onChanged: (v) => setModalState(() => isAnonymous = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                final user = ref.read(authControllerProvider).user;
                final err = await ref
                    .read(groupManagementControllerProvider(conversationId)
                        .notifier)
                    .createPoll(
                      creatorName: user?.fullName ?? 'Nguyễn An',
                      question: qCtrl.text,
                      options: [o1Ctrl.text, o2Ctrl.text, o3Ctrl.text],
                      allowMultiple: allowMultiple,
                      isAnonymous: isAnonymous,
                    );
                if (err == null && ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Đăng bình chọn'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(groupManagementControllerProvider(conversationId));

    return Scaffold(
      appBar: AppBar(title: const Text('Bình chọn & kết quả')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openCreatePollDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tạo bình chọn'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (state.polls.isEmpty)
            const EmptyStateView(
              icon: Icons.poll_outlined,
              title: 'Chưa có bình chọn nào',
              subtitle: 'Tạo bình chọn để cả nhóm chốt lịch học nhanh chóng.',
            )
          else
            for (final poll in state.polls) ...[
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      poll.question,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tạo bởi ${poll.creatorName} · ${poll.totalVotes} phiếu${poll.isAnonymous ? ' · Ẩn danh' : ''}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    for (final opt in poll.options) ...[
                      InkWell(
                        onTap: () => ref
                            .read(groupManagementControllerProvider(
                                    conversationId)
                                .notifier)
                            .votePoll(poll.id, opt.id),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: opt.votedByMe
                                ? AppColors.bgWarm
                                : AppColors.bgSoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: opt.votedByMe
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                opt.votedByMe
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                size: 18,
                                color: opt.votedByMe
                                    ? AppColors.primary
                                    : AppColors.textHint,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(opt.text,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13)),
                              ),
                              Text(
                                poll.totalVotes == 0
                                    ? '0%'
                                    : '${((opt.votes / poll.totalVotes) * 100).round()}% (${opt.votes})',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

/// Màn hình 03.21 - Bảng thông tin ghim
class PinnedBoardScreen extends ConsumerStatefulWidget {
  final String conversationId;
  const PinnedBoardScreen({super.key, required this.conversationId});

  @override
  ConsumerState<PinnedBoardScreen> createState() => _PinnedBoardScreenState();
}

class _PinnedBoardScreenState extends ConsumerState<PinnedBoardScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final pinned = ref
        .watch(chatRoomControllerProvider(widget.conversationId))
        .pinnedMessages
        .where((m) => _filter == 'all' || m.pinCategory == _filter)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Bảng thông tin ghim')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              ('all', 'Tất cả'),
              ('decision', 'Quyết định'),
              ('document', 'Tài liệu'),
            ].map((e) {
              final active = _filter == e.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(e.$2),
                  selected: active,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: active ? Colors.white : AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _filter = e.$1),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          if (pinned.isEmpty)
            const EmptyStateView(
              icon: Icons.push_pin_outlined,
              title: 'Chưa có nội dung được ghim',
              subtitle: 'Nhấn giữ bất kỳ tin nhắn nào trong nhóm để ghim tại đây.',
            )
          else
            for (final m in pinned) ...[
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Chip(
                          label: Text(
                            m.pinCategory == 'document'
                                ? 'Tài liệu'
                                : 'Quyết định',
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Bỏ ghim',
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () => ref
                              .read(chatRoomControllerProvider(
                                      widget.conversationId)
                                  .notifier)
                              .togglePin(m.id),
                        ),
                      ],
                    ),
                    Text(m.content, style: const TextStyle(fontSize: 13)),
                    if (m.fileName != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Tệp: ${m.fileName}',
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text('Ghim bởi ${m.senderName}',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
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
