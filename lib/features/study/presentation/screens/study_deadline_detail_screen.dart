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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Chi tiết bài tập',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: userId != widget.userId
          ? Center(
              child: Text(
                'Bài tập không thuộc tài khoản hiện tại.',
                style: TextStyle(fontSize: 14, color: secondaryText),
              ),
            )
          : ref
                .watch(studyDeadlineDetailProvider(_key))
                .when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: primary),
                  ),
                  error: (_, _) => Center(
                    child: Text(
                      'Không thể tải bài tập.',
                      style: TextStyle(fontSize: 14, color: secondaryText),
                    ),
                  ),
                  data: (result) => result.match(
                    (failure) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          failure.message,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, color: secondaryText),
                        ),
                      ),
                    ),
                    _content,
                  ),
                ),
    );
  }

  Widget _content(StudyDeadline deadline) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final successColor = isDark ? AppColors.sage : AppColors.success;
    final successBg = isDark
        ? AppColors.success.withValues(alpha: 0.22)
        : AppColors.successSurface;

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

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        // Hero Assignment Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: warmFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: borderColor),
                    ),
                    child: Text(
                      deadline.courseName,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSubmitted
                          ? successBg
                          : primary.withValues(alpha: isDark ? 0.2 : 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      status.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isSubmitted ? successColor : primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                deadline.title,
                style: TextStyle(
                  fontSize: 18.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.25,
                  height: 1.3,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 16,
                      color: primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Hạn nộp ${deadline.formattedDue}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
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

        const SizedBox(height: 14),

        // Requirements Card
        _DetailSectionCard(
          title: 'Yêu cầu bài tập',
          icon: Icons.assignment_outlined,
          surface: surface,
          softFill: softFill,
          borderColor: borderColor,
          primary: primary,
          textPrimary: textPrimary,
          child: Text(
            description == null || description.isEmpty
                ? 'Chưa có yêu cầu bài tập.'
                : description,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: description == null || description.isEmpty
                  ? secondaryText
                  : textPrimary,
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Instructor Material Card
        _DetailSectionCard(
          title: 'Tài liệu giảng viên',
          icon: Icons.folder_open_outlined,
          surface: surface,
          softFill: softFill,
          borderColor: borderColor,
          primary: primary,
          textPrimary: textPrimary,
          child: hasInstructorFile
              ? SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: primary,
                      backgroundColor: softFill,
                      side: BorderSide(color: borderColor),
                      minimumSize: const Size(double.infinity, 44),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text(
                      'Mở tài liệu giảng viên',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => _open(
                      () => ref
                          .read(studyFileActionsProvider)
                          .openInstructorFile(instructorPath, instructorUrl),
                      missing: 'Tài liệu chưa được tải về thiết bị.',
                    ),
                  ),
                )
              : Text(
                  'Chưa có tài liệu giảng viên.',
                  style: TextStyle(fontSize: 13.5, color: secondaryText),
                ),
        ),

        const SizedBox(height: 12),

        // Submission Card
        _DetailSectionCard(
          title: 'Bài nộp',
          icon: Icons.upload_file_outlined,
          surface: surface,
          softFill: softFill,
          borderColor: borderColor,
          primary: primary,
          textPrimary: textPrimary,
          trailing: submissionPath != null
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: isDark ? 0.2 : 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Chờ đồng bộ',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (deadline.submissionName case final name?) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor, width: 0.9),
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
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
                const SizedBox(height: 12),
              ],
              if (submissionPath != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    side: BorderSide(color: primary.withValues(alpha: 0.5)),
                    minimumSize: const Size(double.infinity, 44),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: const Text(
                    'Mở file đã nộp',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => _open(
                    () => ref
                        .read(studyFileActionsProvider)
                        .openSubmission(submissionPath),
                    missing: 'Không tìm thấy file đã nộp trên thiết bị.',
                  ),
                )
              else if (isSubmitted && submissionUrl != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    side: BorderSide(color: primary.withValues(alpha: 0.5)),
                    minimumSize: const Size(double.infinity, 44),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: const Text(
                    'Mở file đã nộp',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => _open(
                    () => ref
                        .read(studyFileActionsProvider)
                        .openLink(submissionUrl),
                    missing: 'Không tìm thấy file đã nộp.',
                  ),
                )
              else if (!isSubmitted)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: primaryOnFill,
                    minimumSize: const Size(double.infinity, 48),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.attach_file_rounded, size: 19),
                  label: Text(
                    _working ? 'Đang xử lý…' : 'Chọn file để nộp',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: _working ? null : _pickAndSubmit,
                )
              else if (deadline.submissionName == null)
                Text(
                  'Chưa có thông tin file nộp.',
                  style: TextStyle(fontSize: 13.5, color: secondaryText),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickAndSubmit() async {
    setState(() => _working = true);
    try {
      final file = await ref.read(studyFileActionsProvider).pickSubmission();
      if (!mounted || file == null || !_ownsRoute) return;

      final isDark = Theme.of(context).brightness == Brightness.dark;
      final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
      final softFill =
          isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
      final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
      final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
      final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
      final textPrimary =
          isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
      final secondaryText =
          isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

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
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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

class _DetailSectionCard extends StatelessWidget {
  const _DetailSectionCard({
    required this.title,
    required this.icon,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.textPrimary,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color textPrimary;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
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
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}