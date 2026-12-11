import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/study_deadline.dart';
import '../providers/study_deadline_providers.dart';
import '../study_file_actions.dart';
import '../study_deadline_labels.dart';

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
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết bài tập')),
      body: userId != widget.userId
          ? const Center(child: Text('Bài tập không thuộc tài khoản hiện tại.'))
          : ref
                .watch(studyDeadlineDetailProvider(_key))
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) =>
                      const Center(child: Text('Không thể tải bài tập.')),
                  data: (result) => result.match(
                    (failure) => Center(child: Text(failure.message)),
                    _content,
                  ),
                ),
    );
  }

  Widget _content(StudyDeadline deadline) {
    final status = deadline.statusAt(DateTime.now());
    final instructorPath = deadline.instructorFilePath;
    final instructorUrl = deadline.instructorFileUrl;
    final submissionPath = deadline.submissionPath;
    final submissionUrl = deadline.submissionUrl;
    final description = deadline.description?.trim();
    final theme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PaperCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(deadline.title, style: theme.titleLarge),
              Text(deadline.courseName),
              Text('Hạn nộp ${deadline.formattedDue}'),
              Text(status.label),
              const SizedBox(height: 16),
              Text('Yêu cầu bài tập', style: theme.titleMedium),
              Text(
                description == null || description.isEmpty
                    ? 'Chưa có yêu cầu bài tập.'
                    : description,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Tài liệu giảng viên', style: theme.titleMedium),
        if ((instructorPath?.isNotEmpty ?? false) ||
            (instructorUrl?.isNotEmpty ?? false))
          OutlinedButton.icon(
            icon: const Icon(Icons.open_in_new),
            label: const Text('Mở tài liệu giảng viên'),
            onPressed: () => _open(
              () => ref
                  .read(studyFileActionsProvider)
                  .openInstructorFile(instructorPath, instructorUrl),
              missing: 'Tài liệu chưa được tải về thiết bị.',
            ),
          )
        else
          const Text('Chưa có tài liệu giảng viên.'),
        const SizedBox(height: 16),
        Text('Bài nộp', style: theme.titleMedium),
        if (deadline.submissionName case final name?) Text(name),
        if (submissionPath != null) ...[
          const Text('Chờ đồng bộ'),
          OutlinedButton.icon(
            icon: const Icon(Icons.description_outlined),
            label: const Text('Mở file đã nộp'),
            onPressed: () => _open(
              () => ref
                  .read(studyFileActionsProvider)
                  .openSubmission(submissionPath),
              missing: 'Không tìm thấy file đã nộp trên thiết bị.',
            ),
          ),
        ] else if (status == DeadlineStatus.submitted && submissionUrl != null)
          OutlinedButton(
            onPressed: () => _open(
              () => ref.read(studyFileActionsProvider).openLink(submissionUrl),
              missing: 'Không tìm thấy file đã nộp.',
            ),
            child: const Text('Mở file đã nộp'),
          )
        else if (status != DeadlineStatus.submitted)
          FilledButton.icon(
            icon: const Icon(Icons.attach_file),
            label: Text(_working ? 'Đang xử lý…' : 'Chọn file để nộp'),
            onPressed: _working ? null : _pickAndSubmit,
          )
        else if (deadline.submissionName == null)
          const Text('Chưa có thông tin file nộp.'),
      ],
    );
  }

  Future<void> _pickAndSubmit() async {
    setState(() => _working = true);
    try {
      final file = await ref.read(studyFileActionsProvider).pickSubmission();
      if (!mounted || file == null || !_ownsRoute) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Xác nhận nộp bài'),
          content: Text(file.name),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Nộp bài'),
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
