import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

/// Màn hình 08.15 - Menu điều hướng cá nhân (hỗ trợ VI/EN, Dark Mode, Hồ sơ 08.01, Xóa tài khoản 08.07 & Đăng xuất 09.06).
class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  void _confirmLogout(BuildContext context, WidgetRef ref, AppStrings l10n) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.isEnglish ? 'Log out of CapGo?' : 'Đăng xuất khỏi CapGo?'),
        content: Text(
          l10n.isEnglish
              ? 'Unsynced offline changes remain safely stored on this device.'
              : 'Dữ liệu offline chưa đồng bộ sẽ được giữ lại trên thiết bị.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(authControllerProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
            child: Text(
              l10n.logout,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  /// Bắt buộc theo Apple Guideline 5.1.1(v) & Google Play Data Safety (Slide Tuần 12)
  void _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
    AppStrings l10n,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          l10n.isEnglish
              ? 'Delete account & all data?'
              : 'Xóa tài khoản & dữ liệu?',
        ),
        content: Text(
          l10n.isEnglish
              ? 'This permanently deletes your account, study history, and finance data.'
              : 'Thao tác này sẽ xóa vĩnh viễn tài khoản và toàn bộ dữ liệu học tập, tài chính của bạn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final ok = await ref
                  .read(authControllerProvider.notifier)
                  .deleteAccount();
              if (ok && context.mounted) context.go('/login');
            },
            child: Text(
              l10n.isEnglish ? 'Delete permanently' : 'Xóa vĩnh viễn',
              style: const TextStyle(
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
    final l10n = AppStrings.fromLocale(prefs.locale);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.menuTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            onTap: () => context.push('/profile'),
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
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline,
                      color: AppColors.primary),
                  title: Text(l10n.viewProfile),
                  subtitle: Text(l10n.viewProfileSub),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/profile'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.badge_outlined, color: AppColors.primary),
                  title: Text(l10n.editProfileTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/profile/edit'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bookmark_border,
                      color: AppColors.primary),
                  title: Text(l10n.savedItemsTitle),
                  subtitle: Text(l10n.savedItemsSub),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/profile/saved'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.account_balance_wallet_outlined,
                      color: AppColors.primary),
                  title: Text(l10n.financeTitle),
                  subtitle: Text(l10n.financeSub),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/finance'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.groups_2_outlined,
                      color: AppColors.primary),
                  title: Text(l10n.communityTitle),
                  subtitle: Text(l10n.communitySub),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/community'),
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
                  title: Text(
                    l10n.darkModeTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l10n.darkModeSub),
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
                  leading: const Icon(Icons.palette_outlined,
                      color: AppColors.primary),
                  title: Text(l10n.appearanceLanguageTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/profile/settings?tab=1'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notifications_none_rounded,
                      color: AppColors.primary),
                  title: Text(l10n.notificationsRemindersTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/profile/settings?tab=0'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.shield_outlined,
                      color: AppColors.primary),
                  title: Text(l10n.privacySecurityTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/profile/privacy-security?tab=0'),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.sync_outlined, color: AppColors.primary),
                  title: Text(l10n.syncNowTitle),
                  subtitle: FutureBuilder<int>(
                    future: sl.isRegistered<SyncEngine>()
                        ? sl<SyncEngine>().getPendingCount()
                        : Future.value(0),
                    builder: (_, snap) => Text(
                      l10n.syncQueueSub(snap.data ?? 0),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  onTap: () async {
                    if (sl.isRegistered<SyncEngine>()) {
                      await sl<SyncEngine>().flushQueue();
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            l10n.isEnglish
                                ? 'Offline LWW queue checked & synced'
                                : 'Đã kiểm tra & đồng bộ hàng đợi Offline',
                          ),
                        ),
                      );
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bug_report_outlined,
                      color: AppColors.primary),
                  title: Text(l10n.testingStatesTitle),
                  subtitle: Text(l10n.testingStatesSub),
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
                  title: Text(l10n.logout),
                  onTap: () => _confirmLogout(context, ref, l10n),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.delete_forever, color: AppColors.danger),
                  title: Text(
                    l10n.deleteAccount,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => _confirmDeleteAccount(context, ref, l10n),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
