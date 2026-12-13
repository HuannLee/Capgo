import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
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
          'Bảng điểm theo học kỳ',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
        actions: [
          if (userId != null) ...[
            _HeaderCircleButton(
              tooltip: 'Tổng quan GPA',
              icon: Icons.show_chart_rounded,
              surface: surface,
              borderColor: borderColor,
              iconColor: textPrimary,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const GpaOverviewScreen()),
              ),
            ),
            const SizedBox(width: 16),
          ],
        ],
      ),
      body: userId == null
          ? Center(
              child: Text(
                'Đăng nhập để xem bảng điểm.',
                style: TextStyle(fontSize: 14, color: secondaryText),
              ),
            )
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final semestersProvider = _semesters(widget.userId);
    return ref
        .watch(semestersProvider)
        .when(
          loading: () => Center(
            child: CircularProgressIndicator(color: primary),
          ),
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
              orElse: () => semesters.first,
            );
            final coursesProvider = _courses((widget.userId, selected.id));

            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                children: [
                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Học kỳ',
                      labelStyle: TextStyle(fontSize: 13, color: secondaryText),
                      filled: true,
                      fillColor: softFill,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: borderColor),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        isDense: true,
                        dropdownColor: surface,
                        iconEnabledColor: primary,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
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
                  const SizedBox(height: 14),
                  Expanded(
                    child: ref
                        .watch(coursesProvider)
                        .when(
                          skipLoadingOnRefresh: false,
                          loading: () => Center(
                            child: CircularProgressIndicator(color: primary),
                          ),
                          error: (_, _) => Center(
                            child: TextButton(
                              onPressed: () => ref.invalidate(coursesProvider),
                              style: TextButton.styleFrom(
                                foregroundColor: primary,
                              ),
                              child: const Text(
                                'Không tải được bảng điểm. Thử lại',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          data: (courses) => courses.isEmpty
                              ? Center(
                                  child: Text(
                                    'Học kỳ này chưa có môn học.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: secondaryText,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  key: ValueKey(selected.id),
                                  padding: const EdgeInsets.only(bottom: 12),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final (:score, :gpa, :letter) = courseGradeResult(course);
    final grades = [
      if (score != null)
        '${course.grades == null ? score : score.toStringAsFixed(2)}/10',
      if (gpa != null) '$gpa/4',
      if (letter != null && letter.isNotEmpty) letter,
      if (course.grades != null && score != null && gpa == null) 'Chờ quy đổi',
    ];
    final hasGrades = grades.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${course.code} · ${course.credits} tín chỉ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: secondaryText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: hasGrades
                              ? primary.withValues(alpha: isDark ? 0.18 : 0.12)
                              : softFill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          hasGrades ? grades.join(' · ') : 'Chưa có điểm',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: hasGrades ? primary : secondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: secondaryText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color surface;
  final Color borderColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _HeaderCircleButton({
    required this.tooltip,
    required this.icon,
    required this.surface,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: surface,
        shape: CircleBorder(
          side: BorderSide(color: borderColor, width: 1),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: iconColor),
          ),
        ),
      ),
    );
  }
}