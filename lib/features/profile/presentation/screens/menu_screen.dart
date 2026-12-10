import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

/// Màn hình 08.15 - Menu điều hướng cá nhân (có Dark Mode, Xóa tài khoản 08.07 & Đăng xuất 09.06).
class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất khỏi CapGo?'),
        content: const Text(
          'Dữ liệu offline chưa đồng bộ sẽ được giữ lại trên thiết bị.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(authControllerProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
            child: const Text(
              'Đăng xuất',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  /// Bắt buộc theo Apple Guideline 5.1.1(v) & Google Play Data Safety (Slide Tuần 12)
  void _confirmDeleteAccount(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa tài khoản & dữ liệu?'),
        content: const Text(
          'Thao tác này sẽ xóa vĩnh viễn tài khoản và toàn bộ dữ liệu học tập, tài chính của bạn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final ok = await ref
                  .read(authControllerProvider.notifier)
                  .deleteAccount();
              if (ok && context.mounted) context.go('/login');
            },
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
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final prefs = ref.watch(themeControllerProvider);
    final isDark = prefs.themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Menu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.bgWarm,
                  child: Text(
                    (user?.fullName.isNotEmpty ?? false)
                        ? user!.fullName[0].toUpperCase()
                        : 'A',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'Nguyễn An',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${user?.studentId ?? 'SV240001'} · ${user?.className ?? 'CNTT 24A'}',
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
          ),
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Giao diện tối (Dark Mode)',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Tuỳ chỉnh giao diện (08.13)'),
                  value: isDark,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) {
                    ref.read(themeControllerProvider.notifier).setThemeMode(
                          v ? ThemeMode.dark : ThemeMode.light,
                        );
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.sync_outlined,
                      color: AppColors.primary),
                  title: const Text('Đồng bộ Offline ngay'),
                  subtitle: FutureBuilder<int>(
                    future: sl<SyncEngine>().getPendingCount(),
                    builder: (_, snap) => Text(
                      'Hàng đợi LWW: ${snap.data ?? 0} bản ghi chờ đồng bộ',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  onTap: () async {
                    await sl<SyncEngine>().flushQueue();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đã kiểm tra & đồng bộ hàng đợi Offline'),
                        ),
                      );
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.groups_2_outlined,
                      color: AppColors.primary),
                  title: const Text('Cộng đồng & Đời sống học đường (04.01)'),
                  subtitle:
                      const Text('CLB, Sự kiện QR, Bản đồ VKU, Phòng tự học'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/community'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.account_balance_wallet_outlined,
                      color: AppColors.primary),
                  title: const Text('Tài chính sinh viên & OCR (06.01)'),
                  subtitle: const Text(
                      'Thu chi, Quét hóa đơn VND, Ngân sách, Quỹ nhóm'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/finance'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bug_report_outlined,
                      color: AppColors.primary),
                  title: const Text('Bộ tình huống kiểm thử (09.00)'),
                  subtitle: const Text('Trạng thái lỗi, trống & xác nhận'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/testing-states'),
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
                  leading: const Icon(Icons.logout, color: AppColors.primary),
                  title: const Text('Đăng xuất'),
                  onTap: () => _confirmLogout(context, ref),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.delete_forever, color: AppColors.danger),
                  title: const Text(
                    'Xóa tài khoản & toàn bộ dữ liệu',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => _confirmDeleteAccount(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
