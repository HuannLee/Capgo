import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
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

  bool get _edited =>
      _startDate != null || _minutes != null || _weekdays != null;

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
    return profile.whenData((profile) {
      if (profile == null) {
        throw const FormatException('Không tìm thấy kỳ thi.');
      }
      return ExamReviewPlan.build(
        profile: profile,
        now: now,
        startDate: start,
        minutesPerDay: int.tryParse(minutes.trim()) ?? 0,
        weekdays: weekdays,
      );
    });
  }

  Future<void> _save(ExamReviewPlan plan) async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await ref.read(selfStudyRepositoryProvider).savePlan(widget.userId, plan);
      if (!mounted) return;
      ref.invalidate(reviewPlansProvider(widget.userId));
      _startDate = null;
      _minutes = null;
      _weekdays = null;
      _notify('Đã lưu lịch ôn tập.');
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
      _examId = examId;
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
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final background = dark ? AppColors.darkBgMain : AppColors.bgSoft;
    final surface = dark ? AppColors.darkSurface : AppColors.bgMain;
    final border = dark ? AppColors.darkBorder : AppColors.border;
    final examFormat = DateFormat('dd/MM, HH:mm');
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: background,
        title: const Text('Lập kế hoạch ôn tập'),
      ),
      bottomNavigationBar: ColoredBox(
        color: background,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: const ValueKey('apply-review-plan'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed:
                _saving || proposal == null || showsSaved || plans.isLoading
                ? null
                : () => _save(proposal),
            child: Text(_saving ? 'Đang lưu…' : 'Áp dụng lịch ôn tập'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          PaperCard(
            backgroundColor: surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _heading(context, 'Thiết lập lịch ôn'),
                const SizedBox(height: 12),
                _label(context, 'Kỳ thi mục tiêu'),
                const SizedBox(height: 8),
                if (exams.isLoading && upcoming.isEmpty)
                  const LinearProgressIndicator()
                else if (exams.hasError)
                  TextButton(
                    onPressed: () => ref.invalidate(examsProvider),
                    child: const Text('Không tải được kỳ thi. Thử lại'),
                  )
                else
                  InputDecorator(
                    decoration: _decoration(surface, border),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        key: const ValueKey('target-exam'),
                        isExpanded: true,
                        isDense: true,
                        iconEnabledColor: theme.colorScheme.primary,
                        dropdownColor: surface,
                        value: selected?.exam.id,
                        hint: Text(
                          upcoming.isEmpty
                              ? 'Chưa có kỳ thi sắp tới'
                              : 'Chọn kỳ thi',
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
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label(context, 'Bắt đầu từ'),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            key: const ValueKey('review-start-date'),
                            style: OutlinedButton.styleFrom(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              minimumSize: const Size.fromHeight(45),
                              backgroundColor: surface,
                              foregroundColor: theme.colorScheme.onSurface,
                              side: BorderSide(color: border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _saving || examDay == null
                                ? null
                                : () => _chooseStart(start, today, examDay),
                            child: Text(DateFormat('dd/MM/yyyy').format(start)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label(context, 'Mỗi ngày'),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: ValueKey((
                              'review-minutes',
                              selected?.exam.id,
                              saved?.minutesPerDay,
                            )),
                            initialValue: minutes,
                            enabled: selected != null && !_saving,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: _decoration(surface, border).copyWith(
                              suffixText: 'phút',
                              suffixIcon: Icon(
                                Icons.schedule,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            onChanged: (value) =>
                                setState(() => _minutes = value),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _heading(context, 'Ngày bạn có thể học'),
                const SizedBox(height: 12),
                if (examDay == null)
                  const Text('Chọn kỳ thi để xem ngày có thể học.')
                else
                  SingleChildScrollView(
                    key: ValueKey(('review-date-list', start, examDay)),
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var offset = 0; offset < 7; offset++)
                          if (!shiftStudyDay(
                            start,
                            offset,
                          ).isAfter(examDay)) ...[
                            _dateCell(
                              context,
                              shiftStudyDay(start, offset),
                              weekdays,
                              surface,
                            ),
                            const SizedBox(width: 6),
                          ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _heading(context, 'Phân bổ đề xuất'),
          const SizedBox(height: 12),
          if (preview == null)
            const _PlanNote(text: 'Chọn kỳ thi để xem phân bổ đề xuất.')
          else
            preview.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => _PlanNote(
                text: error is FormatException
                    ? error.message
                    : 'Không tải được chủ đề ôn tập.',
                warning: true,
              ),
              data: (plan) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final day in plan.days) ...[
                    _ReviewDayCard(
                      day: day,
                      examStart: plan.exam.startsAt.toLocal(),
                    ),
                    const SizedBox(height: 8),
                  ],
                  _PlanNote(text: _summary(plan, saved: showsSaved)),
                ],
              ),
            ),
          const SizedBox(height: 16),
          _heading(context, 'Kế hoạch đã lưu'),
          const SizedBox(height: 8),
          plans.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => TextButton(
              onPressed: () => ref.invalidate(plansProvider),
              child: const Text('Không tải được kế hoạch. Thử lại'),
            ),
            data: (items) => items.isEmpty
                ? const Text('Chưa có kế hoạch ôn thi.')
                : Column(
                    children: [
                      for (final plan in items)
                        ExpansionTile(
                          key: PageStorageKey(plan.exam.id),
                          initiallyExpanded:
                              selected == null &&
                              plan.exam.id == widget.initialExamId,
                          tilePadding: EdgeInsets.zero,
                          title: Text(plan.exam.courseName),
                          subtitle: Text(
                            'Thi ${examFormat.format(plan.exam.startsAt.toLocal())} · ${plan.minutesPerDay} phút/ngày',
                          ),
                          children: [
                            for (final day in plan.days)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _ReviewDayCard(
                                  day: day,
                                  examStart: plan.exam.startsAt.toLocal(),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _dateCell(
    BuildContext context,
    DateTime day,
    Set<int> weekdays,
    Color surface,
  ) {
    final theme = Theme.of(context);
    final selected = weekdays.contains(day.weekday);
    final weekday = day.weekday == DateTime.sunday
        ? 'CN'
        : 'T${day.weekday + 1}';
    final foreground = selected
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;
    void toggle() {
      setState(() {
        final updated = Set<int>.of(weekdays);
        if (!updated.remove(day.weekday)) updated.add(day.weekday);
        _weekdays = updated;
      });
    }

    return Semantics(
      button: true,
      enabled: !_saving,
      selected: selected,
      label: '$weekday, ${DateFormat('dd/MM').format(day)}',
      onTap: _saving ? null : toggle,
      child: ExcludeSemantics(
        child: Material(
          color: selected ? theme.colorScheme.primary : surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            key: ValueKey(('review-day', day)),
            borderRadius: BorderRadius.circular(12),
            onTap: _saving ? null : toggle,
            child: SizedBox(
              width: 83,
              height: 54,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekday,
                    style: TextStyle(color: foreground, fontSize: 11),
                  ),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      color: foreground,
                      fontSize: 16,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _summary(ExamReviewPlan plan, {required bool saved}) {
  final topics = plan.days.fold(0, (count, day) => count + day.topics.length);
  return '${saved ? 'Đã lưu · ' : ''}${topics * ExamReviewPlan.topicMinutes} phút ôn · $topics chủ đề · ${plan.days.length} buổi';
}

InputDecoration _decoration(Color surface, Color borderColor) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: borderColor),
  );
  return InputDecoration(
    filled: true,
    fillColor: surface,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: border,
    enabledBorder: border,
    disabledBorder: border,
    suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 42),
  );
}

Widget _label(BuildContext context, String label) => Text(
  label,
  style: Theme.of(
    context,
  ).textTheme.bodyMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
);

Widget _heading(BuildContext context, String label) => Text(
  label,
  style: Theme.of(
    context,
  ).textTheme.titleMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
);

class _ReviewDayCard extends StatelessWidget {
  const _ReviewDayCard({required this.day, required this.examStart});
  final ReviewDay day;
  final DateTime examStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final duration = day.topics.length * ExamReviewPlan.topicMinutes;
    return PaperCard(
      backgroundColor: dark ? AppColors.darkSurface : AppColors.bgMain,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 60,
            child: Text(
              DateFormat('dd/MM').format(day.day),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  day.topics.join(' · '),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$duration phút'
                  '${DateUtils.isSameDay(day.day, examStart) ? ' · Trước ${DateFormat('HH:mm').format(examStart)}' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: dark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    return PaperCard(
      backgroundColor: dark
          ? AppColors.darkSurfaceElevated
          : warning
          ? AppColors.bgWarm
          : AppColors.successSurface,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: Theme.of(context).colorScheme.primary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
