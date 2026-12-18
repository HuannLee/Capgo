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

/// Menu điều hướng cá nhân theo bố cục Bento & thẻ cài đặt rời (Paper & Coffee / Espresso Night).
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
    final logoutBg =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFEADBC8);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final user = ref.watch(authControllerProvider).user;
    final profileAvatar =
        ref.watch(profileControllerProvider).bundle?.profile.avatarUrl;
    final prefs = ref.watch(themeControllerProvider);
    final isDarkPref = prefs.themeMode == ThemeMode.dark;
    final l10n = AppStrings.fromLocale(prefs.locale);
    final isEn = l10n.isEnglish;

    final studentId = user?.studentId.trim().isNotEmpty == true
        ? user!.studentId.trim()
        : 'SV240001';
    final className = user?.className.trim().isNotEmpty == true
        ? user!.className.trim()
        : 'CNTT 24A';

    final shortcutItems = <_BentoItemData>[
      _BentoItemData(
        icon: Icons.people_outline_rounded,
        title: isEn ? 'Friends' : 'Bạn bè',
        subtitle: isEn ? 'Connect with peers' : 'Kết nối bạn học',
        onTap: () => context.push('/chat/friends'),
      ),
      _BentoItemData(
        icon: Icons.groups_2_outlined,
        title: l10n.communityTitle,
        subtitle: isEn ? 'Explore study groups' : 'Khám phá nhóm học',
        onTap: () => context.push('/community'),
      ),
      _BentoItemData(
        icon: Icons.chat_outlined,
        title: isEn ? 'Group chat' : 'Nhóm chat',
        subtitle: isEn ? 'Chat with your team' : 'Trò chuyện cùng nhóm',
        onTap: () => context.go('/chat'),
      ),
      _BentoItemData(
        icon: Icons.event_available_outlined,
        title: isEn ? 'Events' : 'Sự kiện',
        subtitle: isEn ? 'Workshops & clubs' : 'Workshop & câu lạc bộ',
        onTap: () => context.push('/community/events'),
      ),
    ];

    final studyUtilityItems = <_BentoItemData>[
      _BentoItemData(
        icon: Icons.calendar_today_outlined,
        title: isEn ? 'Study & Schedule' : 'Lịch & Học tập',
        subtitle: isEn ? 'Timetable, GPA, tasks' : 'Lịch học, deadline, GPA',
        onTap: () => context.go('/utilities'),
      ),
      _BentoItemData(
        icon: Icons.account_balance_wallet_outlined,
        title: l10n.financeTitle,
        subtitle: isEn ? 'Personal budget' : 'Ngân sách cá nhân',
        onTap: () => context.push('/finance'),
      ),
      _BentoItemData(
        icon: Icons.bookmark_border_rounded,
        title: l10n.savedItemsTitle,
        subtitle: isEn ? 'Bookmarked posts' : 'Bài viết & mục đã lưu',
        onTap: () => context.push('/profile/saved'),
      ),
      _BentoItemData(
        icon: Icons.search_rounded,
        title: isEn ? 'Lost & Found' : 'Đồ thất lạc',
        subtitle: isEn ? 'Search & report items' : 'Tìm và đăng tin',
        onTap: () => context.push('/community/lost-found'),
      ),
      _BentoItemData(
        icon: Icons.sports_esports_outlined,
        title: isEn ? 'Games' : 'Giải trí',
        subtitle: isEn ? 'Games & leaderboard' : 'Game & bảng xếp hạng',
        onTap: () => context.go('/games'),
      ),
      _BentoItemData(
        icon: Icons.badge_outlined,
        title: isEn ? 'Edit profile' : 'Sửa hồ sơ',
        subtitle: isEn ? 'Update student info' : 'Cập nhật thông tin',
        onTap: () => context.push('/profile/edit'),
      ),
    ];

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 62,
        titleSpacing: 18,
        title: Text(
          l10n.menuTitle,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: textPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Tooltip(
              message: isEn ? 'Search' : 'Tìm kiếm',
              child: Material(
                color: softFill,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.push('/feed/search'),
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          // Thẻ hồ sơ sinh viên nổi bật
          _SurfaceCard(
            surface: surface,
            borderColor: borderColor,
            isDark: isDark,
            radius: 22,
            onTap: () => context.push('/profile'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  UserAvatar(
                    avatarUrl: profileAvatar ?? user?.avatarUrl,
                    fallbackName: user?.fullName ?? 'Nguyễn An',
                    radius: 30,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? 'Nguyễn An',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$studentId · ${isEn ? 'View profile' : 'Xem trang cá nhân'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: secondaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                isEn
                                    ? '$className · CapGo Student Profile'
                                    : '$className · Hồ sơ sinh viên CapGo',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: primary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),
          _SectionHeading(
            title: isEn ? 'Your shortcuts' : 'Lối tắt của bạn',
            color: textPrimary,
          ),
          const SizedBox(height: 12),
          _BentoGrid(
            items: shortcutItems,
            surface: surface,
            softFill: softFill,
            borderColor: borderColor,
            primary: primary,
            textPrimary: textPrimary,
            secondaryText: secondaryText,
            isDark: isDark,
          ),

          const SizedBox(height: 22),
          _SectionHeading(
            title: isEn ? 'Study & utilities' : 'Học tập & tiện ích',
            color: textPrimary,
          ),
          const SizedBox(height: 12),
          _BentoGrid(
            items: studyUtilityItems,
            surface: surface,
            softFill: softFill,
            borderColor: borderColor,
            primary: primary,
            textPrimary: textPrimary,
            secondaryText: secondaryText,
            isDark: isDark,
          ),

          const SizedBox(height: 22),
          _SectionHeading(
            title: isEn ? 'Settings & support' : 'Cài đặt & hỗ trợ',
            color: textPrimary,
          ),
          const SizedBox(height: 12),

          // Danh sách thẻ cài đặt tách rời giống thiết kế mẫu
          _SettingCardTile(
            icon: Icons.verified_user_outlined,
            title: l10n.privacySecurityTitle,
            subtitle: isEn
                ? 'Password, sessions, privacy controls'
                : 'Mật khẩu, phiên đăng nhập, quyền riêng tư',
            surface: surface,
            softFill: softFill,
            borderColor: borderColor,
            iconColor: primary,
            textPrimary: textPrimary,
            secondaryText: secondaryText,
            isDark: isDark,
            onTap: () => context.push('/profile/privacy-security?tab=0'),
          ),
          const SizedBox(height: 10),
          _SettingCardTile(
            icon: Icons.settings_outlined,
            title: l10n.appearanceLanguageTitle,
            subtitle: isEn
                ? 'Theme, display language & preferences'
                : 'Giao diện, ngôn ngữ hiển thị',
            surface: surface,
            softFill: softFill,
            borderColor: borderColor,
            iconColor: primary,
            textPrimary: textPrimary,
            secondaryText: secondaryText,
            isDark: isDark,
            onTap: () => context.push('/profile/settings?tab=1'),
          ),
          const SizedBox(height: 10),
          _SettingCardTile(
            icon: Icons.notifications_none_rounded,
            title: l10n.notificationsRemindersTitle,
            subtitle: isEn
                ? 'Class schedules, deadlines & alerts'
                : 'Lịch học, deadline và nhắc nhở',
            surface: surface,
            softFill: softFill,
            borderColor: borderColor,
            iconColor: primary,
            textPrimary: textPrimary,
            secondaryText: secondaryText,
            isDark: isDark,
            onTap: () => context.push('/profile/settings?tab=0'),
          ),
          const SizedBox(height: 10),

          // Thẻ công tắc Dark Mode nhanh
          _SurfaceCard(
            surface: surface,
            borderColor: borderColor,
            isDark: isDark,
            radius: 20,
            onTap: () {
              ref.read(themeControllerProvider.notifier).setThemeMode(
                    isDarkPref ? ThemeMode.light : ThemeMode.dark,
                  );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: softFill,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      isDarkPref
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                      size: 21,
                      color: primary,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.darkModeTitle,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.darkModeSub,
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
                  Switch(
                    value: isDarkPref,
                    activeThumbColor:
                        isDark ? AppColors.darkBgMain : AppColors.bgWhite,
                    activeTrackColor: primary,
                    onChanged: (v) {
                      ref.read(themeControllerProvider.notifier).setThemeMode(
                            v ? ThemeMode.dark : ThemeMode.light,
                          );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Thẻ đồng bộ dữ liệu offline
          FutureBuilder<int>(
            future: sl.isRegistered<SyncEngine>()
                ? sl<SyncEngine>().getPendingCount()
                : Future.value(0),
            builder: (_, snap) => _SettingCardTile(
              icon: Icons.sync_rounded,
              title: l10n.syncNowTitle,
              subtitle: l10n.syncQueueSub(snap.data ?? 0),
              surface: surface,
              softFill: softFill,
              borderColor: borderColor,
              iconColor: primary,
              textPrimary: textPrimary,
              secondaryText: secondaryText,
              isDark: isDark,
              onTap: () async {
                if (sl.isRegistered<SyncEngine>()) {
                  await sl<SyncEngine>().flushQueue();
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isEn
                            ? 'Offline LWW queue checked & synced'
                            : 'Đã kiểm tra & đồng bộ hàng đợi Offline',
                      ),
                    ),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 10),
          _SettingCardTile(
            icon: Icons.help_outline_rounded,
            title: l10n.testingStatesTitle,
            subtitle: l10n.testingStatesSub,
            surface: surface,
            softFill: softFill,
            borderColor: borderColor,
            iconColor: primary,
            textPrimary: textPrimary,
            secondaryText: secondaryText,
            isDark: isDark,
            onTap: () => context.push('/testing-states'),
          ),

          const SizedBox(height: 20),

          // Nút Đăng xuất nền kem ấm theo thiết kế mẫu
          Material(
            color: logoutBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: isDark
                  ? BorderSide(color: borderColor)
                  : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _confirmLogout(context, ref, l10n),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 20, color: primary),
                    const SizedBox(width: 10),
                    Text(
                      l10n.logout,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Nút Xóa tài khoản tinh gọn (giữ đúng chuẩn Apple/Google Data Safety)
          Center(
            child: TextButton.icon(
              onPressed: () => _confirmDeleteAccount(context, ref, l10n),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.danger,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.delete_forever_outlined, size: 18),
              label: Text(
                l10n.deleteAccount,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final Color color;

  const _SectionHeading({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
          color: color,
        ),
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  final Color surface;
  final Color borderColor;
  final bool isDark;
  final double radius;
  final VoidCallback? onTap;
  final Widget child;

  const _SurfaceCard({
    required this.surface,
    required this.borderColor,
    required this.isDark,
    required this.radius,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(onTap: onTap, child: child)
            : child,
      ),
    );
  }
}

class _BentoItemData {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _BentoItemData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}

class _BentoGrid extends StatelessWidget {
  final List<_BentoItemData> items;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color textPrimary;
  final Color secondaryText;
  final bool isDark;

  const _BentoGrid({
    required this.items,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.textPrimary,
    required this.secondaryText,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final first = items[i];
      final second = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _BentoCard(
                  data: first,
                  surface: surface,
                  softFill: softFill,
                  borderColor: borderColor,
                  primary: primary,
                  textPrimary: textPrimary,
                  secondaryText: secondaryText,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: second != null
                    ? _BentoCard(
                        data: second,
                        surface: surface,
                        softFill: softFill,
                        borderColor: borderColor,
                        primary: primary,
                        textPrimary: textPrimary,
                        secondaryText: secondaryText,
                        isDark: isDark,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < items.length) {
        rows.add(const SizedBox(height: 11));
      }
    }

    return Column(children: rows);
  }
}

class _BentoCard extends StatelessWidget {
  final _BentoItemData data;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color textPrimary;
  final Color secondaryText;
  final bool isDark;

  const _BentoCard({
    required this.data,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.textPrimary,
    required this.secondaryText,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      surface: surface,
      borderColor: borderColor,
      isDark: isDark,
      radius: 20,
      onTap: data.onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 13, 13, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(data.icon, size: 20, color: primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    data.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Text(
              data.subtitle,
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
    );
  }
}

class _SettingCardTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color iconColor;
  final Color textPrimary;
  final Color secondaryText;
  final bool isDark;
  final VoidCallback onTap;

  const _SettingCardTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.iconColor,
    required this.textPrimary,
    required this.secondaryText,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      surface: surface,
      borderColor: borderColor,
      isDark: isDark,
      radius: 20,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: softFill,
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 21, color: iconColor),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}