import 'academic_ui.dart';
import '../providers/study_deadline_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/semester.dart';
import '../../domain/grades.dart';
import '../../domain/repositories/course_repository.dart';
import '../../domain/usecases/course_usecases.dart';
import '../screens/semester_exams_screen.dart';
import '../screens/weekly_timetable_screen.dart';
import 'course_session_details.dart';
import 'course_session_dialog.dart';

class SemesterCourses extends ConsumerStatefulWidget {
  const SemesterCourses({
    super.key,
    required this.userId,
    required this.semester,
    required this.header,
  });

  final String userId;
  final Semester semester;
  final Widget header;

  @override
  ConsumerState<SemesterCourses> createState() => _SemesterCoursesState();
}

class _SemesterCoursesState extends ConsumerState<SemesterCourses> {
  late Future<List<Course>> _courses = _load();

  Future<List<Course>> _load() => sl<GetCoursesUseCase>()(
    userId: widget.userId,
    semesterId: widget.semester.id,
  );

  void _reload() {
    ref.invalidate(studyCoursesProvider(widget.userId));
    final courses = _load();
    setState(() {
      _courses = courses;
    });
  }

  Future<void> _openForm() async {
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _CreateCourseDialog(userId: widget.userId, semester: widget.semester),
    );
    if (mounted && created == true) _reload();
  }

  Future<void> _openSession(Course course) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CourseSessionDialog(
        userId: widget.userId,
        semesterId: widget.semester.id,
        course: course,
      ),
    );
    if (mounted && saved == true) _reload();
  }

  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: FutureBuilder<List<Course>>(
        future: _courses,
        builder: (context, snapshot) {
          final courses = snapshot.data;
          final scrollSummary = MediaQuery.textScalerOf(context).scale(14) > 18;
          final header = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              widget.header,
              if (courses != null) ...[
                if (!scrollSummary) _summary(context, courses),
                Row(
                  children: [
                    if (!scrollSummary)
                      Expanded(
                        child: Text(
                          'Môn học (${courses.length})',
                          style: _heading(
                            context,
                          )?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    if (!scrollSummary) const SizedBox(width: 8),
                    Expanded(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: context.coffee,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                        onPressed: _openForm,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text(
                          'Thêm môn học',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ] else if (snapshot.hasError) ...[
                const Text('Không tải được danh sách môn học.'),
                TextButton(onPressed: _reload, child: const Text('Thử lại')),
              ] else
                const Center(child: CircularProgressIndicator()),
            ],
          );
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: LayoutBuilder(
              builder: (context, box) {
                // Keep the course actions visible when there is room for the list.
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                final scrollAll =
                    box.maxHeight < 370 * scale || box.maxWidth < 280;
                final inlineLinks = scrollAll || box.maxHeight < 480 * scale;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!scrollAll) header,
                    Expanded(
                      child: CustomScrollView(
                        slivers: [
                          if (scrollAll) SliverToBoxAdapter(child: header),
                          if (scrollSummary && courses != null)
                            SliverToBoxAdapter(
                              child: _summary(context, courses),
                            ),
                          const SliverToBoxAdapter(child: SizedBox(height: 12)),
                          if (courses != null)
                            if (courses.isEmpty)
                              const SliverToBoxAdapter(
                                child: PaperCard(
                                  child: Text(
                                    'Học kỳ này chưa có môn học.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              )
                            else
                              SliverList.separated(
                                itemCount: expanded || courses.length <= 3
                                    ? courses.length
                                    : 3,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) =>
                                    _courseCard(context, courses[index]),
                              ),
                          if (courses != null && courses.length > 3)
                            SliverToBoxAdapter(
                              child: TextButton(
                                onPressed: () =>
                                    setState(() => expanded = !expanded),
                                child: Text(
                                  expanded
                                      ? 'Thu gọn'
                                      : 'Xem thêm ${courses.length - 3} môn',
                                ),
                              ),
                            ),
                          if (inlineLinks && courses != null)
                            SliverToBoxAdapter(child: _links(courses)),
                        ],
                      ),
                    ),
                    if (!inlineLinks && courses != null) _links(courses),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  TextStyle? _heading(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MediaQuery.textScalerOf(context).scale(16) > 20
        ? text.titleSmall
        : text.titleMedium;
  }

  Widget _summary(BuildContext context, List<Course> courses) {
    final planned = courses.fold<int>(0, (sum, c) => sum + c.credits);
    final earned = summarizeGrades(courses).earnedCredits;
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              academicMetric(context, 'Tín chỉ đăng ký', '$planned tín chỉ'),
              const SizedBox(width: 10),
              academicMetric(
                context,
                'Tín chỉ đã đạt',
                earned?.toString() ?? '—',
              ),
            ],
          ),
        ),
        if (earned == null) const Text('Chờ xác nhận ngưỡng đạt'),
      ],
    );
  }

  Widget _links(List<Course> courses) {
    final buttons = [
      OutlinedButton.icon(
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => WeeklyTimetableScreen(
              userId: widget.userId,
              semester: widget.semester,
              courses: courses,
            ),
          ),
        ),
        icon: const Icon(Icons.calendar_view_week_outlined),
        label: const Text('Xem thời khóa biểu', textAlign: TextAlign.center),
      ),
      OutlinedButton.icon(
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => SemesterExamsScreen(
              userId: widget.userId,
              semester: widget.semester,
              courses: courses,
            ),
          ),
        ),
        icon: const Icon(Icons.event_note_outlined),
        label: const Text('Lịch thi', textAlign: TextAlign.center),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        spacing: 8,
        children: [for (final button in buttons) Expanded(child: button)],
      ),
    );
  }

  Widget _courseCard(BuildContext context, Course course) {
    final theme = Theme.of(context);
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          course.name,
          style: _heading(context)?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          '${course.code} · ${course.credits} tín chỉ',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    final session = course.session;
    final action = session == null
        ? FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              backgroundColor: context.cream,
              foregroundColor: context.coffee,
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            icon: const Icon(Icons.edit_calendar_outlined, size: 16),
            onPressed: () => _openSession(course),
            label: const Text('Xếp lớp'),
          )
        : Tooltip(
            message: 'Xếp lớp',
            child: DefaultTextStyle.merge(
              style: TextStyle(fontSize: 12, color: context.coffee),
              child: CourseSessionDetails(session: session, showWeekday: true),
            ),
          );
    return PaperCard(
      key: ValueKey(course.id),
      padding: const EdgeInsets.all(14),
      onTap: () => _openSession(course),
      child: LayoutBuilder(
        builder: (ctx, c) =>
            c.maxWidth < MediaQuery.textScalerOf(ctx).scale(280)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [info, action],
              )
            : Row(
                spacing: 8,
                children: [
                  Expanded(flex: 3, child: info),
                  Flexible(flex: 2, child: action),
                ],
              ),
      ),
    );
  }
}

class _CreateCourseDialog extends ConsumerStatefulWidget {
  const _CreateCourseDialog({required this.userId, required this.semester});

  final String userId;
  final Semester semester;

  @override
  ConsumerState<_CreateCourseDialog> createState() =>
      _CreateCourseDialogState();
}

class _CreateCourseDialogState extends ConsumerState<_CreateCourseDialog> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _credits = TextEditingController();
  bool _saving = false;
  String? _codeError;
  String? _saveError;

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _credits.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await sl<CreateCourseUseCase>()(
        userId: widget.userId,
        semesterId: widget.semester.id,
        code: _code.text,
        name: _name.text,
        credits: _credits.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on DuplicateCourseCode {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _codeError = 'Mã môn đã có trong học kỳ này.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = 'Không lưu được môn học. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    final canEdit = !_saving && userId == widget.userId;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: const Text('Thêm môn học'),
        scrollable: true,
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text('${widget.semester.name} · ${widget.semester.academicYear}'),
              TextFormField(
                controller: _code,
                enabled: canEdit,
                decoration: const InputDecoration(labelText: 'Mã môn'),
                textInputAction: TextInputAction.next,
                validator: CreateCourseUseCase.validateCode,
                forceErrorText: _codeError,
                onChanged: (_) {
                  if (_codeError != null) setState(() => _codeError = null);
                },
              ),
              TextFormField(
                controller: _name,
                enabled: canEdit,
                decoration: const InputDecoration(labelText: 'Tên môn'),
                textInputAction: TextInputAction.next,
                validator: CreateCourseUseCase.validateName,
              ),
              TextFormField(
                controller: _credits,
                enabled: canEdit,
                decoration: const InputDecoration(labelText: 'Số tín chỉ'),
                keyboardType: TextInputType.number,
                validator: CreateCourseUseCase.validateCredits,
              ),
              if (_saveError != null)
                Text(
                  _saveError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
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
}
