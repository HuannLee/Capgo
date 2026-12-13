import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/semester.dart';
import '../../domain/upcoming_exams.dart';
import '../../domain/usecases/exam_usecases.dart';
import '../widgets/course_session_details.dart';
import '../widgets/create_exam_dialog.dart';
import 'exam_details_screen.dart';

class SemesterExamsScreen extends ConsumerStatefulWidget {
  const SemesterExamsScreen({
    super.key,
    required this.userId,
    required this.semester,
    required this.courses,
    this.now = DateTime.now,
  });

  final String userId;
  final Semester semester;
  final List<Course> courses;
  final DateTime Function() now;

  @override
  ConsumerState<SemesterExamsScreen> createState() =>
      _SemesterExamsScreenState();
}

class _SemesterExamsScreenState extends ConsumerState<SemesterExamsScreen> {
  late Future<List<Exam>> _exams = _load();
  late final Timer _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      setState(() {});
    });
  }

  void _openDetails(String examId) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ExamDetailsScreen(
          userId: widget.userId,
          semesterId: widget.semester.id,
          examId: examId,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _refreshTimer.cancel();
    super.dispose();
  }

  Future<List<Exam>> _load() => sl<GetExamsUseCase>()(
        userId: widget.userId,
        semesterId: widget.semester.id,
      );

  void _reload() {
    final exams = _load();
    setState(() {
      _exams = exams;
    });
  }

  Future<void> _openForm() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CreateExamDialog(
        userId: widget.userId,
        semesterId: widget.semester.id,
        courses: widget.courses,
      ),
    );
    if (mounted && saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Lịch thi',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: userId == widget.userId
          ? _buildExams(context)
          : Center(
              child: Text(
                'Đăng nhập để xem lịch thi.',
                style: TextStyle(fontSize: 14, color: secondaryText),
              ),
            ),
    );
  }

  Widget _buildExams(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Semester Header Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: warmFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.semester.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: borderColor),
                    ),
                    child: Text(
                      widget.semester.academicYear,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: widget.courses.isEmpty ? null : _openForm,
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: primaryOnFill,
                  minimumSize: const Size(double.infinity, 46),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text(
                  'Thêm lịch thi',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
              if (widget.courses.isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Thêm môn vào học kỳ trước khi tạo lịch thi.',
                  style: TextStyle(fontSize: 12.5, color: secondaryText),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 18),

        FutureBuilder<List<Exam>>(
          future: _exams,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: CircularProgressIndicator(color: primary),
                ),
              );
            }
            if (snapshot.hasError) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    Text(
                      'Không tải được lịch thi.',
                      style: TextStyle(fontSize: 14, color: secondaryText),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _reload,
                      style: TextButton.styleFrom(foregroundColor: primary),
                      child: const Text(
                        'Thử lại',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              );
            }

            final exams = snapshot.requireData;
            final now = widget.now();
            final upcoming = upcomingExams(exams, now: now);
            final past = exams.where((exam) => exam.startsAt.isBefore(now));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    'Lịch thi sắp tới',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                ),
                if (upcoming.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: softFill,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.event_available_outlined,
                            size: 20,
                            color: primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Chưa có lịch thi sắp tới',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                              ),
                              if (widget.courses.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Chọn Thêm lịch thi để lên lịch cho một môn trong học kỳ.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                for (final entry in upcoming) ...[
                  _examCard(
                    context,
                    entry.exam,
                    countdown: switch (entry.daysUntil) {
                      0 => 'Hôm nay',
                      1 => 'Ngày mai',
                      final days => 'Còn $days ngày',
                    },
                    isUrgent: entry.daysUntil <= 1,
                  ),
                  const SizedBox(height: 10),
                ],
                if (past.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
                    child: Text(
                      'Lịch thi đã qua',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: secondaryText,
                      ),
                    ),
                  ),
                  for (final exam in past) ...[
                    _examCard(context, exam),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _examCard(
    BuildContext context,
    Exam exam, {
    String? countdown,
    bool isUrgent = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final startsAt = exam.startsAt.toLocal();
    final date = MaterialLocalizations.of(context).formatCompactDate(startsAt);
    final minutes = startsAt.hour * Duration.minutesPerHour + startsAt.minute;
    final isPast = countdown == null;

    final badgeBg = isUrgent
        ? AppColors.danger.withValues(alpha: isDark ? 0.22 : 0.12)
        : primary.withValues(alpha: isDark ? 0.18 : 0.12);
    final badgeFg = isUrgent ? AppColors.danger : primary;

    return Material(
      key: ValueKey(exam.id),
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isPast ? null : () => _openDetails(exam.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                exam.courseName,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: isPast ? secondaryText : textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.event_outlined,
                    size: 16,
                    color: isPast ? secondaryText : primary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '$date · ${formatCourseTime(context, minutes)}',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: isPast ? secondaryText : textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (countdown != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            countdown,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: badgeFg,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: secondaryText,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}