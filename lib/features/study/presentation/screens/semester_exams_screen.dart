import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/paper_card.dart';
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
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Lịch thi')),
      body: userId == widget.userId
          ? _buildExams(context)
          : const Center(child: Text('Đăng nhập để xem lịch thi.')),
    );
  }

  Widget _buildExams(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(widget.semester.name, style: theme.textTheme.titleLarge),
        Text(widget.semester.academicYear),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: widget.courses.isEmpty ? null : _openForm,
          icon: const Icon(Icons.add),
          label: const Text('Thêm lịch thi'),
        ),
        if (widget.courses.isEmpty)
          const Text('Thêm môn vào học kỳ trước khi tạo lịch thi.'),
        const SizedBox(height: 12),
        FutureBuilder<List<Exam>>(
          future: _exams,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Column(
                children: [
                  const Text('Không tải được lịch thi.'),
                  TextButton(onPressed: _reload, child: const Text('Thử lại')),
                ],
              );
            }
            final exams = snapshot.requireData;
            final now = widget.now();
            final upcoming = upcomingExams(exams, now: now);
            final past = exams.where((exam) => exam.startsAt.isBefore(now));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text('Lịch thi sắp tới', style: theme.textTheme.titleLarge),
                if (upcoming.isEmpty)
                  PaperCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Text(
                          'Chưa có lịch thi sắp tới',
                          style: theme.textTheme.titleMedium,
                        ),
                        if (widget.courses.isNotEmpty)
                          const Text(
                            'Chọn Thêm lịch thi để lên lịch cho một môn trong học kỳ.',
                          ),
                      ],
                    ),
                  ),
                for (final entry in upcoming)
                  _examCard(
                    context,
                    entry.exam,
                    countdown: switch (entry.daysUntil) {
                      0 => 'Hôm nay',
                      1 => 'Ngày mai',
                      final days => 'Còn $days ngày',
                    },
                  ),
                if (past.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Lịch thi đã qua', style: theme.textTheme.titleMedium),
                  for (final exam in past) _examCard(context, exam),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _examCard(BuildContext context, Exam exam, {String? countdown}) {
    final theme = Theme.of(context);
    final startsAt = exam.startsAt.toLocal();
    final date = MaterialLocalizations.of(context).formatCompactDate(startsAt);
    final minutes = startsAt.hour * Duration.minutesPerHour + startsAt.minute;
    return PaperCard(
      key: ValueKey(exam.id),
      onTap: countdown == null ? null : () => _openDetails(exam.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(exam.courseName, style: theme.textTheme.titleMedium),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Icon(
                Icons.event_outlined,
                size: 20,
                color: theme.colorScheme.onSurface,
              ),
              Expanded(
                child: Text(
                  '$date · ${formatCourseTime(context, minutes)}',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ],
          ),
          if (countdown != null)
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(
                          countdown,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, size: 20),
              ],
            ),
        ],
      ),
    );
  }
}
