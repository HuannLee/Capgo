import 'study_ui.dart';
import '../../domain/pomodoro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../domain/repositories/study_goal_repository.dart';
import '../providers/self_study_providers.dart';
import '../providers/study_deadline_providers.dart';
import '../screens/study_deadline_detail_screen.dart';
import '../screens/exam_review_screen.dart';
import '../screens/pomodoro_screen.dart';
import '../screens/self_study_screen.dart';
import 'practice_widgets.dart';

class Priorities extends ConsumerWidget {
  const Priorities(
    this.user,
    this.now,
    this.add, {
    super.key,
    this.all = false,
  });
  final String user;
  final DateTime now;
  final VoidCallback add;
  final bool all;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(studyGoalsProvider(user));
    final deadlines = ref.watch(studyDeadlinesProvider(user));
    final plans = ref.watch(reviewPlansProvider(user));
    final data = board.valueOrNull ?? const StudyBoard();
    final tasks = data.priorities(
      now,
      deadlines.valueOrNull?.getOrElse((_) => []) ?? [],
      plans.valueOrNull ?? [],
      all: all,
    );
    final loading = board.isLoading || plans.isLoading || deadlines.isLoading;
    final error =
        board.hasError ||
        plans.hasError ||
        deadlines.hasError ||
        (deadlines.valueOrNull?.isLeft() ?? false);
    Future<void> change(StudyTask task, String action) async {
      final repo = ref.read(studyGoalRepositoryProvider);
      try {
        switch (action) {
          case 'pin':
            await repo.pin(user, task.id, !data.pins.contains(task.id));
          case 'done':
            await repo.complete(user, task.source, !task.done);
          case 'delete':
            if (await confirmStudy(context, 'Xóa mục tiêu “${task.title}”?')) {
              await repo.remove(user, task.source);
            }
          case 'edit':
            final title = await studyInput(context, 'Tên mục tiêu', task.title);
            if (title == null || !context.mounted) return;
            final date = await showDatePicker(
              context: context,
              initialDate: task.due,
              firstDate: DateTime(1970),
              lastDate: DateTime(2200),
            );
            if (date == null || !context.mounted) return;
            final time = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.fromDateTime(task.due),
            );
            if (time != null) {
              await repo.addGoal(
                user,
                title,
                id: task.source,
                due: DateTime(
                  date.year,
                  date.month,
                  date.day,
                  time.hour,
                  time.minute,
                ),
              );
            }
        }
        if (context.mounted) ref.invalidate(studyGoalsProvider(user));
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Không cập nhật được. Kiểm tra tên và thử lại.'),
            ),
          );
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!all)
          spreadStudy(
            TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                foregroundColor: context.scheme.onSurface,
              ),
              onPressed: () => openSelfStudy(
                context,
                ({required userId}) => Scaffold(
                  appBar: AppBar(title: const Text('Tất cả công việc')),
                  body: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Priorities(userId, DateTime.now(), add, all: true),
                    ],
                  ),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text('Ưu tiên hôm nay', style: heading)),
                  Icon(Icons.chevron_right, size: 17),
                ],
              ),
            ),
            TextButton(onPressed: add, child: const Text('+ Thêm')),
          ),
        if (loading) const LinearProgressIndicator(),
        if (error)
          TextButton(
            onPressed: () {
              ref.invalidate(studyGoalsProvider(user));
              ref.invalidate(studyDeadlinesProvider(user));
              ref.invalidate(reviewPlansProvider(user));
            },
            child: const Text('Chưa tải đủ công việc. Thử lại'),
          ),
        if (tasks.isEmpty && !loading && !error)
          const Text('Chưa có mục tiêu tự học.'),
        for (final (index, task) in tasks.take(all ? tasks.length : 2).indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: StudyBox(
              Row(
                children: [
                  if (!all)
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.leaf,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        (index + 1).toString().padLeft(2, '0'),
                        style: strong.copyWith(color: context.olive),
                      ),
                    ),
                  if (!all) const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(task.title, style: strong),
                        Text(
                          [
                            if (task.course != null) task.course!,
                            if (all) DateFormat('dd/MM HH:mm').format(task.due),
                            if (all) task.done ? 'Hoàn thành' : task.status,
                            if (!all || task.minutes != null)
                              '${task.minutes ?? PomodoroMode.focus.minutes} phút',
                          ].join(' · '),
                          style: TextStyle(fontSize: 12, color: context.muted),
                        ),
                      ],
                    ),
                  ),
                  if (all && (!task.done || task.personal))
                    PopupMenuButton<String>(
                      icon: Icon(
                        data.pins.contains(task.id)
                            ? Icons.push_pin
                            : Icons.more_vert,
                      ),
                      onSelected: (a) => change(task, a),
                      itemBuilder: (_) => [
                        if (!task.done)
                          PopupMenuItem(
                            value: 'pin',
                            child: Text(
                              data.pins.contains(task.id) ? 'Bỏ ghim' : 'Ghim',
                            ),
                          ),
                        if (task.personal) ...[
                          PopupMenuItem(
                            value: 'done',
                            child: Text(task.done ? 'Mở lại' : 'Hoàn thành'),
                          ),
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Sửa tên và hạn'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Xóa'),
                          ),
                        ],
                      ],
                    ),
                  if (!task.done)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * .30,
                      ),
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: context.coffee,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                        onPressed: () => openSelfStudy(
                          context,
                          ({required userId}) => PomodoroScreen(
                            userId: userId,
                            goalTitle: userId == user ? task.title : null,
                            courseId: userId == user ? task.courseId : null,
                            taskId: userId == user ? task.id : null,
                          ),
                        ),
                        child: Text(
                          task.status == 'Đang làm' ? 'Tiếp tục' : 'Bắt đầu',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              height: 74,
              padding: 12,
              onTap: task.personal
                  ? () => change(task, 'edit')
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => task.exam != null
                            ? ExamReviewScreen(
                                userId: user,
                                initialExamId: task.exam,
                              )
                            : StudyDeadlineDetailScreen(
                                userId: user,
                                deadlineId: task.source,
                              ),
                      ),
                    ),
            ),
          ),
        if (all) TextButton(onPressed: add, child: const Text('Thêm mục tiêu')),
      ],
    );
  }
}

class WeeklyTarget extends ConsumerWidget {
  const WeeklyTarget(this.user, this.total, {super.key});
  final String user;
  final Duration total;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = ref.watch(studyGoalsProvider(user)).valueOrNull?.target;
    final remaining = target == null ? null : Duration(minutes: target) - total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        spreadStudy(
          Text(
            focusTime(total),
            style: heading.copyWith(fontSize: total.inHours > 0 ? 29 : 34),
          ),
          TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: context.muted,
            ),
            child: Text(
              target == null
                  ? 'Đặt mục tiêu tuần'
                  : 'Mục tiêu ${focusTime(Duration(minutes: target))}',
              style: const TextStyle(fontSize: 13),
            ),
            onPressed: () async {
              final text = await studyInput(
                context,
                'Mục tiêu tuần (phút)',
                target?.toString() ?? '',
                numeric: true,
              );
              if (!context.mounted || text == null) return;
              try {
                await ref
                    .read(studyGoalRepositoryProvider)
                    .target(user, int.tryParse(text) ?? 0);
                if (context.mounted) ref.invalidate(studyGoalsProvider(user));
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        e is FormatException
                            ? e.message
                            : 'Không lưu được mục tiêu.',
                      ),
                    ),
                  );
                }
              }
            },
          ),
        ),
        if (remaining != null) ...[
          studyLine(context, total.inSeconds / (target! * 60)),
          Text(
            remaining <= Duration.zero
                ? 'Đã đạt mục tiêu tuần'
                : 'Còn ${focusTime(remaining)} để đạt mục tiêu',
            style: const TextStyle(fontSize: 13),
          ),
        ],
      ],
    );
  }
}
