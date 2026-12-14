import '../widgets/assignment_ui.dart';
import 'package:flutter/services.dart';
import '../widgets/course_session_details.dart';
import '../widgets/course_documents.dart';
import '../../../documents/library_screen.dart';
import 'semester_plan_screen.dart';
import 'assignment_editor.dart';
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
    final softFill = isDark
        ? AppColors.darkSurfaceElevated
        : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;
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
                  loading: () =>
                      Center(child: CircularProgressIndicator(color: primary)),
                  error: (_, _) => Center(
                    child: TextButton(
                      onPressed: () =>
                          ref.invalidate(studyCoursesProvider(userId)),
                      child: const Text('Không thể tải môn đang học. Thử lại'),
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
                                TextButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const SemesterPlanScreen(),
                                    ),
                                  ),
                                  child: const Text('Kế hoạch học kỳ'),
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
                              final tasks = course.assignments(deadlines);
                              final progress = course.progressFor(tasks);
                              final done = tasks
                                  .where(
                                    (d) => d.status == DeadlineStatus.submitted,
                                  )
                                  .length;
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
                                              if (course.code.isNotEmpty)
                                                Text(
                                                  '${course.code} · ${course.credits} tín chỉ',
                                                ),
                                              if (tasks.isNotEmpty)
                                                Text(
                                                  '$done/${tasks.length} bài đã hoàn thành',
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
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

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

    final latest =
        ref
            .watch(studyCoursesProvider(userId))
            .value
            ?.where((c) => c.id == course.id)
            .firstOrNull ??
        course;
    final meet = latest.meetUrl?.trim() ?? '';
    final syllabus = latest.syllabus?.trim() ?? '';
    final syllabusUri = Uri.tryParse(syllabus);
    final meta = '${latest.code} · ${latest.credits} tín chỉ';
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: context.page,
        appBar: context.studyBar('Chi tiết môn học'),
        body: _CourseAssignments(
          userId: userId,
          builder: (deadlines) {
            final assignments = latest.assignments(deadlines);
            final done = assignments
                .where((d) => d.status == DeadlineStatus.submitted)
                .length;
            final progress = latest.progressFor(assignments);
            const padding = EdgeInsets.fromLTRB(16, 12, 16, 24);
            return NestedScrollView(
              headerSliverBuilder: (_, inner) => [
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.cream,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          latest.name,
                          style: heading.copyWith(fontSize: 21),
                        ),
                        Text(
                          [
                            meta,
                            if (latest.term.isNotEmpty) latest.term,
                          ].join(' · '),
                          style: TextStyle(color: context.muted, fontSize: 13),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Text(
                              '$done/${assignments.length} bài tập đã hoàn thành',
                              style: strong.copyWith(fontSize: 13),
                            ),
                            Text(
                              '${progress ?? 0}%',
                              style: strong.copyWith(color: context.sage),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (progress ?? 0) / 100,
                          minHeight: 8,
                          color: context.sage,
                          backgroundColor: context.scheme.surface,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              body: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: context.track,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: TabBar(
                      isScrollable:
                          MediaQuery.sizeOf(context).width <
                          MediaQuery.textScalerOf(context).scale(320),
                      labelColor: context.coffee,
                      unselectedLabelColor: context.muted,
                      labelStyle: strong.copyWith(fontSize: 13),
                      labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: context.scheme.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      tabs: const [
                        Tab(height: 38, text: 'Tài liệu'),
                        Tab(height: 38, text: 'Bài tập'),
                        Tab(height: 38, text: 'Thông tin'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        ListView(
                          padding: padding,
                          children: [
                            for (final entry in const {
                              CourseResourceKind.syllabus: 'Đề cương',
                              CourseResourceKind.slide: 'Slide',
                              CourseResourceKind.reference: 'Tham khảo',
                            }.entries)
                              CourseDocuments(
                                owner: userId,
                                course: latest,
                                kind: entry.key,
                                label: entry.value,
                                link: (title, url) =>
                                    _Link(label: title, url: url),
                                legacy: [
                                  if (entry.key ==
                                          CourseResourceKind.syllabus &&
                                      syllabus.isNotEmpty)
                                    if (syllabusUri != null &&
                                        syllabusUri.hasAuthority)
                                      _Link(label: 'Mở Syllabus', url: syllabus)
                                    else
                                      Text(syllabus),
                                ],
                              ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: context.coffee,
                              ),
                              icon: const Icon(
                                Icons.menu_book_outlined,
                                size: 18,
                              ),
                              label: const Text('Mở thư viện tài liệu'),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LibraryScreen(
                                    ownerId: userId,
                                    courseId: course.id,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        ListView(
                          padding: padding,
                          children: [
                            FilledButton.icon(
                              icon: const Icon(Icons.add),
                              label: const Text('Thêm bài tập'),
                              onPressed: () => editAssignment(
                                context,
                                userId,
                                courseId: course.id,
                              ),
                            ),
                            if (assignments.isEmpty)
                              const Text('Chưa có bài tập.'),
                            for (final deadline in assignments)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: StudyDeadlineTile(
                                  userId: userId,
                                  deadline: deadline,
                                  now: DateTime.now(),
                                ),
                              ),
                          ],
                        ),
                        ListView(
                          padding: padding,
                          children: [
                            _Section(
                              title: 'Môn học',
                              icon: Icons.school_outlined,
                              children: [
                                Text(latest.name),
                                Text(meta),
                                Text(latest.term),
                                if (latest.session case final session?)
                                  CourseSessionDetails(
                                    session: session,
                                    showWeekday: true,
                                  ),
                              ],
                            ),
                            _Section(
                              title: 'Link Meet',
                              icon: Icons.videocam_outlined,
                              children: [
                                TextButton(
                                  onPressed: () async {
                                    var value = meet;
                                    final url = await showDialog<String>(
                                      context: context,
                                      builder: (c) => AlertDialog(
                                        scrollable: true,
                                        title: const Text('Link Meet cá nhân'),
                                        content: TextFormField(
                                          initialValue: meet,
                                          onChanged: (s) => value = s,
                                          decoration: const InputDecoration(
                                            hintText:
                                                'https://meet.google.com/…',
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(c, ''),
                                            child: const Text(
                                              'Bỏ link cá nhân',
                                            ),
                                          ),
                                          FilledButton(
                                            onPressed: () =>
                                                Navigator.pop(c, value.trim()),
                                            child: const Text('Lưu'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (url == null ||
                                        !context.mounted ||
                                        ref
                                                .read(authControllerProvider)
                                                .user
                                                ?.id !=
                                            userId) {
                                      return;
                                    }
                                    try {
                                      final uri = Uri.tryParse(url);
                                      if (url.isNotEmpty &&
                                          (uri == null ||
                                              uri.scheme != 'https' ||
                                              uri.host.isEmpty)) {
                                        throw const FormatException();
                                      }
                                      await ref
                                          .read(studyCourseStoreProvider)
                                          .saveMeet(
                                            userId,
                                            course.id,
                                            url.isEmpty ? null : url,
                                          );
                                      if (context.mounted) {
                                        ref.invalidate(
                                          studyCoursesProvider(userId),
                                        );
                                      }
                                    } catch (_) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Không thể lưu. Kiểm tra liên kết HTTPS.',
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  child: Text(
                                    meet.isEmpty
                                        ? 'Thêm link cá nhân'
                                        : 'Sửa link cá nhân',
                                  ),
                                ),
                                if (meet.isEmpty)
                                  Text(
                                    'Chưa có Link Meet.',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: secondaryText,
                                    ),
                                  )
                                else ...[
                                  _Link(label: 'Mở Link Meet', url: meet),
                                  TextButton.icon(
                                    icon: const Icon(Icons.copy),
                                    label: const Text('Sao chép liên kết'),
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: meet),
                                      );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Đã sao chép liên kết.',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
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
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    final error = Center(
      child: TextButton(
        onPressed: () => ref.invalidate(studyDeadlinesProvider(userId)),
        child: Text(
          'Không thể tải bài tập của môn. Thử lại',
          style: TextStyle(color: secondaryText),
        ),
      ),
    );
    return ref
        .watch(studyDeadlinesProvider(userId))
        .when(
          loading: () =>
              Center(child: CircularProgressIndicator(color: primary)),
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
    final softFill = isDark
        ? AppColors.darkSurfaceElevated
        : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;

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
    return StudyFileRow(
      label,
      source: url,
      onTap: () async {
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
    );
  }
}
