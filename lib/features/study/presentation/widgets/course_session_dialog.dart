import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/course_session_conflicts.dart';
import '../../domain/entities/course.dart';
import '../../domain/usecases/course_usecases.dart';
import 'course_session_details.dart';

class CourseSessionDialog extends ConsumerStatefulWidget {
  const CourseSessionDialog({
    super.key,
    required this.userId,
    required this.semesterId,
    required this.course,
  });

  final String userId;
  final String semesterId;
  final Course course;

  @override
  ConsumerState<CourseSessionDialog> createState() =>
      _CourseSessionDialogState();
}

class _CourseSessionDialogState extends ConsumerState<CourseSessionDialog> {
  final _form = GlobalKey<FormState>();
  final _conflictKey = GlobalKey();
  late final _classCode = TextEditingController(
    text: widget.course.session?.classCode,
  );
  late final _room = TextEditingController(text: widget.course.session?.room);
  late int _weekday = widget.course.session?.weekday ?? DateTime.monday;
  late int _start =
      widget.course.session?.startMinute ?? 7 * Duration.minutesPerHour;
  late int _end =
      widget.course.session?.endMinute ?? 8 * Duration.minutesPerHour;
  bool _submitted = false;
  bool _saving = false;
  String? _saveError;
  List<CourseSessionConflict> _conflicts = const [];

  @override
  void dispose() {
    _classCode.dispose();
    _room.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool start}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: courseTimeOfDay(start ? _start : _end),
      helpText: start ? 'Chọn giờ bắt đầu' : 'Chọn giờ kết thúc',
      initialEntryMode: TimePickerEntryMode.input,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!mounted || picked == null) return;
    final minutes = picked.hour * Duration.minutesPerHour + picked.minute;
    setState(() {
      _saveError = null;
      _conflicts = const [];
      if (start) {
        _start = minutes;
      } else {
        _end = minutes;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _submitted = true;
      _saveError = null;
      _conflicts = const [];
    });
    if (!_form.currentState!.validate() ||
        SaveCourseSessionUseCase.validateTimeRange(_start, _end) != null) {
      return;
    }
    setState(() => _saving = true);
    try {
      await sl<SaveCourseSessionUseCase>()(
        userId: widget.userId,
        semesterId: widget.semesterId,
        courseId: widget.course.id,
        session: CourseSession(
          classCode: _classCode.text,
          weekday: _weekday,
          startMinute: _start,
          endMinute: _end,
          room: _room.text,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on CourseSessionConflicts catch (error) {
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      setState(() {
        _saving = false;
        _conflicts = error.conflicts;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final errorContext = _conflictKey.currentContext;
        if (errorContext != null) Scrollable.ensureVisible(errorContext);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = 'Không lưu được lịch học. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    final canEdit = !_saving && userId == widget.userId;
    final timeError = _submitted
        ? SaveCourseSessionUseCase.validateTimeRange(_start, _end)
        : null;
    final theme = Theme.of(context);
    final errorStyle = TextStyle(color: theme.colorScheme.error);
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: const Text('Xếp lớp'),
        scrollable: true,
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(widget.course.name, style: theme.textTheme.titleMedium),
              Text(widget.course.code, style: theme.textTheme.bodyMedium),
              TextFormField(
                controller: _classCode,
                enabled: canEdit,
                decoration: const InputDecoration(labelText: 'Mã lớp'),
                validator: SaveCourseSessionUseCase.validateClassCode,
              ),
              DropdownButtonFormField<int>(
                initialValue: _weekday,
                isExpanded: true,
                itemHeight: null,
                decoration: const InputDecoration(labelText: 'Thứ trong tuần'),
                items: [
                  for (final day in courseWeekdays.entries)
                    DropdownMenuItem(value: day.key, child: Text(day.value)),
                ],
                onChanged: canEdit
                    ? (value) => setState(() {
                        _weekday = value!;
                        _saveError = null;
                        _conflicts = const [];
                      })
                    : null,
              ),
              if (_conflicts.isNotEmpty) _buildConflictNotice(context),
              OutlinedButton.icon(
                onPressed: canEdit ? () => _pickTime(start: true) : null,
                icon: const Icon(Icons.schedule_outlined),
                label: Text(
                  'Giờ bắt đầu: ${formatCourseTime(context, _start)}',
                  textAlign: TextAlign.center,
                ),
              ),
              OutlinedButton.icon(
                onPressed: canEdit ? () => _pickTime(start: false) : null,
                icon: const Icon(Icons.schedule_outlined),
                label: Text(
                  'Giờ kết thúc: ${formatCourseTime(context, _end)}',
                  textAlign: TextAlign.center,
                ),
              ),
              if (timeError != null) Text(timeError, style: errorStyle),
              TextFormField(
                controller: _room,
                enabled: canEdit,
                decoration: const InputDecoration(
                  labelText: 'Phòng học',
                  helperText: 'Không bắt buộc',
                ),
              ),
              if (_saveError != null) Text(_saveError!, style: errorStyle),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: canEdit ? _save : null,
            child: Text(_saving ? 'Đang lưu…' : 'Lưu'),
          ),
        ],
      ),
    );
  }

  Widget _buildConflictNotice(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      key: _conflictKey,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border.all(color: theme.colorScheme.error, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              spacing: 8,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: theme.colorScheme.error,
                ),
                Expanded(
                  child: Text(
                    'Trùng giờ với',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            for (final conflict in _conflicts)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(conflict.courseName, style: theme.textTheme.titleSmall),
                  Text(
                    '${courseWeekdays[_weekday]} · '
                    '${formatCourseTime(context, conflict.startMinute)}–'
                    '${formatCourseTime(context, conflict.endMinute)}',
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
