import '../widgets/academic_ui.dart';
import '../../domain/entities/exam.dart';
import 'pomodoro_screen.dart';
import '../../../../core/di/injection_container.dart';
import '../../domain/usecases/course_usecases.dart';
import '../../domain/usecases/semester_usecases.dart';
import 'semester_plan_screen.dart';
import 'semester_exams_screen.dart';
import 'exam_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/exam_review_plan.dart';
import '../../domain/pomodoro.dart';
import '../providers/self_study_providers.dart';

class ExamReviewScreen extends ConsumerStatefulWidget {
  const ExamReviewScreen({
    super.key,
    required this.userId,
    this.initialExamId,
    this.clock,
  });
  final String userId;
  final String? initialExamId;
  final DateTime Function()? clock;

  @override
  ConsumerState<ExamReviewScreen> createState() => _ExamReviewScreenState();
}

class _ExamReviewScreenState extends ConsumerState<ExamReviewScreen> {
  static const _defaultWeekdays = {1, 2, 3, 4, 5};
  late String? _examId = widget.initialExamId;
  DateTime? _startDate;
  String? _minutes;
  Set<int>? _weekdays;
  bool _saving = false;
  int step = 0;
  Set<String>? selectedTopics;
  void go(int index) {
    FocusScope.of(context).unfocus();
    setState(() => step = index);
  }

  int? _from, _to;
  Map<String, int> _lengths = {};
  bool _replan = false;
  String _time(int m) =>
      TimeOfDay(hour: m ~/ 60, minute: m % 60).format(context);
  Future<void> _pickTime(bool start, int initial) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    if (t == null || !mounted) return;
    setState(() {
      final m = t.hour * 60 + t.minute;
      if (start) {
        _from = m;
      } else {
        _to = m;
      }
    });
  }

  Future<void> _durations(List<String> titles, ExamReviewPlan? saved) async {
    final values = {
      for (final t in titles) t: _lengths[t] ?? saved?.minutes(t) ?? 25,
    };
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: const Text('Số phút mỗi chủ đề'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final t in titles)
                TextFormField(
                  initialValue: values[t].toString(),
                  decoration: InputDecoration(labelText: t),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => values[t] = int.tryParse(v) ?? 0,
                  validator: (_) => values[t]! < 1 || values[t]! > 1440
                      ? 'Từ 1 đến 1440 phút'
                      : null,
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(c, true);
            },
            child: const Text('Xem trước'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) setState(() => _lengths = values);
  }

  Future<void> _delete(ExamReviewPlan plan) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Xóa kế hoạch ôn ${plan.exam.courseName}?'),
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
    );
    if (!mounted || ok != true) return;
    try {
      await ref
          .read(selfStudyRepositoryProvider)
          .deletePlan(widget.userId, plan.exam.id);
      if (mounted) {
        ref.invalidate(reviewPlansProvider(widget.userId));
        _chooseExam(null);
      }
    } catch (_) {
      if (mounted) _notify('Không thể xóa kế hoạch.');
    }
  }

  Future<void> _exams() async {
    try {
      final owner = widget.userId;
      final list = await sl<GetSemestersUseCase>()(owner);
      if (!mounted) return;
      final term =
          list.where((s) => s.isCurrent).firstOrNull ?? list.firstOrNull;
      if (term == null) {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SemesterPlanScreen()),
        );
      } else {
        final courses = await sl<GetCoursesUseCase>()(
          userId: owner,
          semesterId: term.id,
        );
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SemesterExamsScreen(
              userId: owner,
              semester: term,
              courses: courses,
            ),
          ),
        );
      }
      if (mounted) ref.invalidate(reviewExamsProvider(owner));
    } catch (_) {
      if (mounted) _notify('Không thể mở lịch thi.');
    }
  }

  bool get _edited =>
      selectedTopics != null ||
      _replan ||
      _lengths.isNotEmpty ||
      _from != null ||
      _to != null ||
      _startDate != null ||
      _minutes != null ||
      _weekdays != null;

  AsyncValue<ExamReviewPlan> _preview({
    required ReviewExam selected,
    required DateTime now,
    required DateTime start,
    required String minutes,
    required Set<int> weekdays,
  }) {
    final profile = ref.watch(
      reviewExamProfileProvider((
        userId: widget.userId,
        semesterId: selected.semesterId,
        examId: selected.exam.id,
      )),
    );
    final busy = ref.watch(
      reviewBusyProvider((widget.userId, selected.semesterId)),
    );
    if (busy.hasError) return AsyncError(busy.error!, busy.stackTrace!);
    if (!busy.hasValue) return const AsyncLoading();
    final saved =
        ref.watch(reviewPlansProvider(widget.userId)).valueOrNull ?? [];
    final old = saved.where((p) => p.exam.id == selected.exam.id).firstOrNull;
    return profile.whenData((profile) {
      if (profile == null) {
        throw const FormatException('Không tìm thấy kỳ thi.');
      }
      final chosen = selectedTopics ?? old?.topics.toSet();
      final subjects = ExamReviewPlan.subjects(
        profile.details,
      ).where((t) => chosen == null || chosen.contains(t)).toList();
      if (subjects.isEmpty) {
        throw const FormatException('Chọn ít nhất một chủ đề để ôn.');
      }
      return ExamReviewPlan.build(
        profile: (
          exam: profile.exam,
          details: ExamDetails(
            topics: subjects.join('\n'),
            checklist: profile.details.checklist,
          ),
        ),
        previous: old,
        others: saved,
        busy: busy.requireValue,
        windowStart: _from ?? old?.windowStart ?? 420,
        windowEnd: _to ?? old?.windowEnd ?? 1320,
        durations: _lengths,
        now: now,
        startDate: start,
        minutesPerDay: int.tryParse(minutes.trim()) ?? 0,
        weekdays: weekdays,
      );
    });
  }

  Future<void> _save(ExamReviewPlan plan, {bool marking = false}) async {
    if (!marking) {
      final now = (widget.clock ?? DateTime.now)();
      if (!plan.exam.startsAt.isAfter(now) ||
          plan.slots.any(
            (s) => !plan.completed.contains(s.topic) && s.start.isBefore(now),
          )) {
        setState(() => _replan = true);
        _notify('Thời gian đã thay đổi. Kiểm tra lại bản xem trước.');
        return;
      }
    }
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await ref.read(selfStudyRepositoryProvider).savePlan(widget.userId, plan);
      if (!mounted) return;
      ref.invalidate(reviewPlansProvider(widget.userId));
      if (marking) {
        return;
      }
      selectedTopics = null;
      _startDate = null;
      _minutes = null;
      _weekdays = null;
      _from = null;
      _to = null;
      _lengths = {};
      _replan = false;
      if (!marking) _notify('Đã lưu lịch ôn tập.');
    } on FormatException catch (error) {
      if (mounted) {
        ref.invalidate(reviewExamsProvider(widget.userId));
        ref.invalidate(reviewPlansProvider(widget.userId));
        _notify(error.message);
      }
    } catch (_) {
      if (mounted) _notify('Không lưu được kế hoạch. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _notify(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _chooseStart(
    DateTime initial,
    DateTime today,
    DateTime examDay,
  ) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(today) ? today : initial,
      firstDate: today,
      lastDate: examDay,
    );
    if (mounted && date != null) setState(() => _startDate = date);
  }

  void _chooseExam(String? examId) {
    setState(() {
      step = 0;
      selectedTopics = null;
      _examId = examId;
      _from = null;
      _to = null;
      _lengths = {};
      _replan = false;
      _startDate = null;
      _minutes = null;
      _weekdays = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = (widget.clock ?? DateTime.now)();
    final today = studyDay(now);
    final examsProvider = reviewExamsProvider(widget.userId);
    final plansProvider = reviewPlansProvider(widget.userId);
    final exams = ref.watch(examsProvider);
    final plans = ref.watch(plansProvider);
    final upcoming = (exams.valueOrNull ?? const <ReviewExam>[])
        .where((item) => item.exam.startsAt.isAfter(now))
        .toList();
    final selected = upcoming
        .where((item) => item.exam.id == _examId)
        .firstOrNull;
    final saved = plans.valueOrNull
        ?.where((plan) => plan.exam.id == selected?.exam.id)
        .firstOrNull;
    final showsSaved =
        saved != null &&
        selected != null &&
        saved.exam.startsAt.isAtSameMomentAs(selected.exam.startsAt) &&
        !_edited;
    final examDay = selected == null
        ? null
        : studyDay(selected.exam.startsAt.toLocal());
    final originalStart = _startDate ?? saved?.startDate ?? today;
    final start =
        !showsSaved &&
            (originalStart.isBefore(today) ||
                (examDay != null && originalStart.isAfter(examDay)))
        ? today
        : originalStart;
    final minutes = _minutes ?? '${saved?.minutesPerDay ?? 50}';
    final weekdays = _weekdays ?? saved?.weekdays ?? _defaultWeekdays;
    final AsyncValue<ExamReviewPlan>? preview = showsSaved
        ? AsyncData(saved)
        : selected == null
        ? null
        : _preview(
            selected: selected,
            now: now,
            start: start,
            minutes: minutes,
            weekdays: weekdays,
          );
    final proposal = preview is AsyncData<ExamReviewPlan>
        ? preview.value
        : null;

    final from = _from ?? saved?.windowStart ?? 420,
        to = _to ?? saved?.windowEnd ?? 1320;
    final profileState = selected == null
        ? null
        : ref.watch(
            reviewExamProfileProvider((
              userId: widget.userId,
              semesterId: selected.semesterId,
              examId: selected.exam.id,
            )),
          );
    final profile = profileState?.valueOrNull;
    final titles = profile == null
        ? <String>[]
        : ExamReviewPlan.subjects(profile.details);
    final theme = Theme.of(context);
    final done = {
      ...?saved?.completed,
      for (final item
          in profile?.details.checklist ?? const <ExamChecklistItem>[])
        if (item.completed && !(saved?.reopened.contains(item.title) ?? false))
          item.title,
    };
    final chosen = titles
        .where(
          (t) =>
              done.contains(t) ||
              (selectedTopics?.contains(t) ??
                  saved?.topics.contains(t) ??
                  true),
        )
        .toSet();
    final pending = chosen.difference(done);
    int length(String t) =>
        _lengths[t] ?? saved?.minutes(t) ?? ExamReviewPlan.topicMinutes;
    final total = pending.fold<int>(0, (n, t) => n + length(t));
    final primary = context.coffee,
        secondaryText = context.muted,
        textPrimary = context.scheme.onSurface,
        surface = context.scheme.surface,
        borderColor = context.track,
        softFill = context.track;
    final examFormat = DateFormat('dd/MM, HH:mm');
    final current = selected == null ? 0 : step;
    final ready =
        proposal != null && !plans.isLoading && !plans.hasError && !_saving;
    final canContinue = current == 0 ? pending.isNotEmpty || showsSaved : ready;
    void next() {
      if (current < 2) {
        go(current + 1);
        return;
      }
      if (showsSaved) {
        go(0);
        return;
      }
      if (proposal != null) {
        _save(proposal);
      }
    }

    Widget pair(Widget first, Widget second) => LayoutBuilder(
      builder: (ctx, c) => c.maxWidth < MediaQuery.textScalerOf(ctx).scale(310)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [first, second],
            )
          : Row(
              spacing: 10,
              children: [
                Expanded(child: first),
                Expanded(child: second),
              ],
            ),
    );
    Widget field(String label, String value, VoidCallback tap, {Key? key}) =>
        PaperCard(
          key: key,
          onTap: tap,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: secondaryText)),
              Text(value, style: strong),
            ],
          ),
        );
    return PopScope(
      canPop: current == 0 && !_saving,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && current > 0 && !_saving) {
          go(current - 1);
        }
      },
      child: Scaffold(
        backgroundColor: context.page,
        appBar: context.studyBar('Lập kế hoạch ôn tập'),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _saving,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: AcademicTabs(
                    const ['1. Kỳ thi', '2. Thời gian', '3. Lịch ôn'],
                    current,
                    go,
                    enabledThrough: current,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    key: ValueKey((current, _examId)),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        if (current == 0) ...[
                          const Text('Bạn muốn ôn môn nào?', style: heading),
                          if (exams.isLoading)
                            const LinearProgressIndicator()
                          else if (exams.hasError)
                            TextButton(
                              onPressed: () => ref.invalidate(examsProvider),
                              child: const Text(
                                'Không tải được kỳ thi. Thử lại',
                              ),
                            )
                          else
                            InputDecorator(
                              decoration: academicField(
                                context,
                                'Kỳ thi mục tiêu',
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  key: const ValueKey('target-exam'),
                                  isExpanded: true,
                                  isDense: true,
                                  iconEnabledColor: primary,
                                  dropdownColor: surface,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: textPrimary,
                                  ),
                                  value: selected?.exam.id,
                                  hint: Text(
                                    upcoming.isEmpty
                                        ? 'Chưa có kỳ thi sắp tới'
                                        : 'Chọn kỳ thi',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: secondaryText,
                                    ),
                                  ),
                                  onChanged: _saving || upcoming.isEmpty
                                      ? null
                                      : _chooseExam,
                                  items: [
                                    for (final item in upcoming)
                                      DropdownMenuItem(
                                        value: item.exam.id,
                                        child: Text(
                                          '${item.exam.courseName} · ${examFormat.format(item.exam.startsAt.toLocal())}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          if (upcoming.isEmpty && !exams.isLoading)
                            TextButton(
                              onPressed: _exams,
                              child: const Text('Mở lịch thi'),
                            ),
                          if (selected != null) ...[
                            Text(
                              DateFormat(
                                'dd/MM/yyyy · HH:mm',
                              ).format(selected.exam.startsAt.toLocal()),
                              style: strong.copyWith(color: primary),
                            ),
                            if (profileState?.isLoading == true)
                              const LinearProgressIndicator()
                            else if (profile == null)
                              TextButton(
                                onPressed: () => ref.invalidate(
                                  reviewExamProfileProvider((
                                    userId: widget.userId,
                                    semesterId: selected.semesterId,
                                    examId: selected.exam.id,
                                  )),
                                ),
                                child: const Text(
                                  'Không tải được chủ đề. Thử lại',
                                ),
                              )
                            else if (titles.isEmpty)
                              const _PlanNote(
                                text: 'Kỳ thi chưa có chủ đề ôn tập.',
                                warning: true,
                              )
                            else ...[
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text('Chủ đề cần ôn', style: heading),
                                  TextButton(
                                    onPressed: () => setState(
                                      () => selectedTopics = titles.toSet(),
                                    ),
                                    child: const Text('Chọn tất cả'),
                                  ),
                                ],
                              ),
                              PaperCard(
                                padding: EdgeInsets.zero,
                                child: Column(
                                  children: [
                                    for (final t in titles)
                                      CheckboxListTile(
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                        value: chosen.contains(t),
                                        title: Text(t, style: strong),
                                        subtitle: Text(
                                          done.contains(t)
                                              ? 'Đã ôn'
                                              : '${length(t)} phút',
                                        ),
                                        onChanged: done.contains(t)
                                            ? null
                                            : (v) => setState(() {
                                                selectedTopics = {...chosen};
                                                if (v == true) {
                                                  selectedTopics!.add(t);
                                                } else {
                                                  selectedTopics!.remove(t);
                                                }
                                              }),
                                      ),
                                  ],
                                ),
                              ),
                              if (pending.isEmpty)
                                Text(
                                  chosen.isEmpty
                                      ? 'Chọn ít nhất một chủ đề để ôn.'
                                      : 'Các chủ đề đã chọn đều đã ôn.',
                                ),
                              if (pending.isNotEmpty)
                                TextButton(
                                  onPressed: () =>
                                      _durations(pending.toList(), saved),
                                  child: const Text('Phút từng chủ đề'),
                                ),
                            ],
                            if (titles.isEmpty && profile != null)
                              TextButton(
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ExamDetailsScreen(
                                        userId: widget.userId,
                                        semesterId: selected.semesterId,
                                        examId: selected.exam.id,
                                      ),
                                    ),
                                  );
                                  if (mounted) {
                                    ref.invalidate(
                                      reviewExamProfileProvider((
                                        userId: widget.userId,
                                        semesterId: selected.semesterId,
                                        examId: selected.exam.id,
                                      )),
                                    );
                                  }
                                },
                                child: const Text('Bổ sung danh sách kiểm tra'),
                              ),
                            if (saved != null &&
                                !saved.exam.startsAt.isAtSameMomentAs(
                                  selected.exam.startsAt,
                                ))
                              const Text(
                                'Giờ thi đã thay đổi. Xem lại trước khi lưu.',
                              ),
                          ],
                          const SizedBox(height: 22),

                          // Saved Plans Section
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 10),
                            child: _heading('Kế hoạch đã lưu', textPrimary),
                          ),
                          plans.when(
                            loading: () => LinearProgressIndicator(
                              color: primary,
                              backgroundColor: softFill,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            error: (_, _) => TextButton(
                              onPressed: () => ref.invalidate(plansProvider),
                              style: TextButton.styleFrom(
                                foregroundColor: primary,
                              ),
                              child: const Text(
                                'Không tải được kế hoạch. Thử lại',
                              ),
                            ),
                            data: (items) => items.isEmpty
                                ? Text(
                                    'Chưa có kế hoạch ôn thi.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: secondaryText,
                                    ),
                                  )
                                : Column(
                                    children: [
                                      for (final plan in items)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 10,
                                          ),
                                          child: Material(
                                            color: surface,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              side: BorderSide(
                                                color: borderColor,
                                              ),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: Theme(
                                              data: theme.copyWith(
                                                dividerColor:
                                                    Colors.transparent,
                                              ),
                                              child: ExpansionTile(
                                                key: PageStorageKey(
                                                  plan.exam.id,
                                                ),
                                                initiallyExpanded:
                                                    selected == null &&
                                                    plan.exam.id ==
                                                        widget.initialExamId,
                                                tilePadding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 2,
                                                    ),
                                                childrenPadding:
                                                    const EdgeInsets.fromLTRB(
                                                      12,
                                                      0,
                                                      12,
                                                      12,
                                                    ),
                                                iconColor: primary,
                                                collapsedIconColor:
                                                    secondaryText,
                                                title: Text(
                                                  plan.exam.courseName,
                                                  style: TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: textPrimary,
                                                  ),
                                                ),
                                                subtitle: Text(
                                                  'Thi ${examFormat.format(plan.exam.startsAt.toLocal())} · ${plan.minutesPerDay} phút/ngày',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: secondaryText,
                                                  ),
                                                ),
                                                children: [
                                                  Text(
                                                    '${plan.completed.length}/${plan.topics.length} đã ôn',
                                                  ),
                                                  if (exams.hasValue &&
                                                      !exams.requireValue.any(
                                                        (e) =>
                                                            e.exam.id ==
                                                            plan.exam.id,
                                                      ))
                                                    const Text(
                                                      'Kỳ thi không còn trong lịch. Giữ lại kế hoạch cũ.',
                                                    ),
                                                  if (upcoming.any(
                                                    (e) =>
                                                        e.exam.id ==
                                                        plan.exam.id,
                                                  ))
                                                    TextButton(
                                                      onPressed: () =>
                                                          _chooseExam(
                                                            plan.exam.id,
                                                          ),
                                                      child: const Text(
                                                        'Chỉnh sửa kế hoạch',
                                                      ),
                                                    ),
                                                  if (exams.valueOrNull?.any(
                                                        (e) =>
                                                            e.exam.id ==
                                                                plan.exam.id &&
                                                            e.exam.startsAt
                                                                .isAtSameMomentAs(
                                                                  plan
                                                                      .exam
                                                                      .startsAt,
                                                                ),
                                                      ) ??
                                                      false)
                                                    for (final t in plan.topics)
                                                      CheckboxListTile(
                                                        secondary: IconButton(
                                                          tooltip:
                                                              'Bắt đầu tập trung',
                                                          icon: const Icon(
                                                            Icons
                                                                .timer_outlined,
                                                          ),
                                                          onPressed: () => Navigator.push(
                                                            context,
                                                            MaterialPageRoute(
                                                              builder: (_) =>
                                                                  PomodoroScreen(
                                                                    userId: widget
                                                                        .userId,
                                                                    courseId: plan
                                                                        .exam
                                                                        .courseId,
                                                                    goalTitle:
                                                                        t,
                                                                    taskId:
                                                                        'r:${plan.exam.id}:$t',
                                                                  ),
                                                            ),
                                                          ),
                                                        ),
                                                        title: Text(t),
                                                        value: plan.completed
                                                            .contains(t),
                                                        onChanged: _saving
                                                            ? null
                                                            : (v) => _save(
                                                                plan.toggle(
                                                                  t,
                                                                  v!,
                                                                ),
                                                                marking: true,
                                                              ),
                                                      ),
                                                  TextButton(
                                                    onPressed: _saving
                                                        ? null
                                                        : () => _delete(plan),
                                                    child: const Text(
                                                      'Xóa kế hoạch',
                                                    ),
                                                  ),
                                                  for (final day in plan.days)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            bottom: 8,
                                                          ),
                                                      child: _ReviewDayCard(
                                                        day: day,
                                                        examStart: plan
                                                            .exam
                                                            .startsAt
                                                            .toLocal(),
                                                        plan: plan,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                          ),
                        ] else if (current == 1 && examDay != null) ...[
                          const Text('Thời gian có thể học', style: heading),
                          pair(
                            field(
                              'Bắt đầu từ',
                              DateFormat('dd/MM/yyyy').format(start),
                              () => _chooseStart(start, today, examDay),
                              key: const ValueKey('review-start-date'),
                            ),
                            TextFormField(
                              key: ValueKey(('review-minutes', _examId)),
                              initialValue: minutes,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: academicField(
                                context,
                                'Tối đa mỗi ngày',
                              ).copyWith(suffixText: 'phút'),
                              onChanged: (v) => setState(() => _minutes = v),
                            ),
                          ),
                          const Text('Ngày học trong tuần', style: heading),
                          Wrap(
                            spacing: 5,
                            runSpacing: 6,
                            children: [
                              for (int i = 1; i <= 7; i++)
                                ChoiceChip(
                                  key: ValueKey(('review-day', i)),
                                  label: Text(i == 7 ? 'CN' : 'T${i + 1}'),
                                  showCheckmark: false,
                                  padding: EdgeInsets.zero,
                                  labelPadding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                  ),
                                  selectedColor: primary,
                                  labelStyle: TextStyle(
                                    color: weekdays.contains(i)
                                        ? (context.night
                                              ? context.scheme.onPrimary
                                              : Colors.white)
                                        : textPrimary,
                                  ),
                                  selected: weekdays.contains(i),
                                  onSelected: (v) => setState(() {
                                    _weekdays = {...weekdays};
                                    if (v) {
                                      _weekdays!.add(i);
                                    } else {
                                      _weekdays!.remove(i);
                                    }
                                  }),
                                ),
                            ],
                          ),
                          const Text('Khung giờ rảnh', style: heading),
                          pair(
                            field(
                              'Từ',
                              _time(from),
                              () => _pickTime(true, from),
                            ),
                            field('Đến', _time(to), () => _pickTime(false, to)),
                          ),
                          AcademicPanel(
                            children: [
                              const Text('Thời gian dự kiến', style: heading),
                              Text(
                                'Cần ôn $total phút · Tối đa $minutes phút/ngày',
                              ),
                              if (proposal != null)
                                Text(
                                  '${proposal.days.where((d) => d.topics.isNotEmpty).length} ngày có lịch ôn',
                                ),
                              const Text(
                                'Lịch đề xuất loại các khoảng trùng lịch đã lưu.',
                              ),
                            ],
                          ),
                          if (saved != null)
                            TextButton(
                              onPressed: () => setState(() {
                                _replan = true;
                                _startDate = today;
                              }),
                              child: const Text('Phân bổ lại từ hôm nay'),
                            ),
                        ] else if (current == 2 && proposal != null) ...[
                          AcademicPanel(
                            children: [
                              Text(
                                proposal.exam.courseName,
                                style: heading.copyWith(fontSize: 20),
                              ),
                              Text(
                                'Thi lúc ${DateFormat("HH:mm · dd/MM/yyyy").format(proposal.exam.startsAt.toLocal())}',
                              ),
                              Text(
                                _summary(proposal, saved: showsSaved),
                                style: strong,
                              ),
                            ],
                          ),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('Lịch ôn đề xuất', style: heading),
                              TextButton(
                                onPressed: () => go(1),
                                child: const Text('Chỉnh sửa'),
                              ),
                            ],
                          ),
                          for (final day in proposal.days)
                            if (day.topics.isNotEmpty)
                              _ReviewDayCard(
                                day: day,
                                examStart: proposal.exam.startsAt.toLocal(),
                                plan: proposal,
                              ),
                          if (pending.isNotEmpty)
                            TextButton(
                              onPressed: () =>
                                  _durations(pending.toList(), saved),
                              child: const Text('Phút từng chủ đề'),
                            ),
                        ],
                        if (current > 0 && preview != null) ...[
                          if (preview.isLoading)
                            const LinearProgressIndicator(),
                          if (preview.hasError)
                            _PlanNote(
                              text: preview.error is FormatException
                                  ? (preview.error as FormatException).message
                                  : 'Không tải được thời gian ôn tập.',
                              warning: true,
                            ),
                          if (plans.hasError ||
                              preview.hasError &&
                                  preview.error is! FormatException)
                            TextButton(
                              onPressed: () {
                                ref.invalidate(plansProvider);
                                ref.invalidate(reviewBusyProvider);
                                ref.invalidate(reviewExamProfileProvider);
                              },
                              child: const Text('Thử lại'),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: FilledButton(
                    key: const ValueKey('apply-review-plan'),
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: context.night
                          ? context.scheme.onPrimary
                          : Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: canContinue && !_saving ? next : null,
                    child: Text(
                      _saving
                          ? 'Đang lưu…'
                          : current == 0
                          ? 'Tiếp tục'
                          : current == 1
                          ? 'Xem lịch đề xuất'
                          : showsSaved
                          ? 'Về kỳ thi'
                          : 'Lưu kế hoạch',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _summary(ExamReviewPlan plan, {required bool saved}) {
  final topics = plan.topics.length;
  final sessions = plan.slots.isEmpty
      ? plan.days.where((d) => d.topics.isNotEmpty).length
      : plan.slots.length;
  final total = plan.slots.isEmpty
      ? plan.days
            .expand((d) => d.topics)
            .fold<int>(0, (n, t) => n + plan.minutes(t))
      : plan.slots.fold<int>(0, (n, s) => n + s.minutes);
  return '${saved ? 'Đã lưu · ' : ''}$total phút ôn · $topics chủ đề · $sessions buổi';
}

Widget _heading(String label, Color color) => Text(
  label,
  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: color),
);

class _ReviewDayCard extends StatelessWidget {
  const _ReviewDayCard({
    required this.day,
    required this.examStart,
    required this.plan,
  });
  final ExamReviewPlan plan;
  final ReviewDay day;
  final DateTime examStart;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;
    final duration = day.topics.fold<int>(0, (n, t) => n + plan.minutes(t));
    final slots = plan.slots.where(
      (s) => DateUtils.isSameDay(s.start, day.day),
    );
    String clock(DateTime t) => DateFormat('HH:mm').format(t);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              DateFormat('dd/MM').format(day.day),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: primary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (slots.isEmpty)
                  Text(
                    day.topics.join(' · '),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                for (final s in slots)
                  Text(
                    '${clock(s.start)}–${clock(s.start.add(Duration(minutes: s.minutes)))} · ${s.topic} · ${s.minutes} phút',
                  ),
                const SizedBox(height: 3),
                Text(
                  '$duration phút'
                  '${DateUtils.isSameDay(day.day, examStart) ? ' · Trước ${DateFormat('HH:mm').format(examStart)}' : ''}',
                  style: TextStyle(fontSize: 12, color: secondaryText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanNote extends StatelessWidget {
  const _PlanNote({required this.text, this.warning = false});
  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final accent = warning
        ? AppColors.danger
        : (isDark ? const Color(0xFFAEC493) : AppColors.success);
    final bg = warning
        ? AppColors.danger.withValues(alpha: isDark ? 0.18 : 0.1)
        : (isDark
              ? AppColors.success.withValues(alpha: 0.18)
              : AppColors.successSurface);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (warning ? AppColors.danger : AppColors.success).withValues(
            alpha: 0.35,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            warning ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            color: warning ? accent : primary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
