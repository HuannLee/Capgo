import '../widgets/academic_ui.dart';
import 'semester_transcript_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/sqlite_grade_store.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/semester.dart';
import '../../domain/grades.dart';
import '../../domain/usecases/course_usecases.dart';
import '../../domain/usecases/semester_usecases.dart';
import '../widgets/gpa_history_chart.dart';
import 'gpa_prediction_screen.dart';

typedef _SemesterGpa = ({Semester semester, List<Course> courses});

final _gpaOverview = FutureProvider.autoDispose
    .family<(double, List<_SemesterGpa>), String>((_, userId) async {
      final semesters = await sl<GetSemestersUseCase>()(userId);
      final ordered = semesters.indexed.toList()
        ..sort((a, b) {
          final year = a.$2.academicYear.compareTo(b.$2.academicYear);
          if (year != 0) return year;
          int term(Semester s) =>
              int.tryParse(RegExp(r'\d+').firstMatch(s.name)?.group(0) ?? '') ??
              99;
          final byTerm = term(a.$2).compareTo(term(b.$2));
          return byTerm == 0 ? a.$2.name.compareTo(b.$2.name) : byTerm;
        });
      final history = await Future.wait([
        for (final (_, semester) in ordered)
          sl<GetCoursesUseCase>()(
            userId: userId,
            semesterId: semester.id,
          ).then((courses) => (semester: semester, courses: courses)),
      ]);
      return (await SqliteGradeStore(sl()).loadTarget(userId), history);
    });

class GpaOverviewScreen extends ConsumerWidget {
  const GpaOverviewScreen({super.key, this.fromTranscript = false});
  final bool fromTranscript;

  Future<void> _editTarget(
    BuildContext context,
    WidgetRef ref,
    String userId,
    double target,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditGpaTarget(userId: userId, target: target),
    );
    if (context.mounted && saved == true) ref.invalidate(_gpaOverview(userId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    return Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar('Điểm số & GPA'),
      body: userId == null
          ? const Center(child: Text('Đăng nhập để xem GPA.'))
          : ref
                .watch(_gpaOverview(userId))
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: TextButton(
                      onPressed: () => ref.invalidate(_gpaOverview(userId)),
                      child: const Text('Không tải được GPA. Thử lại'),
                    ),
                  ),
                  data: (data) {
                    final (target, history) = data;
                    final summary = summarizeGrades(
                      history.expand((item) => item.courses),
                    );
                    final points = [
                      for (final item in history)
                        summarizeGrades(item.courses).gpa,
                    ];
                    final pending = history.expand((item) => item.courses).any((
                      course,
                    ) {
                      final grade = courseGradeResult(course);
                      return grade.score != null && grade.gpa == null;
                    });
                    final total = history
                        .expand((item) => item.courses)
                        .fold<int>(0, (n, c) => n + c.credits);
                    final gap = target - (summary.gpa ?? 0);
                    Widget link(
                      IconData icon,
                      String title,
                      String sub,
                      VoidCallback tap,
                    ) => PaperCard(
                      onTap: tap,
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: context.cream,
                            child: Icon(icon, color: context.coffee),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: strong),
                                Text(
                                  sub,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    );
                    return SafeArea(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          AcademicPanel(
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'GPA TÍCH LŨY',
                                    style: strong.copyWith(fontSize: 12),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _editTarget(
                                      context,
                                      ref,
                                      userId,
                                      target,
                                    ),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 16,
                                    ),
                                    label: Text(
                                      'Mục tiêu GPA: ${target.toStringAsFixed(2)}',
                                    ),
                                  ),
                                ],
                              ),
                              if (summary.gpa == null)
                                const Text('Chưa có GPA', style: heading)
                              else ...[
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.end,
                                  children: [
                                    Text(
                                      summary.gpa!.toStringAsFixed(2),
                                      style: heading.copyWith(
                                        fontSize: 45,
                                        height: 1,
                                      ),
                                    ),
                                    const Text(' / 4,00', style: heading),
                                  ],
                                ),
                                LinearProgressIndicator(
                                  value: (summary.gpa! / 4).clamp(0, 1),
                                  color: context.sage,
                                  backgroundColor: context.track,
                                  minHeight: 8,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                Text(
                                  gap <= 0
                                      ? 'Đã đạt mục tiêu'
                                      : 'Còn ${gap.toStringAsFixed(2)} điểm để đạt mục tiêu',
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 6,
                              children: [
                                academicMetric(
                                  context,
                                  'Đã đăng ký · TC',
                                  '$total',
                                  reverse: true,
                                ),
                                academicMetric(
                                  context,
                                  'Tính GPA · TC',
                                  '${summary.credits}',
                                  reverse: true,
                                ),
                                academicMetric(
                                  context,
                                  'Đã đạt · TC',
                                  summary.earnedCredits?.toString() ?? '—',
                                  reverse: true,
                                ),
                              ],
                            ),
                          ),
                          if (pending)
                            const Text(
                              'Một số môn đang chờ quy đổi sang thang 4.',
                            ),
                          const SizedBox(height: 12),
                          PaperCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 12,
                              children: [
                                const Text('GPA từng học kỳ', style: heading),
                                if (points.any((p) => p != null))
                                  GpaHistoryChart(
                                    points: points,
                                    target: target,
                                    labels: [
                                      for (final h in history)
                                        '${h.semester.name.replaceFirst("Học kỳ ", "K")} · ${h.semester.academicYear.split(RegExp("[–-]")).first}',
                                    ],
                                  )
                                else
                                  const Text(
                                    'Chưa có điểm hệ 4 để vẽ biểu đồ.',
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          link(
                            Icons.fact_check_outlined,
                            'Bảng điểm học kỳ',
                            'Xem môn học và nhập điểm',
                            () async {
                              if (fromTranscript) {
                                Navigator.pop(context);
                                return;
                              }
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const SemesterTranscriptScreen(),
                                ),
                              );
                              if (context.mounted) {
                                ref.invalidate(_gpaOverview(userId));
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          link(
                            Icons.trending_up,
                            'Dự đoán GPA',
                            'Kỳ tới hoặc tốt nghiệp',
                            () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => GpaPredictionScreen(
                                  userId: userId,
                                  current: summary,
                                  target: target,
                                ),
                              ),
                            ),
                          ),
                          for (final (i, h) in history.indexed)
                            ListTile(
                              title: Text(h.semester.name),
                              subtitle: Text(h.semester.academicYear),
                              trailing: Text(
                                points[i]?.toStringAsFixed(2) ?? '—',
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

class _EditGpaTarget extends ConsumerStatefulWidget {
  const _EditGpaTarget({required this.userId, required this.target});

  final String userId;
  final double target;

  @override
  ConsumerState<_EditGpaTarget> createState() => _EditGpaTargetState();
}

class _EditGpaTargetState extends ConsumerState<_EditGpaTarget> {
  late String _input = widget.target.toString();
  String? _error;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving || ref.read(authControllerProvider).user?.id != widget.userId) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final target =
          double.tryParse(_input.trim().replaceAll(',', '.')) ?? double.nan;
      await SqliteGradeStore(sl()).saveTarget(widget.userId, target);
      if (mounted) Navigator.of(context).pop(true);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không lưu được mục tiêu. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill = isDark
        ? AppColors.darkSurfaceElevated
        : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    if (userId != widget.userId) {
      return AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        content: Text(
          'Tài khoản đã thay đổi.',
          style: TextStyle(color: textPrimary),
        ),
      );
    }
    final canEdit = !_saving;

    return AlertDialog(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor),
      ),
      title: Text(
        'Chỉnh mục tiêu GPA',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
      ),
      scrollable: true,
      content: TextFormField(
        enabled: canEdit,
        initialValue: _input,
        style: TextStyle(fontSize: 14, color: textPrimary),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: 'GPA mục tiêu',
          labelStyle: TextStyle(fontSize: 13, color: secondaryText),
          errorText: _error,
          filled: true,
          fillColor: softFill,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: primary, width: 1.5),
          ),
        ),
        onChanged: (value) => _input = value,
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: secondaryText),
          child: const Text(
            'Hủy',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        FilledButton(
          onPressed: canEdit ? _save : null,
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: primaryOnFill,
            shape: const StadiumBorder(),
          ),
          child: const Text(
            'Lưu mục tiêu',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
