import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/paper_card.dart';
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
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết lịch thi')),
      body: userId == widget.userId
          ? FutureBuilder<ExamProfile?>(
              future: _profile,
              builder: (context, snapshot) {
                final loading =
                    snapshot.connectionState != ConnectionState.done;
                if (loading && !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Không tải được chi tiết lịch thi.'),
                        TextButton(
                          onPressed: _retry,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  );
                }
                final profile = snapshot.data;
                return profile == null
                    ? const Center(child: Text('Không tìm thấy buổi thi.'))
                    : _buildProfile(
                        context,
                        profile,
                        canEdit: !loading && !_savingChecklist,
                      );
              },
            )
          : const Center(child: Text('Đăng nhập để xem chi tiết lịch thi.')),
    );
  }

  Widget _buildProfile(
    BuildContext context,
    ExamProfile profile, {
    required bool canEdit,
  }) {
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
    final theme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PaperCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(profile.exam.courseName, style: theme.titleLarge),
              const Divider(height: 1),
              Wrap(
                spacing: 24,
                runSpacing: 8,
                children: [
                  _ExamField(
                    label: 'Ngày thi',
                    value: MaterialLocalizations.of(
                      context,
                    ).formatCompactDate(startsAt),
                  ),
                  _ExamField(
                    label: 'Giờ thi',
                    value: formatCourseTime(context, minutes),
                  ),
                ],
              ),
              _ExamField(label: 'Phòng thi', value: details.room),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PaperCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text('Thông tin buổi thi', style: theme.titleMedium),
              for (final field in fields.entries)
                _ExamField(label: field.key, value: field.value),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PaperCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text('Chủ đề ôn thi', style: theme.titleMedium),
              Text(_examValue(details.topics), style: theme.bodyLarge),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PaperCard(
          child: Form(
            key: _checklistForm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text('Checklist ôn thi', style: theme.titleMedium),
                if (details.checklist.isEmpty) const Text('Chưa có việc nào.'),
                if (details.checklist.isNotEmpty)
                  Text(
                    '${details.checklist.where((item) => item.completed).length}/'
                    '${details.checklist.length} việc đã hoàn thành',
                  ),
                for (final (index, item) in details.checklist.indexed)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(item.title),
                    value: item.completed,
                    onChanged: canEdit
                        ? (value) => _setCompleted(index, value!)
                        : null,
                  ),
                TextFormField(
                  controller: _title,
                  enabled: canEdit,
                  decoration: const InputDecoration(labelText: 'Tên việc'),
                  validator: ManageExamChecklistUseCase.validateTitle,
                  onFieldSubmitted: canEdit ? (_) => _addItem() : null,
                ),
                OutlinedButton.icon(
                  onPressed: canEdit ? _addItem : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm việc'),
                ),
                if (_checklistError case final error?)
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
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
  const _ExamField({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(label, style: theme.labelLarge),
        Text(_examValue(value), style: theme.bodyLarge),
      ],
    );
  }
}
