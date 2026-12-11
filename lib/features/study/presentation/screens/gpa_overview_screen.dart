import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/paper_card.dart';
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
          return year == 0 ? b.$1.compareTo(a.$1) : year;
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
  const GpaOverviewScreen({super.key});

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
      appBar: AppBar(title: const Text('Tổng quan GPA')),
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
                    return ListView(
                      key: ValueKey(userId),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        16 + MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [
                        PaperCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'GPA tích lũy',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                summary.gpa?.toStringAsFixed(2) ??
                                    'Chưa có GPA',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              Text(
                                '${summary.credits} tín chỉ dùng để tính GPA',
                              ),
                              if (pending)
                                const Text(
                                  'Một số môn đang chờ quy đổi sang thang 4.',
                                ),
                            ],
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Mục tiêu GPA: ${target.toStringAsFixed(2)}',
                          ),
                          trailing: IconButton(
                            tooltip: 'Chỉnh mục tiêu GPA',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () =>
                                _editTarget(context, ref, userId, target),
                          ),
                          onTap: () =>
                              _editTarget(context, ref, userId, target),
                        ),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => GpaPredictionScreen(
                                userId: userId,
                                current: summary,
                                target: target,
                              ),
                            ),
                          ),
                          child: const Text('Dự đoán GPA kỳ tới'),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Lịch sử GPA theo học kỳ',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (summary.gpa != null)
                          GpaHistoryChart(points: points, target: target)
                        else
                          const Text('Chưa có điểm hệ 4 để vẽ biểu đồ.'),
                        for (final (index, item) in history.indexed)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(item.semester.name),
                            subtitle: Text(item.semester.academicYear),
                            trailing: Text(
                              points[index]?.toStringAsFixed(2) ??
                                  'Chưa có GPA',
                            ),
                          ),
                      ],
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
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    if (userId != widget.userId) {
      return const AlertDialog(content: Text('Tài khoản đã thay đổi.'));
    }
    final canEdit = !_saving;
    return AlertDialog(
      title: const Text('Chỉnh mục tiêu GPA'),
      scrollable: true,
      content: TextFormField(
        enabled: canEdit,
        initialValue: _input,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: 'GPA mục tiêu',
          errorText: _error,
        ),
        onChanged: (value) => _input = value,
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: canEdit ? _save : null,
          child: const Text('Lưu mục tiêu'),
        ),
      ],
    );
  }
}
