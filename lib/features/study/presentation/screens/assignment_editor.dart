import '../widgets/assignment_ui.dart';
import '../../../../core/widgets/paper_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/study_deadline.dart';
import '../providers/study_deadline_providers.dart';
import 'semester_plan_screen.dart';

Future<void> editAssignment(
  BuildContext context,
  String owner, {
  StudyDeadline? item,
  String? courseId,
}) => Navigator.of(
  context,
).push<void>(MaterialPageRoute(builder: (_) => _Editor(owner, item, courseId)));

class _Editor extends ConsumerStatefulWidget {
  const _Editor(this.owner, this.item, this.course);
  final String owner;
  final StudyDeadline? item;
  final String? course;
  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  late String? course = widget.item?.courseId ?? widget.course;
  late String title = widget.item?.title ?? '',
      description = widget.item?.description ?? '';
  late DateTime due =
      widget.item?.dueAt ??
      DateUtils.dateOnly(
        DateTime.now(),
      ).add(const Duration(hours: 23, minutes: 59));
  SubmissionFile? file;
  bool busy = false;
  String? error;

  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: due,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (date == null || !mounted) return;
    setState(
      () =>
          due = DateTime(date.year, date.month, date.day, due.hour, due.minute),
    );
  }

  Future<void> pickTime() async {
    final date = due;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(due),
    );
    if (time != null && mounted) {
      setState(
        () => due = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
      );
    }
  }

  Future<void> run(bool save) async {
    if (busy || ref.read(authControllerProvider).user?.id != widget.owner) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!save) {
        final picked = await ref
            .read(studyFileActionsProvider)
            .pickSubmission();
        if (mounted && picked != null) file = picked;
        return;
      }
      if (title.trim().isEmpty || course == null) {
        error = 'Nhập tên bài tập và chọn môn học.';
        return;
      }
      final id = await ref
          .read(deadlineRepositoryProvider)
          .savePersonal(
            widget.owner,
            id: widget.item?.id,
            title: title,
            courseId: course!,
            description: description,
            due: due,
            attachment: file,
          );
      if (!mounted) return;
      ref.invalidate(studyDeadlinesProvider(widget.owner));
      ref.invalidate(studyDeadlineDetailProvider((widget.owner, id)));
      Navigator.pop(context);
    } catch (_) {
      error = save
          ? 'Không thể lưu. Kiểm tra môn học và file đính kèm.'
          : 'Không thể chọn file. Vui lòng thử lại.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  final form = GlobalKey<FormState>();
  final titleKey = GlobalKey<FormFieldState<String>>();
  final courseKey = GlobalKey<FormFieldState<String>>();
  void submit() {
    if (form.currentState!.validate()) {
      run(true);
      return;
    }
    final key = titleKey.currentState!.hasError ? titleKey : courseKey;
    Scrollable.ensureVisible(key.currentContext!, alignment: .2);
  }

  InputDecoration field(String label) => InputDecoration(
    labelText: label,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    filled: true,
    fillColor: context.scheme.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: context.track),
    ),
  );
  Widget picker(bool date) => PaperCard(
    onTap: date ? pickDate : pickTime,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
    child: Row(
      children: [
        Icon(
          date ? Icons.calendar_today_outlined : Icons.schedule,
          color: context.coffee,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            DateFormat(date ? 'dd/MM/yyyy' : 'HH:mm').format(due),
            style: strong,
          ),
        ),
        const Icon(Icons.expand_more, size: 16),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final owner = widget.owner;
    if (ref.watch(authControllerProvider).user?.id != owner) {
      return Scaffold(appBar: AppBar());
    }
    final provider = studyCoursesProvider(owner);
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        backgroundColor: context.page,
        appBar: context.studyBar(
          widget.item == null ? 'Thêm bài tập' : 'Sửa bài tập',
        ),
        body: ref
            .watch(provider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Thử lại'),
                ),
              ),
              data: (courses) {
                final options = {
                  for (final c in courses) c.id: '${c.code} · ${c.name}',
                };
                final old = widget.item;
                if (old != null && old.courseId != null) {
                  options.putIfAbsent(old.courseId!, () => old.courseName);
                }
                if (options.isEmpty) {
                  return Center(
                    child: TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SemesterPlanScreen(),
                        ),
                      ),
                      child: const Text('Thêm môn trong Kế hoạch học kỳ'),
                    ),
                  );
                }
                return AbsorbPointer(
                  absorbing: busy,
                  child: SafeArea(
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Form(
                              key: form,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  sectionTitle('Thông tin bài tập'),
                                  TextFormField(
                                    key: titleKey,
                                    initialValue: title,
                                    onChanged: (v) => title = v,
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                        ? 'Nhập tên bài tập'
                                        : null,
                                    decoration: field('Tên bài tập'),
                                  ),
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<String>(
                                    key: courseKey,
                                    isExpanded: true,
                                    initialValue: options.containsKey(course)
                                        ? course
                                        : null,
                                    decoration: field('Môn học'),
                                    validator: (v) =>
                                        v == null ? 'Chọn môn học' : null,
                                    items: [
                                      for (final e in options.entries)
                                        DropdownMenuItem(
                                          value: e.key,
                                          child: Text(
                                            e.value,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    onChanged: (v) => course = v,
                                  ),
                                  sectionTitle('Hạn hoàn thành'),
                                  LayoutBuilder(
                                    builder: (ctx, c) =>
                                        c.maxWidth < 310 ||
                                            MediaQuery.textScalerOf(
                                                  ctx,
                                                ).scale(14) >
                                                17
                                        ? Column(
                                            children: [
                                              picker(true),
                                              const SizedBox(height: 10),
                                              picker(false),
                                            ],
                                          )
                                        : Row(
                                            children: [
                                              Expanded(
                                                flex: 6,
                                                child: picker(true),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                flex: 4,
                                                child: picker(false),
                                              ),
                                            ],
                                          ),
                                  ),
                                  sectionTitle('Yêu cầu'),
                                  TextFormField(
                                    initialValue: description,
                                    minLines: 4,
                                    maxLines: 8,
                                    onChanged: (v) => description = v,
                                    decoration: field('Nội dung yêu cầu'),
                                  ),
                                  sectionTitle('Tệp đính kèm'),
                                  PaperCard(
                                    onTap: () => run(false),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.attach_file,
                                          color: context.coffee,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            file?.name ??
                                                (old?.instructorFilePath == null
                                                    ? 'Chọn tệp từ thiết bị'
                                                    : 'Thay file đính kèm'),
                                            style: strong.copyWith(
                                              color: context.coffee,
                                            ),
                                          ),
                                        ),
                                        const Icon(Icons.add),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (error != null)
                          Text(error!, style: TextStyle(color: context.urgent)),
                        StudyAction(
                          busy ? 'Đang xử lý…' : 'Lưu bài tập',
                          busy ? null : submit,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      ),
    );
  }
}
