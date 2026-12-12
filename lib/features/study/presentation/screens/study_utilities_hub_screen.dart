import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/schedule_event.dart';
import '../providers/study_schedule_providers.dart';
import 'exam_review_screen.dart';
import 'pomodoro_screen.dart';
import 'self_study_screen.dart';
import 'study_calendar_screen.dart';
import 'study_courses_screen.dart';
import 'study_deadlines_screen.dart';

/// Màn hình 05.01 - Tổng quan tiện ích học tập & Tài chính (tab Tiện ích).
class StudyUtilitiesHubScreen extends ConsumerWidget {
  const StudyUtilitiesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      appBar: AppBar(title: const Text('Tiện ích sinh viên')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Những việc quan trọng, trong một nơi.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          PaperCard(
            backgroundColor: AppColors.bgWarm,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatItem(
                  key: const ValueKey('today-appointment-count'),
                  value: appointmentCount,
                  label: 'Lịch hẹn hôm nay',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Không gian học tập',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.calendar_today_outlined,
            title: 'Lịch học & Thời khóa biểu',
            subtitle: calendarSubtitle,
            onTap: () async {
              await Navigator.of(context, rootNavigator: true).push<void>(
                MaterialPageRoute(builder: (_) => const StudyCalendarScreen()),
              );
              if (!context.mounted) return;
              final currentUserId = ref.read(authControllerProvider).user?.id;
              if (currentUserId != null) {
                ref.invalidate(scheduleEventsProvider(currentUserId));
              }
            },
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.event_note_outlined,
            title: 'Kế hoạch học kỳ',
            subtitle: 'Tạo và xem danh sách học kỳ',
            onTap: () => context.push('/utilities/semesters'),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.assignment_outlined,
            title: 'Deadline & bài tập',
            subtitle: 'Xem hạn nộp và trạng thái bài tập',
            onTap: () => Navigator.of(context, rootNavigator: true).push<void>(
              MaterialPageRoute(builder: (_) => const StudyDeadlinesScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.menu_book_outlined,
            title: 'Môn đang học',
            subtitle: 'Tiến độ, tài liệu và bài tập theo môn',
            onTap: () => Navigator.of(context, rootNavigator: true).push<void>(
              MaterialPageRoute(builder: (_) => const StudyCoursesScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.school_outlined,
            title: 'Điểm số & GPA',
            subtitle: 'Xem bảng điểm theo học kỳ',
            onTap: () => context.push('/utilities/grades'),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.folder_open_outlined,
            title: 'Tài liệu học tập',
            subtitle: 'Nhập và tìm tài liệu trên thiết bị',
            onTap: () => context.push('/utilities/documents'),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.timer_outlined,
            title: 'Pomodoro',
            subtitle: 'Đồng hồ tập trung và tiếng mưa',
            onTap: () => openSelfStudy(context, PomodoroScreen.new),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.insights_outlined,
            title: 'Tổng quan tự học',
            subtitle: 'Nhịp học và báo cáo tập trung',
            onTap: () => context.push('/utilities/self-study'),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.event_available_outlined,
            title: 'Kế hoạch ôn thi',
            subtitle: 'Chia chủ đề ôn tập theo ngày học',
            onTap: () => openSelfStudy(context, ExamReviewScreen.new),
          ),
          const SizedBox(height: 16),
          const Text(
            'Tài chính sinh viên',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Quản lý thu chi & Quét hóa đơn OCR',
            subtitle: 'Số dư hiện tại: 1.500.000 đ · Hạn mức & Quỹ nhóm',
            onTap: () => context.push('/finance'),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  const _StatItem({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _UtilityTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _UtilityTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.bgSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textHint),
        ],
      ),
    );
  }
}
