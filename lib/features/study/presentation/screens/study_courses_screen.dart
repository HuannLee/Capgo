import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/study_course.dart';
import '../../domain/study_deadline.dart';
import '../providers/study_deadline_providers.dart';
import '../study_file_actions.dart';
import '../widgets/study_deadline_tile.dart';

class StudyCoursesScreen extends ConsumerWidget {
  const StudyCoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final successColor = isDark ? AppColors.sage : AppColors.success;

    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Môn đang học',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: userId == null
          ? Center(
              child: Text(
                'Đăng nhập để xem môn đang học.',
                style: TextStyle(fontSize: 14, color: secondaryText),
              ),
            )
          : ref
                .watch(studyCoursesProvider(userId))
                .when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: primary),
                  ),
                  error: (_, _) => Center(
                    child: Text(
                      'Không thể tải môn đang học.',
                      style: TextStyle(fontSize: 14, color: secondaryText),
                    ),
                  ),
                  data: (courses) => courses.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: softFill,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.menu_book_outlined,
                                    size: 26,
                                    color: primary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Chưa có môn trong học kỳ hiện tại.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _CourseAssignments(
                          userId: userId,
                          builder: (deadlines) => ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                            itemCount: courses.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final course = courses[index];
                              final progress = course.progressFor(
                                course.assignments(deadlines),
                              );
                              final isCompleted =
                                  progress != null && progress >= 100;
                              final progressAccent = isCompleted
                                  ? successColor
                                  : primary;

                              return Material(
                                color: surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(color: borderColor),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => Navigator.of(context).push<void>(
                                    MaterialPageRoute(
                                      builder: (_) => _CourseDetailScreen(
                                        userId: userId,
                                        course: course,
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: softFill,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: borderColor,
                                              width: 0.8,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Icon(
                                            Icons.menu_book_rounded,
                                            size: 20,
                                            color: primary,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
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
                                              const SizedBox(height: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 9,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: progress == null
                                                      ? softFill
                                                      : progressAccent
                                                            .withValues(
                                                              alpha: isDark
                                                                  ? 0.2
                                                                  : 0.12,
                                                            ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                                child: Text(
                                                  progress == null
                                                      ? 'Chưa có bài tập'
                                                      : '$progress% hoàn thành',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: progress == null
                                                        ? secondaryText
                                                        : progressAccent,
                                                  ),
                                                ),
                                              ),
                                              if (progress != null) ...[
                                                const SizedBox(height: 8),
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                  child:
                                                      LinearProgressIndicator(
                                                        value: (progress / 100)
                                                            .clamp(0.0, 1.0),
                                                        minHeight: 5,
                                                        backgroundColor:
                                                            softFill,
                                                        color: progressAccent,
                                                      ),
                                                ),
                                              ],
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
                              );
                            },
                          ),
                        ),
                ),
    );
  }
}

class _CourseDetailScreen extends ConsumerWidget {
  const _CourseDetailScreen({required this.userId, required this.course});

  final String userId;
  final StudyCourse course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final active = ref.watch(authControllerProvider.select((s) => s.user?.id));
    if (active != userId) {
      return Scaffold(
        backgroundColor: canvas,
        appBar: AppBar(
          backgroundColor: canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        body: Center(
          child: Text(
            'Môn học không thuộc tài khoản hiện tại.',
            style: TextStyle(fontSize: 14, color: secondaryText),
          ),
        ),
      );
    }

    final syllabus = course.syllabus?.trim() ?? '';
    final meet = course.meetUrl?.trim() ?? '';
    final syllabusUri = Uri.tryParse(syllabus);

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          course.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: _CourseAssignments(
        userId: userId,
        builder: (deadlines) {
          final assignments = course.assignments(deadlines);
          final now = DateTime.now();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _Section(
                title: 'Syllabus',
                icon: Icons.description_outlined,
                children: [
                  if (syllabusUri != null && syllabusUri.hasAuthority)
                    _Link(label: 'Mở Syllabus', url: syllabus)
                  else
                    Text(
                      syllabus.isEmpty ? 'Chưa có Syllabus.' : syllabus,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.48,
                        color: syllabus.isEmpty ? secondaryText : textPrimary,
                      ),
                    ),
                ],
              ),
              _resources(
                context,
                CourseResourceKind.slide,
                'Slide',
                Icons.slideshow_outlined,
              ),
              _resources(
                context,
                CourseResourceKind.reference,
                'Reference',
                Icons.library_books_outlined,
              ),
              _Section(
                title: 'Link Meet',
                icon: Icons.videocam_outlined,
                children: [
                  if (meet.isEmpty)
                    Text(
                      'Chưa có Link Meet.',
                      style: TextStyle(fontSize: 13.5, color: secondaryText),
                    )
                  else
                    _Link(label: 'Mở Link Meet', url: meet),
                ],
              ),
              _Section(
                title: 'Bài tập',
                icon: Icons.assignment_outlined,
                children: [
                  if (assignments.isEmpty)
                    Text(
                      'Chưa có bài tập.',
                      style: TextStyle(fontSize: 13.5, color: secondaryText),
                    )
                  else
                    for (final deadline in assignments)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: StudyDeadlineTile(
                          userId: userId,
                          deadline: deadline,
                          now: now,
                        ),
                      ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _resources(
    BuildContext context,
    CourseResourceKind kind,
    String label,
    IconData icon,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final items = course.resources.where((item) => item.kind == kind).toList();
    return _Section(
      title: label,
      icon: icon,
      children: [
        if (items.isEmpty)
          Text(
            'Chưa có $label.',
            style: TextStyle(fontSize: 13.5, color: secondaryText),
          ),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, thickness: 1, color: dividerColor),
            ),
          if (items[i].url?.trim().isNotEmpty ?? false)
            _Link(label: items[i].title, url: items[i].url!)
          else
            Text(
              items[i].title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
          if (items[i].content?.trim().isNotEmpty ?? false)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                items[i].content!,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: secondaryText,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _CourseAssignments extends ConsumerWidget {
  const _CourseAssignments({required this.userId, required this.builder});

  final String userId;
  final Widget Function(List<StudyDeadline>) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final error = Center(
      child: Text(
        'Không thể tải bài tập của môn.',
        style: TextStyle(fontSize: 14, color: secondaryText),
      ),
    );
    return ref
        .watch(studyDeadlinesProvider(userId))
        .when(
          loading: () => Center(
            child: CircularProgressIndicator(color: primary),
          ),
          error: (_, _) => error,
          data: (result) => result.match((_) => error, builder),
        );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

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

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 17, color: primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Link extends ConsumerWidget {
  const _Link({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          backgroundColor: softFill,
          foregroundColor: primary,
          side: BorderSide(color: borderColor, width: 0.9),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: AlignmentDirectional.centerStart,
        ),
        icon: const Icon(Icons.open_in_new_rounded, size: 17),
        label: Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
        onPressed: () async {
          StudyOpenResult result;
          try {
            result = await ref.read(studyFileActionsProvider).openLink(url);
          } on Exception {
            result = StudyOpenResult.failed;
          }
          if (!context.mounted || result == StudyOpenResult.opened) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result == StudyOpenResult.offline
                    ? 'Đang offline và tài liệu chưa được tải.'
                    : 'Không thể mở liên kết.',
              ),
            ),
          );
        },
      ),
    );
  }
}