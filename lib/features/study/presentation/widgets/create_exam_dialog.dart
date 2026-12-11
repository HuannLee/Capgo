import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/exam.dart';
import '../../domain/usecases/exam_usecases.dart';
import 'course_session_details.dart';

class CreateExamDialog extends ConsumerStatefulWidget {
  const CreateExamDialog({
    super.key,
    required this.userId,
    required this.semesterId,
    required this.courses,
  });

  final String userId;
  final String semesterId;
  final List<Course> courses;

  @override
  ConsumerState<CreateExamDialog> createState() => _CreateExamDialogState();
}

class _CreateExamDialogState extends ConsumerState<CreateExamDialog> {
  final _form = GlobalKey<FormState>();
  String? _courseId;
  DateTime? _date;
  int? _minuteOfDay;
  String? _type;
  String? _room;
  String? _seatNumber;
  int? _duration;
  int? _weight;
  String? _format;
  String? _topics;
  String? _checklist;
  bool _saving = false;
  String? _saveError;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await sl<CreateExamUseCase>()(
        userId: widget.userId,
        semesterId: widget.semesterId,
        courseId: _courseId,
        date: _date,
        minuteOfDay: _minuteOfDay,
        details: ExamDetails(
          type: _type,
          room: _room,
          seatNumber: _seatNumber,
          durationMinutes: _duration,
          weightPercent: _weight,
          format: _format,
          topics: _topics,
          checklist: ExamChecklistItem.fromLines(_checklist ?? ''),
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = 'Không lưu được lịch thi. Vui lòng thử lại.';
      });
    }
  }

  Widget _optionalText(
    String label,
    ValueChanged<String?> onSaved, {
    required bool enabled,
    int lines = 1,
  }) => TextFormField(
    enabled: enabled,
    decoration: InputDecoration(labelText: label),
    minLines: lines,
    maxLines: lines,
    onSaved: (value) {
      final text = value?.trim() ?? '';
      onSaved(text.isEmpty ? null : text);
    },
  );

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    final canEdit = !_saving && userId == widget.userId;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: const Text('Thêm lịch thi'),
        scrollable: true,
        content: Form(
          key: _form,
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Môn thi'),
                  items: [
                    for (final course in widget.courses)
                      DropdownMenuItem(
                        value: course.id,
                        child: Text(
                          '${course.code} · ${course.name}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: canEdit ? (_) {} : null,
                  validator: CreateExamUseCase.validateCourse,
                  onSaved: (value) => _courseId = value,
                ),
                _ExamPickerField<DateTime>(
                  label: 'Ngày thi',
                  enabled: canEdit,
                  validator: CreateExamUseCase.validateDate,
                  onSaved: (value) => _date = value,
                  format: MaterialLocalizations.of(context).formatCompactDate,
                  pick: (selected) => showDatePicker(
                    context: context,
                    initialDate: selected ?? DateTime.now(),
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2200),
                  ),
                ),
                _ExamPickerField<int>(
                  label: 'Giờ thi',
                  enabled: canEdit,
                  validator: CreateExamUseCase.validateTime,
                  onSaved: (value) => _minuteOfDay = value,
                  format: (minutes) => formatCourseTime(context, minutes),
                  pick: (selected) async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: courseTimeOfDay(
                        selected ?? 8 * Duration.minutesPerHour,
                      ),
                      builder: (context, child) => MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(alwaysUse24HourFormat: true),
                        child: child!,
                      ),
                    );
                    return picked == null
                        ? null
                        : picked.hour * Duration.minutesPerHour + picked.minute;
                  },
                ),
                Text(
                  'Thông tin bổ sung',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                _optionalText(
                  'Loại kỳ thi',
                  (value) => _type = value,
                  enabled: canEdit,
                ),
                _optionalText(
                  'Phòng thi',
                  (value) => _room = value,
                  enabled: canEdit,
                ),
                _optionalText(
                  'Số báo danh',
                  (value) => _seatNumber = value,
                  enabled: canEdit,
                ),
                TextFormField(
                  enabled: canEdit,
                  decoration: const InputDecoration(
                    labelText: 'Thời lượng (phút)',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final text = value!.trim();
                    return text.isNotEmpty &&
                            (int.tryParse(text, radix: 10) ?? 0) <= 0
                        ? 'Nhập số phút nguyên dương.'
                        : null;
                  },
                  onSaved: (value) =>
                      _duration = int.tryParse(value!.trim(), radix: 10),
                ),
                TextFormField(
                  enabled: canEdit,
                  decoration: const InputDecoration(
                    labelText: 'Tỷ trọng điểm (%)',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final text = value!.trim();
                    final weight = int.tryParse(text, radix: 10);
                    return text.isNotEmpty &&
                            (weight == null || weight < 0 || weight > 100)
                        ? 'Nhập tỷ trọng điểm từ 0 đến 100.'
                        : null;
                  },
                  onSaved: (value) =>
                      _weight = int.tryParse(value!.trim(), radix: 10),
                ),
                _optionalText(
                  'Hình thức thi',
                  (value) => _format = value,
                  enabled: canEdit,
                ),
                _optionalText(
                  'Chủ đề ôn tập',
                  (value) => _topics = value,
                  enabled: canEdit,
                  lines: 2,
                ),
                _optionalText(
                  'Checklist chuẩn bị',
                  (value) => _checklist = value,
                  enabled: canEdit,
                  lines: 2,
                ),
                if (_saveError != null)
                  Text(
                    _saveError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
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
}

class _ExamPickerField<T extends Object> extends FormField<T> {
  _ExamPickerField({
    required String label,
    required super.enabled,
    required String Function(T) format,
    required Future<T?> Function(T?) pick,
    required super.validator,
    required super.onSaved,
  }) : super(
         builder: (field) => Column(
           crossAxisAlignment: CrossAxisAlignment.stretch,
           children: [
             OutlinedButton(
               onPressed: enabled
                   ? () async {
                       final selected = await pick(field.value);
                       if (field.mounted && selected != null) {
                         field.didChange(selected);
                       }
                     }
                   : null,
               child: Text(
                 field.value == null
                     ? label
                     : '$label · ${format(field.value!)}',
               ),
             ),
             if (field.errorText case final error?)
               Text(
                 error,
                 style: TextStyle(
                   color: Theme.of(field.context).colorScheme.error,
                 ),
               ),
           ],
         ),
       );
}
