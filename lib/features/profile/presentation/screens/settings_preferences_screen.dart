import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../domain/entities/profile_entities.dart';
import '../controllers/profile_controller.dart';

/// Thông báo đẩy, Lịch nhắc học tập, Giao diện (Dark Mode + Cỡ chữ) & Ngôn ngữ (VI/EN).
class SettingsPreferencesScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const SettingsPreferencesScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<SettingsPreferencesScreen> createState() =>
      _SettingsPreferencesScreenState();
}

class _SettingsPreferencesScreenState
    extends ConsumerState<SettingsPreferencesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final prefs = ref.watch(themeControllerProvider);
    final l10n = AppStrings.fromLocale(prefs.locale);
    final bundle = ref.watch(profileControllerProvider).bundle;
    final notifs =
        bundle?.profile.notificationSettings ?? const NotificationSettings();

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n.settingsTitle,
          style: TextStyle(
            fontSize: 20,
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
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
              tabs: [
                Tab(text: l10n.notificationsTab),
                Tab(text: l10n.appearanceTab),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Thông báo & Lịch nhắc học tập
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'Thông báo đẩy',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ),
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
                        vertical: 3,
                      ),
                      title: Text(
                        'Bật thông báo đẩy',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      value: notifs.pushEnabled,
                      activeThumbColor: primary,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(notifs.copyWith(pushEnabled: v)),
                    ),
                    _SettingsDivider(color: dividerColor),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 3,
                      ),
                      title: Text(
                        'Tin nhắn mới',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      value: notifs.messages,
                      activeThumbColor: primary,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(notifs.copyWith(messages: v)),
                    ),
                    _SettingsDivider(color: dividerColor),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 3,
                      ),
                      title: Text(
                        'Lời mời kết bạn',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      value: notifs.friendRequests,
                      activeThumbColor: primary,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(
                            notifs.copyWith(friendRequests: v),
                          ),
                    ),
                    _SettingsDivider(color: dividerColor),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 3,
                      ),
                      title: Text(
                        'Bình luận & tương tác',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      value: notifs.comments,
                      activeThumbColor: primary,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(notifs.copyWith(comments: v)),
                    ),
                    _SettingsDivider(color: dividerColor),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 3,
                      ),
                      title: Text(
                        'Âm thanh thông báo',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      value: notifs.sound,
                      activeThumbColor: primary,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(notifs.copyWith(sound: v)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'Lịch nhắc nhở học tập định kỳ',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ),
              Material(
                color: surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 3,
                      ),
                      title: Text(
                        'Nhắc lịch học & deadline',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      value: notifs.studyReminders,
                      activeThumbColor: primary,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(
                            notifs.copyWith(studyReminders: v),
                          ),
                    ),
                    _SettingsDivider(color: dividerColor),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nhắc trước giờ học:',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: secondaryText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _PillSegmentedBar<int>(
                            currentValue: notifs.classRemindMinutes,
                            items: const [
                              _SegmentOption(value: 5, label: '5 phút'),
                              _SegmentOption(value: 15, label: '15 phút'),
                              _SegmentOption(value: 30, label: '30 phút'),
                            ],
                            trackColor: softFill,
                            activeColor: surface,
                            borderColor: borderColor,
                            activeText: textPrimary,
                            inactiveText: secondaryText,
                            isDark: isDark,
                            onSelect: (val) => ref
                                .read(profileControllerProvider.notifier)
                                .updateNotifications(
                                  notifs.copyWith(classRemindMinutes: val),
                                ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Nhắc trước hạn deadline:',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: secondaryText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _PillSegmentedBar<int>(
                            currentValue: notifs.deadlineRemindDays,
                            items: const [
                              _SegmentOption(value: 1, label: '1 ngày'),
                              _SegmentOption(value: 2, label: '2 ngày'),
                              _SegmentOption(value: 3, label: '3 ngày'),
                            ],
                            trackColor: softFill,
                            activeColor: surface,
                            borderColor: borderColor,
                            activeText: textPrimary,
                            inactiveText: secondaryText,
                            isDark: isDark,
                            onSelect: (val) => ref
                                .read(profileControllerProvider.notifier)
                                .updateNotifications(
                                  notifs.copyWith(deadlineRemindDays: val),
                                ),
                          ),
                        ],
                      ),
                    ),
                    _SettingsDivider(color: dividerColor),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 3,
                      ),
                      title: Text(
                        'Tự động nhắc lại hằng ngày',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      value: notifs.dailyRepeat,
                      activeThumbColor: primary,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(notifs.copyWith(dailyRepeat: v)),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Tab 2: Giao diện & Ngôn ngữ
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  l10n.themeModeLabel,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ),
              _PillSegmentedBar<String>(
                currentValue: prefs.themeModeKey,
                items: [
                  _SegmentOption(
                    value: 'light',
                    label: l10n.themeLight,
                    icon: Icons.light_mode_outlined,
                  ),
                  _SegmentOption(
                    value: 'dark',
                    label: l10n.themeDark,
                    icon: Icons.dark_mode_outlined,
                  ),
                  _SegmentOption(
                    value: 'system',
                    label: l10n.themeSystem,
                    icon: Icons.phone_android_outlined,
                  ),
                ],
                trackColor: softFill,
                activeColor: surface,
                borderColor: borderColor,
                activeText: textPrimary,
                inactiveText: secondaryText,
                isDark: isDark,
                onSelect: (val) => ref
                    .read(profileControllerProvider.notifier)
                    .updateAppearance(
                      themeMode: val,
                      fontScale: prefs.fontScaleKey,
                      reduceMotion: prefs.reduceMotion,
                      language: prefs.languageMode,
                    ),
              ),

              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  l10n.fontSizeLabel,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ),
              _PillSegmentedBar<String>(
                currentValue: prefs.fontScaleKey,
                items: [
                  _SegmentOption(value: 'small', label: l10n.fontSmall),
                  _SegmentOption(value: 'medium', label: l10n.fontMedium),
                  _SegmentOption(value: 'large', label: l10n.fontLarge),
                ],
                trackColor: softFill,
                activeColor: surface,
                borderColor: borderColor,
                activeText: textPrimary,
                inactiveText: secondaryText,
                isDark: isDark,
                onSelect: (val) => ref
                    .read(profileControllerProvider.notifier)
                    .updateAppearance(
                      themeMode: prefs.themeModeKey,
                      fontScale: val,
                      reduceMotion: prefs.reduceMotion,
                      language: prefs.languageMode,
                    ),
              ),

              const SizedBox(height: 14),
              Material(
                color: surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  title: Text(
                    l10n.reduceMotionLabel,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  value: prefs.reduceMotion,
                  activeThumbColor: primary,
                  onChanged: (v) => ref
                      .read(profileControllerProvider.notifier)
                      .updateAppearance(
                        themeMode: prefs.themeModeKey,
                        fontScale: prefs.fontScaleKey,
                        reduceMotion: v,
                        language: prefs.languageMode,
                      ),
                ),
              ),

              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  l10n.languageLabel,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ),
              _PillSegmentedBar<String>(
                currentValue: prefs.languageMode,
                items: [
                  _SegmentOption(value: 'vi', label: l10n.langVi),
                  _SegmentOption(value: 'en', label: l10n.langEn),
                  _SegmentOption(value: 'system', label: l10n.langSystem),
                ],
                trackColor: softFill,
                activeColor: surface,
                borderColor: borderColor,
                activeText: textPrimary,
                inactiveText: secondaryText,
                isDark: isDark,
                onSelect: (val) => ref
                    .read(profileControllerProvider.notifier)
                    .updateAppearance(
                      themeMode: prefs.themeModeKey,
                      fontScale: prefs.fontScaleKey,
                      reduceMotion: prefs.reduceMotion,
                      language: val,
                    ),
              ),

              const SizedBox(height: 20),

              // Live Preview Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: warmFill,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: borderColor),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.preview_outlined,
                            size: 18,
                            color: primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.previewTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.previewBody,
                      style: TextStyle(
                        fontSize: 13 * prefs.fontScale,
                        height: 1.48,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  final Color color;

  const _SettingsDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 14,
      endIndent: 14,
      color: color,
    );
  }
}

class _SegmentOption<T> {
  final T value;
  final String label;
  final IconData? icon;

  const _SegmentOption({
    required this.value,
    required this.label,
    this.icon,
  });
}

class _PillSegmentedBar<T> extends StatelessWidget {
  final T currentValue;
  final List<_SegmentOption<T>> items;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<T> onSelect;

  const _PillSegmentedBar({
    required this.currentValue,
    required this.items,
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
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        children: items.map((entry) {
          final active = currentValue == entry.value;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(entry.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 8,
                ),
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (entry.icon != null) ...[
                      Icon(
                        entry.icon,
                        size: 15,
                        color: active ? activeText : inactiveText,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        entry.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w600,
                          color: active ? activeText : inactiveText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}