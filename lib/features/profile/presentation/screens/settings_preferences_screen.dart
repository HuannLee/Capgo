import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/entities/profile_entities.dart';
import '../controllers/profile_controller.dart';

/// Màn hình 08.10 - 08.14: Thông báo đẩy, Lịch nhắc học tập, Giao diện (Dark Mode + Cỡ chữ) & Ngôn ngữ (VI/EN).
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
    final prefs = ref.watch(themeControllerProvider);
    final l10n = AppStrings.fromLocale(prefs.locale);
    final bundle = ref.watch(profileControllerProvider).bundle;
    final notifs =
        bundle?.profile.notificationSettings ?? const NotificationSettings();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: l10n.notificationsTab),
            Tab(text: l10n.appearanceTab),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Thông báo & Lịch nhắc học tập (08.10 - 08.11)
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Thông báo đẩy (08.10)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              PaperCard(
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Bật thông báo đẩy'),
                      value: notifs.pushEnabled,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(notifs.copyWith(pushEnabled: v)),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tin nhắn mới'),
                      value: notifs.messages,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(notifs.copyWith(messages: v)),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Lời mời kết bạn'),
                      value: notifs.friendRequests,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(
                            notifs.copyWith(friendRequests: v),
                          ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Bình luận & tương tác'),
                      value: notifs.comments,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(notifs.copyWith(comments: v)),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Âm thanh thông báo'),
                      value: notifs.sound,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(notifs.copyWith(sound: v)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Lịch nhắc nhở học tập định kỳ (08.11)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Nhắc lịch học & deadline'),
                      value: notifs.studyReminders,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(
                            notifs.copyWith(studyReminders: v),
                          ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Nhắc trước giờ học:',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 5, label: Text('5 phút')),
                        ButtonSegment(value: 15, label: Text('15 phút')),
                        ButtonSegment(value: 30, label: Text('30 phút')),
                      ],
                      selected: {notifs.classRemindMinutes},
                      onSelectionChanged: (s) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(
                            notifs.copyWith(classRemindMinutes: s.first),
                          ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Nhắc trước hạn deadline:',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 1, label: Text('1 ngày')),
                        ButtonSegment(value: 2, label: Text('2 ngày')),
                        ButtonSegment(value: 3, label: Text('3 ngày')),
                      ],
                      selected: {notifs.deadlineRemindDays},
                      onSelectionChanged: (s) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(
                            notifs.copyWith(deadlineRemindDays: s.first),
                          ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tự động nhắc lại hằng ngày'),
                      value: notifs.dailyRepeat,
                      onChanged: (v) => ref
                          .read(profileControllerProvider.notifier)
                          .updateNotifications(notifs.copyWith(dailyRepeat: v)),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Tab 2: Giao diện & Ngôn ngữ (08.13 - 08.14)
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                l10n.themeModeLabel,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'light',
                    label: Text(l10n.themeLight),
                    icon: const Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: 'dark',
                    label: Text(l10n.themeDark),
                    icon: const Icon(Icons.dark_mode_outlined),
                  ),
                  ButtonSegment(
                    value: 'system',
                    label: Text(l10n.themeSystem),
                    icon: const Icon(Icons.phone_android_outlined),
                  ),
                ],
                selected: {prefs.themeModeKey},
                onSelectionChanged: (s) => ref
                    .read(profileControllerProvider.notifier)
                    .updateAppearance(
                      themeMode: s.first,
                      fontScale: prefs.fontScaleKey,
                      reduceMotion: prefs.reduceMotion,
                      language: prefs.languageMode,
                    ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.fontSizeLabel,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'small', label: Text(l10n.fontSmall)),
                  ButtonSegment(value: 'medium', label: Text(l10n.fontMedium)),
                  ButtonSegment(value: 'large', label: Text(l10n.fontLarge)),
                ],
                selected: {prefs.fontScaleKey},
                onSelectionChanged: (s) => ref
                    .read(profileControllerProvider.notifier)
                    .updateAppearance(
                      themeMode: prefs.themeModeKey,
                      fontScale: s.first,
                      reduceMotion: prefs.reduceMotion,
                      language: prefs.languageMode,
                    ),
              ),
              const SizedBox(height: 12),
              PaperCard(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.reduceMotionLabel),
                  value: prefs.reduceMotion,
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
              const SizedBox(height: 16),
              Text(
                l10n.languageLabel,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'vi', label: Text(l10n.langVi)),
                  ButtonSegment(value: 'en', label: Text(l10n.langEn)),
                  ButtonSegment(value: 'system', label: Text(l10n.langSystem)),
                ],
                selected: {prefs.languageMode},
                onSelectionChanged: (s) => ref
                    .read(profileControllerProvider.notifier)
                    .updateAppearance(
                      themeMode: prefs.themeModeKey,
                      fontScale: prefs.fontScaleKey,
                      reduceMotion: prefs.reduceMotion,
                      language: s.first,
                    ),
              ),
              const SizedBox(height: 18),
              PaperCard(
                backgroundColor:
                    isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.preview_outlined,
                          color: isDark
                              ? AppColors.darkPrimary
                              : AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.previewTitle,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.previewBody,
                      style: TextStyle(
                        fontSize: 13 * prefs.fontScale,
                        height: 1.4,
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
