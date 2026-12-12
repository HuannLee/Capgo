import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/profile_controller.dart';

/// Menu điều hướng cá nhân (hỗ trợ VI/EN, Dark Mode, Hồ sơ, Xóa tài khoản & Đăng xuất).
class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  void _confirmLogout(BuildContext context, WidgetRef ref, AppStrings l10n) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        title: Text(
          l10n.isEnglish ? 'Log out of CapGo?' : 'Đăng xuất khỏi CapGo?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        content: Text(
          l10n.isEnglish
              ? 'Unsynced offline changes remain safely stored on this device.'
              : 'Dữ liệu offline chưa đồng bộ sẽ được giữ lại trên thiết bị.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: secondaryText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: TextButton.styleFrom(foregroundColor: secondaryText),
            child: Text(
              l10n.cancel,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(authControllerProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.bgWhite,
              shape: const StadiumBorder(),
            ),
            child: Text(
              l10n.logout,
              style: const TextStyle(fontWeight: FontWeight.w700),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        title: Text(
          l10n.isEnglish
              ? 'Delete account & all data?'
              : 'Xóa tài khoản & dữ liệu?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        content: Text(
          l10n.isEnglish
              ? 'This permanently deletes your account, study history, and finance data.'
              : 'Thao tác này sẽ xóa vĩnh viễn tài khoản và toàn bộ dữ liệu học tập, tài chính của bạn.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: secondaryText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: TextButton.styleFrom(foregroundColor: secondaryText),
            child: Text(
              l10n.cancel,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final ok = await ref
                  .read(authControllerProvider.notifier)
                  .deleteAccount();
              if (ok && context.mounted) context.go('/login');
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.bgWhite,
              shape: const StadiumBorder(),
            ),
            child: Text(
              l10n.isEnglish ? 'Delete permanently' : 'Xóa vĩnh viễn',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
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
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final user = ref.watch(authControllerProvider).user;
    final profileAvatar =
        ref.watch(profileControllerProvider).bundle?.profile.avatarUrl;
    final prefs = ref.watch(themeControllerProvider);
    final isDarkPref = prefs.themeMode == ThemeMode.dark;
    final l10n = AppStrings.fromLocale(prefs.locale);

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 16,
        title: Text(
          l10n.menuTitle,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          // Profile Summary Card
          Material(
            color: surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: borderColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push('/profile'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    UserAvatar(
                      avatarUrl: profileAvatar ?? user?.avatarUrl,
                      fallbackName: user?.fullName ?? 'Nguyễn An',
                      radius: 26,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? 'Nguyễn An',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${user?.studentId ?? 'SV240001'} · ${user?.className ?? 'CNTT 24A'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: softFill,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),
          _SectionLabel(
            text: l10n.isEnglish
                ? 'PERSONAL & UTILITIES'
                : 'CÁ NHÂN & TIỆN ÍCH',
            color: secondaryText,
          ),
          const SizedBox(height: 8),

          // Personal & Utilities Group
          _MenuGroupCard(
            surface: surface,
            borderColor: borderColor,
            children: [
              _MenuNavTile(
                icon: Icons.person_outline_rounded,
                title: l10n.viewProfile,
                subtitle: l10n.viewProfileSub,
                iconBg: softFill,
                iconColor: primary,
                textPrimary: textPrimary,
                secondaryText: secondaryText,
                onTap: () => context.push('/profile'),
              ),
              _MenuDivider(color: dividerColor),
              _MenuNavTile(
                icon: Icons.badge_outlined,
                title: l10n.editProfileTitle,
                iconBg: softFill,
                iconColor: primary,
                textPrimary: textPrimary,
                secondaryText: secondaryText,
                onTap: () => context.push('/profile/edit'),
              ),
              _MenuDivider(color: dividerColor),
              _MenuNavTile(
                icon: Icons.bookmark_border_rounded,
                title: l10n.savedItemsTitle,
                subtitle: l10n.savedItemsSub,
                iconBg: softFill,
                iconColor: primary,
                textPrimary: textPrimary,
                secondaryText: secondaryText,
                onTap: () => context.push('/profile/saved'),
              ),
              _MenuDivider(color: dividerColor),
              _MenuNavTile(
                icon: Icons.account_balance_wallet_outlined,
                title: l10n.financeTitle,
                subtitle: l10n.financeSub,
                iconBg: softFill,
                iconColor: primary,
                textPrimary: textPrimary,
                secondaryText: secondaryText,
                onTap: () => context.push('/finance'),
              ),
              _MenuDivider(color: dividerColor),
              _MenuNavTile(
                icon: Icons.groups_2_outlined,
                title: l10n.communityTitle,
                subtitle: l10n.communitySub,
                iconBg: softFill,
                iconColor: primary,
                textPrimary: textPrimary,
                secondaryText: secondaryText,
                onTap: () => context.push('/community'),
              ),
            ],
          ),

          const SizedBox(height: 18),
          _SectionLabel(
            text: l10n.isEnglish ? 'SETTINGS & SYSTEM' : 'CÀI ĐẶT & HỆ THỐNG',
            color: secondaryText,
          ),
          const SizedBox(height: 8),

          // Settings & System Group
          _MenuGroupCard(
            surface: surface,
            borderColor: borderColor,
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                secondary: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isDarkPref
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                    size: 19,
                    color: primary,
                  ),
                ),
                title: Text(
                  l10n.darkModeTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                subtitle: Text(
                  l10n.darkModeSub,
                  style: TextStyle(fontSize: 12, color: secondaryText),
                ),
                value: isDarkPref,
                activeThumbColor: primary,
                onChanged: (v) {
                  ref.read(themeControllerProvider.notifier).setThemeMode(
                        v ? ThemeMode.dark : ThemeMode.light,
                      );
                },
              ),
              _MenuDivider(color: dividerColor),
              _MenuNavTile(
                icon: Icons.palette_outlined,
                title: l10n.appearanceLanguageTitle,
                iconBg: softFill,
                iconColor: primary,
                textPrimary: textPrimary,
                secondaryText: secondaryText,
                onTap: () => context.push('/profile/settings?tab=1'),
              ),
              _MenuDivider(color: dividerColor),
              _MenuNavTile(
                icon: Icons.notifications_none_rounded,
                title: l10n.notificationsRemindersTitle,
                iconBg: softFill,
                iconColor: primary,
                textPrimary: textPrimary,
                secondaryText: secondaryText,
                onTap: () => context.push('/profile/settings?tab=0'),
              ),
              _MenuDivider(color: dividerColor),
              _MenuNavTile(
                icon: Icons.shield_outlined,
                title: l10n.privacySecurityTitle,
                iconBg: softFill,
                iconColor: primary,
                textPrimary: textPrimary,
                secondaryText: secondaryText,
                onTap: () => context.push('/profile/privacy-security?tab=0'),
              ),
              _MenuDivider(color: dividerColor),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(Icons.sync_outlined, size: 19, color: primary),
                ),
                title: Text(
                  l10n.syncNowTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                subtitle: FutureBuilder<int>(
                  future: sl.isRegistered<SyncEngine>()
                      ? sl<SyncEngine>().getPendingCount()
                      : Future.value(0),
                  builder: (_, snap) => Text(
                    l10n.syncQueueSub(snap.data ?? 0),
                    style: TextStyle(fontSize: 12, color: secondaryText),
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: secondaryText,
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
              _MenuDivider(color: dividerColor),
              _MenuNavTile(
                icon: Icons.bug_report_outlined,
                title: l10n.testingStatesTitle,
                subtitle: l10n.testingStatesSub,
                iconBg: softFill,
                iconColor: primary,
                textPrimary: textPrimary,
                secondaryText: secondaryText,
                onTap: () => context.push('/testing-states'),
              ),
            ],
          ),

          const SizedBox(height: 18),
          _SectionLabel(
            text: l10n.isEnglish ? 'ACCOUNT' : 'TÀI KHOẢN',
            color: secondaryText,
          ),
          const SizedBox(height: 8),

          // Account Actions Group
          _MenuGroupCard(
            surface: surface,
            borderColor: borderColor,
            children: [
              _MenuNavTile(
                icon: Icons.logout_rounded,
                title: l10n.logout,
                iconBg: softFill,
                iconColor: primary,
                textPrimary: textPrimary,
                secondaryText: secondaryText,
                showChevron: false,
                onTap: () => _confirmLogout(context, ref, l10n),
              ),
              _MenuDivider(color: dividerColor),
              _MenuNavTile(
                icon: Icons.delete_forever_outlined,
                title: l10n.deleteAccount,
                iconBg: AppColors.danger.withValues(alpha: isDark ? 0.2 : 0.12),
                iconColor: AppColors.danger,
                textPrimary: AppColors.danger,
                secondaryText: secondaryText,
                showChevron: false,
                isBoldTitle: true,
                onTap: () => _confirmDeleteAccount(context, ref, l10n),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _SectionLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: color,
        ),
      ),
    );
  }
}

class _MenuGroupCard extends StatelessWidget {
  final Color surface;
  final Color borderColor;
  final List<Widget> children;

  const _MenuGroupCard({
    required this.surface,
    required this.borderColor,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  final Color color;

  const _MenuDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 64,
      endIndent: 14,
      color: color,
    );
  }
}

class _MenuNavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color iconBg;
  final Color iconColor;
  final Color textPrimary;
  final Color secondaryText;
  final bool showChevron;
  final bool isBoldTitle;
  final VoidCallback onTap;

  const _MenuNavTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.iconBg,
    required this.iconColor,
    required this.textPrimary,
    required this.secondaryText,
    this.showChevron = true,
    this.isBoldTitle = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 19, color: iconColor),
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isBoldTitle ? FontWeight.w700 : FontWeight.w600,
          color: textPrimary,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: secondaryText),
            )
          : null,
      trailing: showChevron
          ? Icon(Icons.chevron_right_rounded, size: 20, color: secondaryText)
          : null,
      onTap: onTap,
    );
  }
}