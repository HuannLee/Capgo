import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/profile_entities.dart';
import '../../domain/services/password_validator.dart';
import '../controllers/profile_controller.dart';

/// Quyền riêng tư, Đổi mật khẩu, Xóa tài khoản & Danh sách chặn.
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        title: Text(
          'Xóa tài khoản & toàn bộ dữ liệu?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        content: Text(
          'Hành động này sẽ gọi delete_my_account() để xóa vĩnh viễn tài khoản và toàn bộ dữ liệu khỏi hệ thống.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: secondaryText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: TextButton.styleFrom(foregroundColor: secondaryText),
            child: const Text(
              'Hủy',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.bgWhite,
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Xóa vĩnh viễn',
              style: TextStyle(fontWeight: FontWeight.w700),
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
    await showDialog<void>(
      context: context,
      builder: (_) => const _BlockUserDialog(),
    );
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    required Color fillColor,
    required Color borderColor,
    required Color primary,
    required Color secondaryText,
  }) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: TextStyle(fontSize: 13, color: secondaryText),
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 1.5),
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
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final successColor = isDark ? const Color(0xFFAEC493) : AppColors.success;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final l10n = AppStrings.of(context);
    final bundle = ref.watch(profileControllerProvider).bundle;
    final privacy = bundle?.profile.privacySettings ?? const PrivacySettings();
    final blocked = bundle?.blockedUsers ?? const [];
    final strength = PasswordValidator.evaluate(_newPassCtrl.text);

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n.privacySecurityScreenTitle,
          style: TextStyle(
            fontSize: 19,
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
              controller: _tabController,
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
                Tab(text: l10n.isEnglish ? 'Privacy' : 'Riêng tư'),
                Tab(text: l10n.isEnglish ? 'Account' : 'Tài khoản'),
                Tab(
                  text: l10n.isEnglish ? 'Blocked' : 'Chặn (${blocked.length})',
                ),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Quyền riêng tư
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'Phạm vi hiển thị hồ sơ',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ),
              _VisibilitySegmentedBar(
                currentValue: privacy.profileVisibility,
                trackColor: softFill,
                activeColor: surface,
                borderColor: borderColor,
                activeText: textPrimary,
                inactiveText: secondaryText,
                isDark: isDark,
                onSelect: (val) => ref
                    .read(profileControllerProvider.notifier)
                    .updatePrivacy(privacy.copyWith(profileVisibility: val)),
              ),
              const SizedBox(height: 16),
              Material(
                color: surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      title: Text(
                        'Hiển thị Trường & Ngành học',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      value: privacy.showSchoolMajor,
                      activeThumbColor: primary,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updatePrivacy(privacy.copyWith(showSchoolMajor: v)),
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 14,
                      endIndent: 14,
                      color: dividerColor,
                    ),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      title: Text(
                        'Hiển thị Email sinh viên',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      value: privacy.showEmail,
                      activeThumbColor: primary,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updatePrivacy(privacy.copyWith(showEmail: v)),
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 14,
                      endIndent: 14,
                      color: dividerColor,
                    ),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      title: Text(
                        'Hiển thị trạng thái trực tuyến',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      value: privacy.showOnline,
                      activeThumbColor: primary,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updatePrivacy(privacy.copyWith(showOnline: v)),
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 14,
                      endIndent: 14,
                      color: dividerColor,
                    ),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      title: Text(
                        'Lọc tin nhắn từ người lạ',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Chuyển tin nhắn chưa kết bạn sang mục chờ',
                        style: TextStyle(fontSize: 12, color: secondaryText),
                      ),
                      value: privacy.filterStrangerMessages,
                      activeThumbColor: primary,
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

          // Tab 2: Đổi mật khẩu + Xóa tài khoản
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Đổi mật khẩu',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _curPassCtrl,
                      obscureText: true,
                      style: TextStyle(fontSize: 14, color: textPrimary),
                      decoration: _fieldDecoration(
                        labelText: 'Mật khẩu hiện tại',
                        fillColor: softFill,
                        borderColor: borderColor,
                        primary: primary,
                        secondaryText: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _newPassCtrl,
                      obscureText: true,
                      style: TextStyle(fontSize: 14, color: textPrimary),
                      decoration: _fieldDecoration(
                        labelText: 'Mật khẩu mới',
                        fillColor: softFill,
                        borderColor: borderColor,
                        primary: primary,
                        secondaryText: secondaryText,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _confirmPassCtrl,
                      obscureText: true,
                      style: TextStyle(fontSize: 14, color: textPrimary),
                      decoration: _fieldDecoration(
                        labelText: 'Xác nhận mật khẩu mới',
                        fillColor: softFill,
                        borderColor: borderColor,
                        primary: primary,
                        secondaryText: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    LinearProgressIndicator(
                      value: strength.metCount / 4.0,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(999),
                      backgroundColor: softFill,
                      valueColor: AlwaysStoppedAnimation(
                        strength.isStrong ? successColor : primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _CriteriaRow(
                      met: strength.hasMinLength,
                      label: 'Ít nhất 8 ký tự',
                      metColor: successColor,
                      unmetColor: secondaryText,
                    ),
                    _CriteriaRow(
                      met: strength.hasUppercase,
                      label: 'Có ít nhất 1 chữ in hoa (A-Z)',
                      metColor: successColor,
                      unmetColor: secondaryText,
                    ),
                    _CriteriaRow(
                      met: strength.hasDigit,
                      label: 'Có ít nhất 1 chữ số (0-9)',
                      metColor: successColor,
                      unmetColor: secondaryText,
                    ),
                    _CriteriaRow(
                      met: strength.hasSpecialChar,
                      label: 'Có ít nhất 1 ký tự đặc biệt (!@#\$...)',
                      metColor: successColor,
                      unmetColor: secondaryText,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _changingPass ? null : _submitPasswordChange,
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: primaryOnFill,
                          minimumSize: const Size(double.infinity, 46),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          _changingPass ? 'Đang cập nhật...' : 'Đổi mật khẩu',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color:
                      AppColors.danger.withValues(alpha: isDark ? 0.16 : 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Vùng nguy hiểm — Xóa tài khoản',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.danger,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tuân thủ quy chuẩn App Store Guideline 5.1.1(v) & Google Play Data Safety: xóa vĩnh viễn hồ sơ, dữ liệu học tập và tài chính.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.danger),
                          minimumSize: const Size(double.infinity, 44),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _confirmDeleteAccount,
                        icon: const Icon(Icons.delete_forever_outlined, size: 19),
                        label: const Text(
                          'Xóa tài khoản & toàn bộ dữ liệu',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Tab 3: Danh sách chặn
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _showBlockUserDialog,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(color: borderColor),
                      backgroundColor: surface,
                      minimumSize: const Size(double.infinity, 44),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.person_off_outlined, size: 18),
                    label: const Text(
                      'Thêm người dùng vào danh sách chặn',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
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
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: blocked.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          thickness: 1,
                          indent: 68,
                          endIndent: 16,
                          color: dividerColor,
                        ),
                        itemBuilder: (_, i) {
                          final b = blocked[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.danger.withValues(
                                      alpha: isDark ? 0.2 : 0.12,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.block_rounded,
                                    size: 20,
                                    color: AppColors.danger,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        b.blockedName,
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
                                        b.blockedUsername.isNotEmpty
                                            ? '@${b.blockedUsername}'
                                            : 'Đã chặn nhắn tin & xem bài',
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
                                TextButton(
                                  onPressed: () => ref
                                      .read(profileControllerProvider.notifier)
                                      .unblockUser(b.id),
                                  style: TextButton.styleFrom(
                                    foregroundColor: primary,
                                  ),
                                  child: const Text(
                                    'Bỏ chặn',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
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

class _BlockUserDialog extends ConsumerStatefulWidget {
  const _BlockUserDialog();

  @override
  ConsumerState<_BlockUserDialog> createState() => _BlockUserDialogState();
}

class _BlockUserDialogState extends ConsumerState<_BlockUserDialog> {
  final _nameCtrl = TextEditingController();
  final _userCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _userCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return AlertDialog(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor),
      ),
      title: Text(
        'Chặn người dùng',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: const InputDecoration(labelText: 'Tên hiển thị *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _userCtrl,
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: const InputDecoration(
                labelText: 'Username (tuỳ chọn)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: secondaryText),
          child: const Text(
            'Hủy',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        FilledButton(
          onPressed: () async {
            final err =
                await ref.read(profileControllerProvider.notifier).blockUser(
                      blockedName: _nameCtrl.text.trim(),
                      blockedUsername: _userCtrl.text.trim(),
                    );
            if (!context.mounted) return;
            if (err != null) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(err)));
              return;
            }
            Navigator.of(context).pop();
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.bgWhite,
            shape: const StadiumBorder(),
          ),
          child: const Text(
            'Chặn',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _VisibilitySegmentedBar extends StatelessWidget {
  final String currentValue;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<String> onSelect;

  const _VisibilitySegmentedBar({
    required this.currentValue,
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
      ('everyone', 'Mọi người'),
      ('friends', 'Bạn bè'),
      ('only_me', 'Chỉ mình tôi'),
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
          final active = currentValue == entry.$1;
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

class _CriteriaRow extends StatelessWidget {
  final bool met;
  final String label;
  final Color metColor;
  final Color unmetColor;

  const _CriteriaRow({
    required this.met,
    required this.label,
    required this.metColor,
    required this.unmetColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 16,
            color: met ? metColor : unmetColor,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: met ? metColor : unmetColor,
                fontWeight: met ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}