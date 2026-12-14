import '../widgets/academic_ui.dart';
import 'grade_scale_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/semester.dart';
import '../../domain/grades.dart';
import '../../domain/usecases/course_usecases.dart';
import '../../domain/usecases/semester_usecases.dart';
import 'course_grades_screen.dart';
import 'gpa_overview_screen.dart';

final _semesters = FutureProvider.autoDispose.family<List<Semester>, String>(
  (_, userId) => sl<GetSemestersUseCase>()(userId),
);

final _courses = FutureProvider.autoDispose
    .family<List<Course>, (String, String)>(
      (_, selection) => sl<GetCoursesUseCase>()(
        userId: selection.$1,
        semesterId: selection.$2,
      ),
    );

class SemesterTranscriptScreen extends ConsumerWidget {
  const SemesterTranscriptScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    return Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar(
        'Bảng điểm học kỳ',
        actions: [
          if (userId != null)
            IconButton(
              tooltip: 'Tổng quan GPA',
              icon: const Icon(Icons.show_chart),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GpaOverviewScreen(fromTranscript: true),
                ),
              ),
            ),
        ],
      ),
      body: userId == null
          ? const Center(child: Text('Đăng nhập để xem bảng điểm.'))
          : _Transcript(key: ValueKey(userId), userId: userId),
    );
  }
}

class _Transcript extends ConsumerStatefulWidget {
  const _Transcript({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<_Transcript> createState() => _TranscriptState();
}

class _TranscriptState extends ConsumerState<_Transcript> {
  String? _semesterId;

  @override
  Widget build(BuildContext context) {
    final primary = context.coffee;
    final secondaryText = context.muted;
    final semestersProvider = _semesters(widget.userId);
    return ref
        .watch(semestersProvider)
        .when(
          loading: () =>
              Center(child: CircularProgressIndicator(color: primary)),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(semestersProvider),
              style: TextButton.styleFrom(foregroundColor: primary),
              child: const Text(
                'Không tải được học kỳ. Thử lại',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          data: (semesters) {
            if (semesters.isEmpty) {
              return Center(
                child: Text(
                  'Chưa có học kỳ nào.',
                  style: TextStyle(fontSize: 14, color: secondaryText),
                ),
              );
            }
            final selected = semesters.firstWhere(
              (semester) => semester.id == _semesterId,
              orElse: () =>
                  semesters.where((s) => s.isCurrent).firstOrNull ??
                  semesters.first,
            );
            final coursesProvider = _courses((widget.userId, selected.id));
            return SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selected.id,
                    isExpanded: true,
                    decoration: academicField(context, 'Học kỳ đang xem'),
                    items: [
                      for (final semester in semesters)
                        DropdownMenuItem(
                          value: semester.id,
                          child: Text(
                            '${semester.name} · ${semester.academicYear}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) => setState(() => _semesterId = id),
                  ),
                  const SizedBox(height: 14),
                  ref
                      .watch(coursesProvider)
                      .when(
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) => TextButton(
                          onPressed: () => ref.invalidate(coursesProvider),
                          child: const Text(
                            'Không tải được bảng điểm. Thử lại',
                          ),
                        ),
                        data: (courses) {
                          final summary = summarizeGrades(courses);
                          final graded = courses
                              .where((c) => courseGradeResult(c).score != null)
                              .length;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 10,
                            children: [
                              AcademicPanel(
                                children: [
                                  const Text('GPA học kỳ', style: strong),
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        summary.gpa?.toStringAsFixed(2) ?? '—',
                                        style: heading.copyWith(fontSize: 33),
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${summary.credits} tín chỉ tính GPA',
                                            style: strong,
                                          ),
                                          Text('$graded môn đã có điểm'),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text(
                                    'Kết quả từng môn',
                                    style: heading,
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(Icons.tune, size: 16),
                                    label: const Text('Thang điểm'),
                                    onPressed: () async {
                                      final changed =
                                          await Navigator.of(
                                            context,
                                          ).push<GradeScale>(
                                            MaterialPageRoute(
                                              builder: (_) => GradeScaleScreen(
                                                widget.userId,
                                              ),
                                            ),
                                          );
                                      if (mounted && changed != null) {
                                        ref.invalidate(_courses);
                                      }
                                    },
                                  ),
                                ],
                              ),
                              if (courses.isEmpty)
                                const Text('Học kỳ này chưa có môn học.'),
                              for (final (index, c) in courses.indexed)
                                _CourseGrade(
                                  c,
                                  onTap: () async {
                                    final saved = await Navigator.of(context)
                                        .push<bool>(
                                          MaterialPageRoute(
                                            builder: (_) => CourseGradesScreen(
                                              userId: widget.userId,
                                              semesterId: selected.id,
                                              course: courses[index],
                                            ),
                                          ),
                                        );
                                    if (mounted &&
                                        (saved == true || saved == null)) {
                                      ref.invalidate(_courses);
                                    }
                                  },
                                ),
                              Text(
                                'Điểm tự nhập dùng để theo dõi cá nhân.',
                                style: TextStyle(
                                  color: context.muted,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                creditDetails(courses),
                                style: TextStyle(
                                  color: context.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                ],
              ),
            );
          },
        );
  }
}

class _CourseGrade extends StatelessWidget {
  const _CourseGrade(this.course, {required this.onTap});

  final Course course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (:score, :gpa, :letter) = courseGradeResult(course);
    final grades = [
      if (course.grades?.included == false) 'Không tính GPA',
      if (hasRecordedGrade(course))
        'Đã ghi nhận'
      else if (score != null)
        'Tự nhập',
      if (hasRecordedGrade(course) && course.grades?.finalScore != null)
        'Tự nhập ${course.grades!.finalScore!.toStringAsFixed(2)}/10',
      if (score != null)
        '${course.grades == null ? score : score.toStringAsFixed(2)}/10',
      if (gpa != null) '$gpa/4',
      if (letter != null && letter.isNotEmpty) letter,
      if (course.grades != null && score != null && gpa == null) 'Chờ quy đổi',
    ];
    final hasGrades = grades.isNotEmpty;
    return PaperCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(course.name, style: strong),
                Text(
                  '${course.code} · ${course.credits} tín chỉ',
                  style: TextStyle(color: context.muted, fontSize: 12),
                ),
                Text(
                  hasGrades ? grades.join(' · ') : 'Chưa có điểm',
                  style: TextStyle(fontSize: 12, color: context.muted),
                ),
              ],
            ),
          ),
          if (letter != null)
            CircleAvatar(
              backgroundColor: context.cream,
              foregroundColor: context.coffee,
              child: FittedBox(child: Text(letter, style: strong)),
            ),
          const Icon(Icons.chevron_right, size: 18),
        ],
      ),
    );
  }
}
