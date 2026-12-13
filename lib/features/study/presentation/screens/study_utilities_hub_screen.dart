import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/schedule_event.dart';
import '../providers/study_schedule_providers.dart';
import 'exam_review_screen.dart';
import 'pomodoro_screen.dart';
import 'self_study_screen.dart';
import 'study_calendar_screen.dart';
import 'study_courses_screen.dart';
import 'study_deadlines_screen.dart';

/// Tổng quan tiện ích học tập & Tài chính (tab Tiện ích).
class StudyUtilitiesHubScreen extends ConsumerWidget {
  const StudyUtilitiesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final successColor = isDark ? AppColors.sage : AppColors.success;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    const unavailable = ('—', 'Không thể tải lịch hẹn hôm nay');
    final (appointmentCount, calendarSubtitle) = userId == null
        ? ('—', 'Đăng nhập để xem lịch học')
        : ref
              .watch(scheduleEventsProvider(userId))
              .when(
                loading: () => ('…', 'Đang tải lịch hẹn hôm nay'),
                error: (_, _) => unavailable,
                data: (result) => result.match((_) => unavailable, (events) {
                  final count = scheduleOccurrencesOn(
                    events,
                    DateTime.now(),
                  ).length;
                  return (
                    '$count',
                    count == 0
                        ? 'Hôm nay chưa có lịch hẹn'
                        : 'Hôm nay có $count lịch hẹn',
                  );
                }),
              );

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 16,
        title: Text(
          'Tiện ích sinh viên',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(
            'Những việc quan trọng, trong một nơi.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: secondaryText,
            ),
          ),
          const SizedBox(height: 14),

          // Today's Appointment Hero Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: warmFill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.today_rounded,
                    size: 24,
                    color: primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _StatItem(
                    key: const ValueKey('today-appointment-count'),
                    value: appointmentCount,
                    label: 'Lịch hẹn hôm nay',
                    valueColor: primary,
                    labelColor: secondaryText,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Study Space Section
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Không gian học tập',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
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
                _UtilityTile(
                  icon: Icons.calendar_today_outlined,
                  title: 'Lịch học & Thời khóa biểu',
                  subtitle: calendarSubtitle,
                  iconBg: softFill,
                  iconColor: primary,
                  titleColor: textPrimary,
                  subtitleColor: secondaryText,
                  chevronColor: hintText,
                  onTap: () async {
                    await Navigator.of(context, rootNavigator: true).push<void>(
                      MaterialPageRoute(
                        builder: (_) => const StudyCalendarScreen(),
                      ),
                    );
                    if (!context.mounted) return;
                    final currentUserId =
                        ref.read(authControllerProvider).user?.id;
                    if (currentUserId != null) {
                      ref.invalidate(scheduleEventsProvider(currentUserId));
                    }
                  },
                ),
                _UtilityDivider(color: dividerColor),
                _UtilityTile(
                  icon: Icons.event_note_outlined,
                  title: 'Kế hoạch học kỳ',
                  subtitle: 'Tạo và xem danh sách học kỳ',
                  iconBg: softFill,
                  iconColor: primary,
                  titleColor: textPrimary,
                  subtitleColor: secondaryText,
                  chevronColor: hintText,
                  onTap: () => context.push('/utilities/semesters'),
                ),
                _UtilityDivider(color: dividerColor),
                _UtilityTile(
                  icon: Icons.assignment_outlined,
                  title: 'Deadline & bài tập',
                  subtitle: 'Xem hạn nộp và trạng thái bài tập',
                  iconBg: softFill,
                  iconColor: primary,
                  titleColor: textPrimary,
                  subtitleColor: secondaryText,
                  chevronColor: hintText,
                  onTap: () =>
                      Navigator.of(context, rootNavigator: true).push<void>(
                        MaterialPageRoute(
                          builder: (_) => const StudyDeadlinesScreen(),
                        ),
                      ),
                ),
                _UtilityDivider(color: dividerColor),
                _UtilityTile(
                  icon: Icons.menu_book_outlined,
                  title: 'Môn đang học',
                  subtitle: 'Tiến độ, tài liệu và bài tập theo môn',
                  iconBg: softFill,
                  iconColor: primary,
                  titleColor: textPrimary,
                  subtitleColor: secondaryText,
                  chevronColor: hintText,
                  onTap: () =>
                      Navigator.of(context, rootNavigator: true).push<void>(
                        MaterialPageRoute(
                          builder: (_) => const StudyCoursesScreen(),
                        ),
                      ),
                ),
                _UtilityDivider(color: dividerColor),
                _UtilityTile(
                  icon: Icons.school_outlined,
                  title: 'Điểm số & GPA',
                  subtitle: 'Xem bảng điểm theo học kỳ',
                  iconBg: softFill,
                  iconColor: primary,
                  titleColor: textPrimary,
                  subtitleColor: secondaryText,
                  chevronColor: hintText,
                  onTap: () => context.push('/utilities/grades'),
                ),
                _UtilityDivider(color: dividerColor),
                _UtilityTile(
                  icon: Icons.timer_outlined,
                  title: 'Pomodoro',
                  subtitle: 'Đồng hồ tập trung và tiếng mưa',
                  iconBg: softFill,
                  iconColor: primary,
                  titleColor: textPrimary,
                  subtitleColor: secondaryText,
                  chevronColor: hintText,
                  onTap: () => openSelfStudy(context, PomodoroScreen.new),
                ),
                _UtilityDivider(color: dividerColor),
                _UtilityTile(
                  icon: Icons.insights_outlined,
                  title: 'Tổng quan tự học',
                  subtitle: 'Nhịp học và báo cáo tập trung',
                  iconBg: softFill,
                  iconColor: primary,
                  titleColor: textPrimary,
                  subtitleColor: secondaryText,
                  chevronColor: hintText,
                  onTap: () => context.push('/utilities/self-study'),
                ),
                _UtilityDivider(color: dividerColor),
                _UtilityTile(
                  icon: Icons.folder_open_outlined,
                  title: 'Tài liệu học tập',
                  subtitle: 'Nhập và tìm tài liệu trên thiết bị',
                  iconBg: softFill,
                  iconColor: primary,
                  titleColor: textPrimary,
                  subtitleColor: secondaryText,
                  chevronColor: hintText,
                  onTap: () => context.push('/utilities/documents'),
                ),
                _UtilityDivider(color: dividerColor),
                _UtilityTile(
                  icon: Icons.event_available_outlined,
                  title: 'Kế hoạch ôn thi',
                  subtitle: 'Chia chủ đề ôn tập theo ngày học',
                  iconBg: softFill,
                  iconColor: primary,
                  titleColor: textPrimary,
                  subtitleColor: secondaryText,
                  chevronColor: hintText,
                  onTap: () => openSelfStudy(context, ExamReviewScreen.new),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Student Finance Section
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Tài chính sinh viên',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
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
            child: _UtilityTile(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Quản lý thu chi & Quét hóa đơn OCR',
              subtitle: 'Số dư hiện tại: 1.500.000 đ · Hạn mức & Quỹ nhóm',
              iconBg: AppColors.success.withValues(alpha: isDark ? 0.22 : 0.14),
              iconColor: successColor,
              titleColor: textPrimary,
              subtitleColor: secondaryText,
              chevronColor: hintText,
              onTap: () => context.push('/finance'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  final Color valueColor;
  final Color labelColor;

  const _StatItem({
    super.key,
    required this.value,
    required this.label,
    required this.valueColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            height: 1.1,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}

class _UtilityTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconBg;
  final Color iconColor;
  final Color titleColor;
  final Color subtitleColor;
  final Color chevronColor;
  final VoidCallback onTap;

  const _UtilityTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconBg,
    required this.iconColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.chevronColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: subtitleColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, size: 20, color: chevronColor),
          ],
        ),
      ),
    );
  }
}

class _UtilityDivider extends StatelessWidget {
  final Color color;

  const _UtilityDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 66,
      endIndent: 14,
      color: color,
    );
  }
}