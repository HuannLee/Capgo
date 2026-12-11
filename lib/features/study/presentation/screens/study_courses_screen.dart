import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/paper_card.dart';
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
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    return Scaffold(
      appBar: AppBar(title: const Text('Môn đang học')),
      body: userId == null
          ? const Center(child: Text('Đăng nhập để xem môn đang học.'))
          : ref
                .watch(studyCoursesProvider(userId))
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) =>
                      const Center(child: Text('Không thể tải môn đang học.')),
                  data: (courses) => courses.isEmpty
                      ? const Center(
                          child: Text('Chưa có môn trong học kỳ hiện tại.'),
                        )
                      : _CourseAssignments(
                          userId: userId,
                          builder: (deadlines) => ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: courses.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final course = courses[index];
                              final progress = course.progressFor(
                                course.assignments(deadlines),
                              );
                              return PaperCard(
                                onTap: () => Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) => _CourseDetailScreen(
                                      userId: userId,
                                      course: course,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            course.name,
                                            style: Theme.of(
                                              context,
                                            ).textTheme.titleMedium,
                                          ),
                                          Text(
                                            progress == null
                                                ? 'Chưa có bài tập'
                                                : '$progress% hoàn thành',
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right),
                                  ],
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
    final active = ref.watch(authControllerProvider.select((s) => s.user?.id));
    if (active != userId) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: Text('Môn học không thuộc tài khoản hiện tại.'),
        ),
      );
    }
    final syllabus = course.syllabus?.trim() ?? '';
    final meet = course.meetUrl?.trim() ?? '';
    final syllabusUri = Uri.tryParse(syllabus);
    return Scaffold(
      appBar: AppBar(title: Text(course.name)),
      body: _CourseAssignments(
        userId: userId,
        builder: (deadlines) {
          final assignments = course.assignments(deadlines);
          final now = DateTime.now();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Section(
                title: 'Syllabus',
                children: [
                  if (syllabusUri != null && syllabusUri.hasAuthority)
                    _Link(label: 'Mở Syllabus', url: syllabus)
                  else
                    Text(syllabus.isEmpty ? 'Chưa có Syllabus.' : syllabus),
                ],
              ),
              _resources(CourseResourceKind.slide, 'Slide'),
              _resources(CourseResourceKind.reference, 'Reference'),
              _Section(
                title: 'Link Meet',
                children: [
                  if (meet.isEmpty)
                    const Text('Chưa có Link Meet.')
                  else
                    _Link(label: 'Mở Link Meet', url: meet),
                ],
              ),
              _Section(
                title: 'Bài tập',
                children: [
                  if (assignments.isEmpty)
                    const Text('Chưa có bài tập.')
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

  Widget _resources(CourseResourceKind kind, String label) {
    final items = course.resources.where((item) => item.kind == kind).toList();
    return _Section(
      title: label,
      children: [
        if (items.isEmpty) Text('Chưa có $label.'),
        for (final item in items) ...[
          if (item.url?.trim().isNotEmpty ?? false)
            _Link(label: item.title, url: item.url!)
          else
            Text(item.title),
          if (item.content?.trim().isNotEmpty ?? false) Text(item.content!),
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
    const error = Center(child: Text('Không thể tải bài tập của môn.'));
    return ref
        .watch(studyDeadlinesProvider(userId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => error,
          data: (result) => result.match((_) => error, builder),
        );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        ...children,
      ],
    ),
  );
}

class _Link extends ConsumerWidget {
  const _Link({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
    icon: const Icon(Icons.open_in_new),
    label: Text(label),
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
  );
}
