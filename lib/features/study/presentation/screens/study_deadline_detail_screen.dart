import '../widgets/assignment_ui.dart';
import '../../../../core/widgets/paper_card.dart';
import 'pomodoro_screen.dart';
import 'assignment_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/study_deadline.dart';
import '../providers/study_deadline_providers.dart';
import '../study_deadline_labels.dart';
import '../study_file_actions.dart';

class StudyDeadlineDetailScreen extends ConsumerStatefulWidget {
  const StudyDeadlineDetailScreen({
    super.key,
    required this.userId,
    required this.deadlineId,
  });

  final String userId;
  final String deadlineId;

  @override
  ConsumerState<StudyDeadlineDetailScreen> createState() =>
      _StudyDeadlineDetailScreenState();
}

class _StudyDeadlineDetailScreenState
    extends ConsumerState<StudyDeadlineDetailScreen> {
  bool _working = false;
  (String, String) get _key => (widget.userId, widget.deadlineId);

  @override
  Widget build(BuildContext context) {
    Widget page(Widget child) => Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar('Chi tiết bài tập'),
      body: Center(child: child),
    );
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    if (userId != widget.userId) {
      return page(const Text('Bài tập không thuộc tài khoản hiện tại.'));
    }
    Widget retry(String message) => page(
      TextButton(
        onPressed: () => ref.invalidate(studyDeadlineDetailProvider(_key)),
        child: Text('$message Thử lại'),
      ),
    );
    return ref
        .watch(studyDeadlineDetailProvider(_key))
        .when(
          loading: () => page(const CircularProgressIndicator()),
          error: (_, _) => retry('Không thể tải bài tập.'),
          data: (r) => r.match((failure) => retry(failure.message), _content),
        );
  }

  Widget _content(StudyDeadline deadline) {
    final status = deadline.statusAt(DateTime.now());
    final isSubmitted = status == DeadlineStatus.submitted;
    final instructorPath = deadline.instructorFilePath;
    final instructorUrl = deadline.instructorFileUrl;
    final submissionPath = deadline.submissionPath;
    final submissionUrl = deadline.submissionUrl;
    final description = deadline.description?.trim();
    final hasInstructorFile =
        (instructorPath?.isNotEmpty ?? false) ||
        (instructorUrl?.isNotEmpty ?? false);
    final personal = deadline.personal;
    final pending = !personal && submissionPath != null && !deadline.confirmed;
    final now = DateTime.now();
    final urgent =
        !isSubmitted &&
        (DateUtils.isSameDay(deadline.dueAt, now) ||
            deadline.dueAt.isBefore(now));
    final source = instructorPath?.isNotEmpty == true
        ? instructorPath
        : instructorUrl;
    final filename = Uri.tryParse(source ?? '')?.pathSegments.lastOrNull;
    void openSubmission() {
      if (submissionPath != null) {
        _open(
          () =>
              ref.read(studyFileActionsProvider).openSubmission(submissionPath),
          missing: 'Không tìm thấy file đã nộp trên thiết bị.',
        );
      } else if (submissionUrl != null) {
        _open(
          () => ref.read(studyFileActionsProvider).openLink(submissionUrl),
          missing: 'Không tìm thấy file đã nộp.',
        );
      }
    }

    final canOpen =
        submissionPath != null || isSubmitted && submissionUrl != null;
    return Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar(
        'Chi tiết bài tập',
        actions: [
          if (personal)
            PopupMenuButton<String>(
              enabled: !_working,
              icon: const Icon(Icons.more_horiz),
              onSelected: (a) {
                if (a == 'edit') {
                  editAssignment(context, widget.userId, item: deadline);
                } else {
                  _change(PersonalAction.delete);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                PopupMenuItem(value: 'delete', child: Text('Xóa')),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.cream,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.school_outlined,
                            color: context.coffee,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              deadline.courseName,
                              style: strong.copyWith(color: context.coffee),
                            ),
                          ),
                        ],
                      ),
                      DeadlineBadge(deadline, now, showSync: false),
                    ],
                  ),
                  if (pending)
                    Text(
                      'Chờ đồng bộ',
                      style: strong.copyWith(color: context.coffee),
                    ),
                  const SizedBox(height: 16),
                  Text(deadline.title, style: strong.copyWith(fontSize: 22)),
                  const Divider(height: 30),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        color: urgent ? context.urgent : context.coffee,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              personal ? 'Hạn hoàn thành' : 'Hạn nộp',
                              style: TextStyle(
                                color: context.muted,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              deadline.formattedDue,
                              style: strong.copyWith(
                                fontSize: 16,
                                color: urgent ? context.urgent : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            sectionTitle('Yêu cầu bài tập'),
            PaperCard(
              child: Text(
                description == null || description.isEmpty
                    ? 'Chưa có yêu cầu bài tập.'
                    : description,
                style: const TextStyle(height: 1.6),
              ),
            ),
            if (hasInstructorFile) ...[
              const SizedBox(height: 8),
              StudyFileRow(
                filename?.isNotEmpty == true ? filename! : 'Tệp đính kèm',
                source: source,
                meta: personal ? 'Mở file đính kèm' : 'Mở tài liệu giảng viên',
                onTap: () => _open(
                  () => deadline.personal
                      ? ref
                            .read(studyFileActionsProvider)
                            .openSubmission(instructorPath!)
                      : ref
                            .read(studyFileActionsProvider)
                            .openInstructorFile(instructorPath, instructorUrl),
                  missing: 'Tài liệu chưa được tải về thiết bị.',
                ),
              ),
            ] else if (!personal)
              const Text('Chưa có tài liệu giảng viên.'),
            sectionTitle(personal ? 'Bài làm của bạn' : 'Bài nộp'),
            if (canOpen || deadline.submissionName != null)
              StudyFileRow(
                deadline.submissionName ?? 'Bài làm',
                source: submissionPath ?? submissionUrl,
                meta: canOpen
                    ? 'Mở file đã nộp'
                    : 'Chưa có thông tin file nộp.',
                onTap: canOpen ? openSubmission : null,
              )
            else if (!personal)
              Text(
                isSubmitted
                    ? 'Chưa có thông tin file nộp.'
                    : 'Chưa chọn tệp để nộp.',
              ),
            if (deadline.lateCompletion)
              Text(deadline.personal ? 'Hoàn thành muộn' : 'Nộp muộn'),
            if (deadline.confirmed) const Text('Máy chủ đã xác nhận nộp bài.'),
            if (isSubmitted && !deadline.personal && !deadline.confirmed)
              const Text('Chưa có xác nhận từ máy chủ.'),
            if (personal)
              Text(
                'Đánh dấu hoàn thành chỉ cập nhật tiến độ cá nhân trong CapGo.',
                style: TextStyle(color: context.muted, fontSize: 13),
              ),
            Wrap(
              spacing: 8,
              children: [
                if (!isSubmitted)
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PomodoroScreen(
                          userId: widget.userId,
                          courseId: deadline.courseId,
                          goalTitle: deadline.title,
                          taskId: 'd:${deadline.id}',
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.timer_outlined),
                    label: const Text('Bắt đầu tập trung'),
                  ),
                if (personal && deadline.status == DeadlineStatus.todo)
                  OutlinedButton(
                    onPressed: _working
                        ? null
                        : () => _change(PersonalAction.start),
                    child: const Text('Bắt đầu làm'),
                  ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (personal)
            StudyAction(
              _working
                  ? 'Đang xử lý…'
                  : isSubmitted
                  ? 'Mở lại'
                  : 'Đánh dấu hoàn thành',
              _working
                  ? null
                  : () => _change(
                      isSubmitted
                          ? PersonalAction.reopen
                          : PersonalAction.complete,
                    ),
              icon: isSubmitted ? Icons.undo : Icons.check,
            )
          else if (!isSubmitted)
            StudyAction(
              _working ? 'Đang xử lý…' : 'Chọn file để nộp',
              _working ? null : _pickAndSubmit,
              icon: Icons.attach_file,
            )
          else if (canOpen)
            StudyAction('Xem bài nộp', openSubmission, icon: Icons.open_in_new),
        ],
      ),
    );
  }

  Future<void> _change(PersonalAction action) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      final deleting = action == PersonalAction.delete;
      if (deleting &&
          await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Xóa bài tập cá nhân?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Hủy'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Xóa'),
                    ),
                  ],
                ),
              ) !=
              true) {
        return;
      }
      if (!mounted || !_ownsRoute) return;
      await ref
          .read(deadlineRepositoryProvider)
          .changePersonal(widget.userId, widget.deadlineId, action);
      if (!mounted) return;
      ref.invalidate(studyDeadlinesProvider(widget.userId));
      if (deleting) {
        Navigator.pop(context);
      } else {
        ref.invalidate(studyDeadlineDetailProvider(_key));
      }
    } catch (_) {
      if (mounted) _message('Không thể cập nhật bài tập. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _pickAndSubmit() async {
    if (_working) return;
    setState(() => _working = true);
    try {
      final file = await ref.read(studyFileActionsProvider).pickSubmission();
      if (!mounted || file == null || !_ownsRoute) return;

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

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: borderColor),
          ),
          title: Text(
            'Xác nhận nộp bài',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'File sẽ được lưu trên thiết bị. Chưa có xác nhận từ máy chủ.',
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.insert_drive_file_outlined,
                        size: 18,
                        color: primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          file.name,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              style: TextButton.styleFrom(foregroundColor: secondaryText),
              child: const Text(
                'Hủy',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: primaryOnFill,
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Nộp bài',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true || !_ownsRoute) return;
      final result = await ref
          .read(deadlineRepositoryProvider)
          .submit(widget.userId, widget.deadlineId, file);
      if (!mounted) return;
      result.match((failure) => _message(failure.message), (_) {
        ref.invalidate(studyDeadlineDetailProvider(_key));
        ref.invalidate(studyDeadlinesProvider(widget.userId));
        _message('Đã lưu bài nộp trên thiết bị.');
      });
    } on Exception {
      if (mounted) _message('Không thể chọn hoặc lưu file. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  bool get _ownsRoute =>
      ref.read(authControllerProvider).user?.id == widget.userId;

  Future<void> _open(
    Future<StudyOpenResult> Function() action, {
    required String missing,
  }) async {
    StudyOpenResult result;
    try {
      result = await action();
    } on Exception {
      result = StudyOpenResult.failed;
    }
    if (!mounted || !_ownsRoute || result == StudyOpenResult.opened) return;
    _message(switch (result) {
      StudyOpenResult.offline => 'Đang offline và tài liệu chưa được tải.',
      StudyOpenResult.missing => missing,
      _ => 'Không thể mở tệp hoặc liên kết.',
    });
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}
