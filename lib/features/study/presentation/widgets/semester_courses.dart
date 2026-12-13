import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/paper_card.dart';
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

class SemesterCourses extends StatefulWidget {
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
  State<SemesterCourses> createState() => _SemesterCoursesState();
}

class _SemesterCoursesState extends State<SemesterCourses> {
  late Future<List<Course>> _courses = _load();

  Future<List<Course>> _load() => sl<GetCoursesUseCase>()(
    userId: widget.userId,
    semesterId: widget.semester.id,
  );

  void _reload() {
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: FutureBuilder<List<Course>>(
        future: _courses,
        builder: (context, snapshot) {
          final courses = snapshot.data;
          final header = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              widget.header,
              if (courses != null) ...[
                _summary(context, courses),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Danh sách môn',
                        style: _heading(
                          context,
                        )?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          backgroundColor: theme.brightness == Brightness.light
                              ? AppColors.primaryPressed
                              : null,
                          foregroundColor: theme.brightness == Brightness.light
                              ? AppColors.bgWhite
                              : null,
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
                                itemCount: courses.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) =>
                                    _courseCard(context, courses[index]),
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
    final theme = Theme.of(context);
    Widget metric(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            value,
            style: _heading(context)?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
    return PaperCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              metric('Tín chỉ dự kiến', '$planned tín chỉ'),
              metric('Tín chỉ đã tích lũy', earned?.toString() ?? '—'),
            ],
          ),
          if (earned == null)
            Text('Chờ xác nhận ngưỡng đạt', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _links(List<Course> courses) {
    final buttons = [
      TextButton.icon(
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
      TextButton.icon(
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
    return Row(
      children: [for (final button in buttons) Expanded(child: button)],
    );
  }

  Widget _courseCard(BuildContext context, Course course) {
    final theme = Theme.of(context);
    return PaperCard(
      key: ValueKey(course.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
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
          if (course.session case final session?)
            CourseSessionDetails(session: session, showWeekday: true),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.edit_calendar_outlined, size: 18),
              onPressed: () => _openSession(course),
              label: const Text('Xếp lớp'),
            ),
          ),
        ],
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
