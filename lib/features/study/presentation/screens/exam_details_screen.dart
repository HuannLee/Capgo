import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/exam.dart';
import '../../domain/usecases/exam_usecases.dart';
import '../widgets/course_session_details.dart';

class ExamDetailsScreen extends ConsumerStatefulWidget {
  const ExamDetailsScreen({
    super.key,
    required this.userId,
    required this.semesterId,
    required this.examId,
  });

  final String userId;
  final String semesterId;
  final String examId;

  @override
  ConsumerState<ExamDetailsScreen> createState() => _ExamDetailsScreenState();
}

class _ExamDetailsScreenState extends ConsumerState<ExamDetailsScreen> {
  late Future<ExamProfile?> _profile = _load();
  final _checklistForm = GlobalKey<FormState>();
  final _title = TextEditingController();
  bool _savingChecklist = false;
  String? _checklistError;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<ExamProfile?> _load() => sl<GetExamDetailsUseCase>()(
        userId: widget.userId,
        semesterId: widget.semesterId,
        examId: widget.examId,
      );

  void _retry() {
    final profile = _load();
    setState(() {
      _profile = profile;
    });
  }

  Future<void> _saveChecklist(
    Future<void> Function() save, {
    bool clearTitle = false,
  }) async {
    if (_savingChecklist ||
        ref.read(authControllerProvider).user?.id != widget.userId) {
      return;
    }
    setState(() {
      _savingChecklist = true;
      _checklistError = null;
    });
    try {
      await save();
      if (!mounted) return;
      if (clearTitle) _title.clear();
      _retry();
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _checklistError = 'Không lưu được checklist. Vui lòng thử lại.',
      );
    } finally {
      if (mounted) setState(() => _savingChecklist = false);
    }
  }

  void _addItem() {
    if (!_checklistForm.currentState!.validate()) return;
    _saveChecklist(
      () => sl<ManageExamChecklistUseCase>().add(
        userId: widget.userId,
        semesterId: widget.semesterId,
        examId: widget.examId,
        title: _title.text,
      ),
      clearTitle: true,
    );
  }

  void _setCompleted(int index, bool completed) {
    _saveChecklist(
      () => sl<ManageExamChecklistUseCase>().setCompleted(
        userId: widget.userId,
        semesterId: widget.semesterId,
        examId: widget.examId,
        index: index,
        completed: completed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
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
          'Chi tiết lịch thi',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: userId == widget.userId
          ? FutureBuilder<ExamProfile?>(
              future: _profile,
              builder: (context, snapshot) {
                final loading =
                    snapshot.connectionState != ConnectionState.done;
                if (loading && !snapshot.hasData) {
                  return Center(
                    child: CircularProgressIndicator(color: primary),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Không tải được chi tiết lịch thi.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: secondaryText,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: _retry,
                            style: TextButton.styleFrom(
                              foregroundColor: primary,
                            ),
                            child: const Text(
                              'Thử lại',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final profile = snapshot.data;
                return profile == null
                    ? Center(
                        child: Text(
                          'Không tìm thấy buổi thi.',
                          style: TextStyle(fontSize: 14, color: secondaryText),
                        ),
                      )
                    : _buildProfile(
                        context,
                        profile,
                        canEdit: !loading && !_savingChecklist,
                      );
              },
            )
          : Center(
              child: Text(
                'Đăng nhập để xem chi tiết lịch thi.',
                style: TextStyle(fontSize: 14, color: secondaryText),
              ),
            ),
    );
  }

  Widget _buildProfile(
    BuildContext context,
    ExamProfile profile, {
    required bool canEdit,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final successColor = isDark ? const Color(0xFFAEC493) : AppColors.success;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final startsAt = profile.exam.startsAt.toLocal();
    final minutes = startsAt.hour * Duration.minutesPerHour + startsAt.minute;
    final details = profile.details;
    final fields = <String, String?>{
      'Số báo danh / Số ghế': details.seatNumber,
      'Thời lượng': details.durationMinutes == null
          ? null
          : '${details.durationMinutes} phút',
      'Tỷ trọng điểm': details.weightPercent == null
          ? null
          : '${details.weightPercent}%',
      'Hình thức thi': details.format,
      'Loại kỳ thi': details.type,
    };

    final totalChecklist = details.checklist.length;
    final completedChecklist =
        details.checklist.where((item) => item.completed).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Hero Exam Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: warmFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                profile.exam.courseName,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _ExamField(
                            label: 'Ngày thi',
                            value: MaterialLocalizations.of(
                              context,
                            ).formatCompactDate(startsAt),
                            textPrimary: textPrimary,
                            secondaryText: secondaryText,
                            icon: Icons.calendar_today_outlined,
                            iconColor: primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ExamField(
                            label: 'Giờ thi',
                            value: formatCourseTime(context, minutes),
                            textPrimary: textPrimary,
                            secondaryText: secondaryText,
                            icon: Icons.schedule_rounded,
                            iconColor: primary,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: dividerColor,
                      ),
                    ),
                    _ExamField(
                      label: 'Phòng thi',
                      value: details.room,
                      textPrimary: textPrimary,
                      secondaryText: secondaryText,
                      icon: Icons.location_on_outlined,
                      iconColor: primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Exam Details Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Thông tin buổi thi',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < fields.entries.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: dividerColor,
                    ),
                  ),
                _ExamField(
                  label: fields.entries.elementAt(i).key,
                  value: fields.entries.elementAt(i).value,
                  textPrimary: textPrimary,
                  secondaryText: secondaryText,
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Study Topics Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Chủ đề ôn thi',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _examValue(details.topics),
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: textPrimary,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Checklist Card
        Material(
          color: surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _checklistForm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(
                        'Checklist ôn thi',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      if (totalChecklist > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: completedChecklist == totalChecklist
                                ? AppColors.success.withValues(
                                    alpha: isDark ? 0.22 : 0.14,
                                  )
                                : primary.withValues(
                                    alpha: isDark ? 0.18 : 0.12,
                                  ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$completedChecklist/$totalChecklist việc đã hoàn thành',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: completedChecklist == totalChecklist
                                  ? successColor
                                  : primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (totalChecklist > 0) ...[
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: completedChecklist / totalChecklist,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(999),
                      backgroundColor: softFill,
                      valueColor: AlwaysStoppedAnimation(
                        completedChecklist == totalChecklist
                            ? successColor
                            : primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  if (details.checklist.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Chưa có việc nào.',
                        style: TextStyle(fontSize: 13, color: secondaryText),
                      ),
                    )
                  else
                    for (final (index, item) in details.checklist.indexed)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: primary,
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: item.completed ? secondaryText : textPrimary,
                            decoration: item.completed
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        value: item.completed,
                        onChanged: canEdit
                            ? (value) => _setCompleted(index, value!)
                            : null,
                      ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _title,
                    enabled: canEdit,
                    style: TextStyle(fontSize: 14, color: textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Tên việc',
                      labelStyle: TextStyle(fontSize: 13, color: secondaryText),
                      filled: true,
                      fillColor: softFill,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: primary, width: 1.5),
                      ),
                    ),
                    validator: ManageExamChecklistUseCase.validateTitle,
                    onFieldSubmitted: canEdit ? (_) => _addItem() : null,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: canEdit ? _addItem : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: primary,
                      side: BorderSide(color: primary.withValues(alpha: 0.5)),
                      minimumSize: const Size(double.infinity, 44),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Thêm việc',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (_checklistError case final error?) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(
                          alpha: isDark ? 0.2 : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.danger.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        error,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String _examValue(String? value) {
  final text = value?.trim();
  return text == null || text.isEmpty ? 'Chưa cập nhật' : text;
}

class _ExamField extends StatelessWidget {
  const _ExamField({
    required this.label,
    required this.value,
    required this.textPrimary,
    required this.secondaryText,
    this.icon,
    this.iconColor,
  });

  final String label;
  final String? value;
  final Color textPrimary;
  final Color secondaryText;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13.5, color: iconColor ?? secondaryText),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: secondaryText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          _examValue(value),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
      ],
    );
  }
}