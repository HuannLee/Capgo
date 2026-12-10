import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/profile_entities.dart';
import '../../domain/services/password_validator.dart';
import '../controllers/profile_controller.dart';

/// Màn hình 08.06 - 08.09: Quyền riêng tư, Đổi mật khẩu, Xóa tài khoản & Danh sách chặn.
class PrivacySecurityScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const PrivacySecurityScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<PrivacySecurityScreen> createState() =>
      _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends ConsumerState<PrivacySecurityScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _curPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _changingPass = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _curPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitPasswordChange() async {
    setState(() => _changingPass = true);
    final err = await ref
        .read(profileControllerProvider.notifier)
        .changePassword(
          currentPassword: _curPassCtrl.text,
          newPassword: _newPassCtrl.text,
          confirmPassword: _confirmPassCtrl.text,
        );
    if (!mounted) return;
    setState(() => _changingPass = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    _curPassCtrl.clear();
    _newPassCtrl.clear();
    _confirmPassCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã đổi mật khẩu thành công!')),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa tài khoản & toàn bộ dữ liệu?'),
        content: const Text(
          'Hành động này sẽ gọi delete_my_account() để xóa vĩnh viễn tài khoản và toàn bộ dữ liệu khỏi hệ thống.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Xóa vĩnh viễn',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final deleted =
        await ref.read(authControllerProvider.notifier).deleteAccount();
    if (deleted && mounted) {
      context.go('/login');
    }
  }

  Future<void> _showBlockUserDialog() async {
    final nameCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chặn người dùng'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Tên hiển thị *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: userCtrl,
              decoration:
                  const InputDecoration(labelText: 'Username (tuỳ chọn)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              final err = await ref
                  .read(profileControllerProvider.notifier)
                  .blockUser(
                    blockedName: nameCtrl.text.trim(),
                    blockedUsername: userCtrl.text.trim(),
                  );
              if (!ctx.mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(ctx)
                    .showSnackBar(SnackBar(content: Text(err)));
                return;
              }
              Navigator.of(ctx).pop();
            },
            child: const Text(
              'Chặn',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    userCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppStrings.of(context);
    final bundle = ref.watch(profileControllerProvider).bundle;
    final privacy = bundle?.profile.privacySettings ?? const PrivacySettings();
    final blocked = bundle?.blockedUsers ?? const [];
    final strength = PasswordValidator.evaluate(_newPassCtrl.text);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.privacySecurityScreenTitle),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: l10n.isEnglish ? 'Privacy' : 'Riêng tư'),
            Tab(text: l10n.isEnglish ? 'Account' : 'Tài khoản'),
            Tab(text: l10n.isEnglish ? 'Blocked' : 'Chặn (${blocked.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Quyền riêng tư (08.06)
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Phạm vi hiển thị hồ sơ',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'everyone', label: Text('Mọi người')),
                  ButtonSegment(value: 'friends', label: Text('Bạn bè')),
                  ButtonSegment(value: 'only_me', label: Text('Chỉ mình tôi')),
                ],
                selected: {privacy.profileVisibility},
                onSelectionChanged: (s) => ref
                    .read(profileControllerProvider.notifier)
                    .updatePrivacy(
                      privacy.copyWith(profileVisibility: s.first),
                    ),
              ),
              const SizedBox(height: 16),
              PaperCard(
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Hiển thị Trường & Ngành học'),
                      value: privacy.showSchoolMajor,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updatePrivacy(privacy.copyWith(showSchoolMajor: v)),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Hiển thị Email sinh viên'),
                      value: privacy.showEmail,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updatePrivacy(privacy.copyWith(showEmail: v)),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Hiển thị trạng thái trực tuyến'),
                      value: privacy.showOnline,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updatePrivacy(privacy.copyWith(showOnline: v)),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Lọc tin nhắn từ người lạ'),
                      subtitle: const Text(
                        'Chuyển tin nhắn chưa kết bạn sang mục chờ',
                      ),
                      value: privacy.filterStrangerMessages,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updatePrivacy(
                            privacy.copyWith(filterStrangerMessages: v),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Tab 2: Đổi mật khẩu (08.08) + Xóa tài khoản (08.07)
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Đổi mật khẩu (08.08)',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _curPassCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Mật khẩu hiện tại',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _newPassCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Mật khẩu mới',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _confirmPassCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Xác nhận mật khẩu mới',
                      ),
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: strength.metCount / 4.0,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(6),
                      backgroundColor: isDark
                          ? AppColors.darkSurfaceElevated
                          : AppColors.bgSoft,
                      valueColor: AlwaysStoppedAnimation(
                        strength.isStrong
                            ? AppColors.success
                            : AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _CriteriaRow(
                      met: strength.hasMinLength,
                      label: 'Ít nhất 8 ký tự',
                    ),
                    _CriteriaRow(
                      met: strength.hasUppercase,
                      label: 'Có ít nhất 1 chữ in hoa (A-Z)',
                    ),
                    _CriteriaRow(
                      met: strength.hasDigit,
                      label: 'Có ít nhất 1 chữ số (0-9)',
                    ),
                    _CriteriaRow(
                      met: strength.hasSpecialChar,
                      label: 'Có ít nhất 1 ký tự đặc biệt (!@#\$...)',
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _changingPass ? null : _submitPasswordChange,
                      child: Text(
                        _changingPass ? 'Đang cập nhật...' : 'Đổi mật khẩu',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PaperCard(
                backgroundColor:
                    AppColors.danger.withValues(alpha: isDark ? 0.18 : 0.08),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Vùng nguy hiểm — Xóa tài khoản (08.07)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.danger,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tuân thủ quy chuẩn App Store Guideline 5.1.1(v) & Google Play Data Safety: xóa vĩnh viễn hồ sơ, dữ liệu học tập và tài chính.',
                      style: TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                      ),
                      onPressed: _confirmDeleteAccount,
                      icon: const Icon(Icons.delete_forever_outlined),
                      label: const Text('Xóa tài khoản & toàn bộ dữ liệu'),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Tab 3: Danh sách chặn (08.09)
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: OutlinedButton.icon(
                  onPressed: _showBlockUserDialog,
                  icon: const Icon(Icons.person_off_outlined),
                  label: const Text('Thêm người dùng vào danh sách chặn'),
                ),
              ),
              Expanded(
                child: blocked.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.verified_user_outlined,
                        title: 'Danh sách chặn đang trống',
                        subtitle:
                            'Bạn chưa chặn người dùng nào trong cộng đồng CapGo.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: blocked.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final b = blocked[i];
                          return PaperCard(
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: isDark
                                    ? AppColors.darkSurfaceElevated
                                    : AppColors.bgWarm,
                                child: const Icon(
                                  Icons.block,
                                  color: AppColors.danger,
                                ),
                              ),
                              title: Text(
                                b.blockedName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                b.blockedUsername.isNotEmpty
                                    ? '@${b.blockedUsername}'
                                    : 'Đã chặn nhắn tin & xem bài',
                              ),
                              trailing: TextButton(
                                onPressed: () => ref
                                    .read(profileControllerProvider.notifier)
                                    .unblockUser(b.id),
                                child: const Text('Bỏ chặn'),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CriteriaRow extends StatelessWidget {
  final bool met;
  final String label;

  const _CriteriaRow({required this.met, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(
            met ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: met ? AppColors.success : AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: met ? AppColors.success : AppColors.textSecondary,
              fontWeight: met ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
