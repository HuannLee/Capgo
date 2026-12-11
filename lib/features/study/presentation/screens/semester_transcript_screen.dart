import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/paper_card.dart';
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
      appBar: AppBar(
        title: const Text('Bảng điểm theo học kỳ'),
        actions: [
          if (userId != null)
            IconButton(
              tooltip: 'Tổng quan GPA',
              icon: const Icon(Icons.show_chart),
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const GpaOverviewScreen()),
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
    final semestersProvider = _semesters(widget.userId);
    return ref
        .watch(semestersProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(semestersProvider),
              child: const Text('Không tải được học kỳ. Thử lại'),
            ),
          ),
          data: (semesters) {
            if (semesters.isEmpty) {
              return const Center(child: Text('Chưa có học kỳ nào.'));
            }
            final selected = semesters.firstWhere(
              (semester) => semester.id == _semesterId,
              orElse: () => semesters.first,
            );
            final coursesProvider = _courses((widget.userId, selected.id));
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                children: [
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'Học kỳ'),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: selected.id,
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
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ref
                        .watch(coursesProvider)
                        .when(
                          skipLoadingOnRefresh: false,
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (_, _) => Center(
                            child: TextButton(
                              onPressed: () => ref.invalidate(coursesProvider),
                              child: const Text(
                                'Không tải được bảng điểm. Thử lại',
                              ),
                            ),
                          ),
                          data: (courses) => courses.isEmpty
                              ? const Center(
                                  child: Text('Học kỳ này chưa có môn học.'),
                                )
                              : ListView.builder(
                                  key: ValueKey(selected.id),
                                  itemCount: courses.length,
                                  itemBuilder: (context, index) => _CourseGrade(
                                    courses[index],
                                    onTap: () async {
                                      final saved = await Navigator.of(context)
                                          .push<bool>(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  CourseGradesScreen(
                                                    userId: widget.userId,
                                                    semesterId: selected.id,
                                                    course: courses[index],
                                                  ),
                                            ),
                                          );
                                      if (mounted && saved == true) {
                                        ref.invalidate(coursesProvider);
                                      }
                                    },
                                  ),
                                ),
                        ),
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
      if (score != null)
        '${course.grades == null ? score : score.toStringAsFixed(2)}/10',
      if (gpa != null) '$gpa/4',
      if (letter != null && letter.isNotEmpty) letter,
      if (course.grades != null && score != null && gpa == null) 'Chờ quy đổi',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: PaperCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    course.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text('${course.code} · ${course.credits} tín chỉ'),
                  Text(grades.isEmpty ? 'Chưa có điểm' : grades.join(' · ')),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
