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
    final isDark = theme.brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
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
    final examFormat = DateFormat('dd/MM, HH:mm');

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Lập kế hoạch ôn tập',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: surface,
          border: Border(top: BorderSide(color: borderColor, width: 0.8)),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: FilledButton(
            key: const ValueKey('apply-review-plan'),
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: primaryOnFill,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            onPressed:
                _saving || proposal == null || showsSaved || plans.isLoading
                ? null
                : () => _save(proposal),
            child: Text(
              _saving ? 'Đang lưu…' : 'Áp dụng lịch ôn tập',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Setup Card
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
                _heading('Thiết lập lịch ôn', textPrimary),
                const SizedBox(height: 14),
                _label('Kỳ thi mục tiêu', secondaryText),
                const SizedBox(height: 6),
                if (exams.isLoading && upcoming.isEmpty)
                  LinearProgressIndicator(
                    color: primary,
                    backgroundColor: softFill,
                    borderRadius: BorderRadius.circular(999),
                  )
                else if (exams.hasError)
                  TextButton(
                    onPressed: () => ref.invalidate(examsProvider),
                    style: TextButton.styleFrom(foregroundColor: primary),
                    child: const Text('Không tải được kỳ thi. Thử lại'),
                  )
                else
                  InputDecorator(
                    decoration: _decoration(softFill, borderColor, primary),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        key: const ValueKey('target-exam'),
                        isExpanded: true,
                        isDense: true,
                        iconEnabledColor: primary,
                        dropdownColor: surface,
                        style: TextStyle(fontSize: 14, color: textPrimary),
                        value: selected?.exam.id,
                        hint: Text(
                          upcoming.isEmpty
                              ? 'Chưa có kỳ thi sắp tới'
                              : 'Chọn kỳ thi',
                          style: TextStyle(fontSize: 13.5, color: secondaryText),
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
                          _label('Bắt đầu từ', secondaryText),
                          const SizedBox(height: 6),
                          OutlinedButton(
                            key: const ValueKey('review-start-date'),
                            style: OutlinedButton.styleFrom(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              minimumSize: const Size.fromHeight(46),
                              backgroundColor: softFill,
                              foregroundColor: textPrimary,
                              side: BorderSide(color: borderColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _saving || examDay == null
                                ? null
                                : () => _chooseStart(start, today, examDay),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 16,
                                  color: primary,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    DateFormat('dd/MM/yyyy').format(start),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Mỗi ngày', secondaryText),
                          const SizedBox(height: 6),
                          TextFormField(
                            key: ValueKey((
                              'review-minutes',
                              selected?.exam.id,
                              saved?.minutesPerDay,
                            )),
                            initialValue: minutes,
                            enabled: selected != null && !_saving,
                            style: TextStyle(fontSize: 14, color: textPrimary),
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: _decoration(
                              softFill,
                              borderColor,
                              primary,
                            ).copyWith(
                              suffixText: 'phút',
                              suffixStyle: TextStyle(
                                fontSize: 12.5,
                                color: secondaryText,
                              ),
                              suffixIcon: Icon(
                                Icons.schedule_rounded,
                                size: 18,
                                color: primary,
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
                const SizedBox(height: 16),
                _heading('Ngày bạn có thể học', textPrimary),
                const SizedBox(height: 10),
                if (examDay == null)
                  Text(
                    'Chọn kỳ thi để xem ngày có thể học.',
                    style: TextStyle(fontSize: 13, color: secondaryText),
                  )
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
                              day: shiftStudyDay(start, offset),
                              weekdays: weekdays,
                              softFill: softFill,
                              borderColor: borderColor,
                              primary: primary,
                              primaryOnFill: primaryOnFill,
                              textPrimary: textPrimary,
                              secondaryText: secondaryText,
                            ),
                            const SizedBox(width: 8),
                          ],
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Proposal Section
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: _heading('Phân bổ đề xuất', textPrimary),
          ),
          if (preview == null)
            const _PlanNote(text: 'Chọn kỳ thi để xem phân bổ đề xuất.')
          else
            preview.when(
              loading: () => LinearProgressIndicator(
                color: primary,
                backgroundColor: softFill,
                borderRadius: BorderRadius.circular(999),
              ),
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
                  const SizedBox(height: 4),
                  _PlanNote(text: _summary(plan, saved: showsSaved)),
                ],
              ),
            ),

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
              style: TextButton.styleFrom(foregroundColor: primary),
              child: const Text('Không tải được kế hoạch. Thử lại'),
            ),
            data: (items) => items.isEmpty
                ? Text(
                    'Chưa có kế hoạch ôn thi.',
                    style: TextStyle(fontSize: 13, color: secondaryText),
                  )
                : Column(
                    children: [
                      for (final plan in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: borderColor),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Theme(
                              data: theme.copyWith(
                                dividerColor: Colors.transparent,
                              ),
                              child: ExpansionTile(
                                key: PageStorageKey(plan.exam.id),
                                initiallyExpanded:
                                    selected == null &&
                                    plan.exam.id == widget.initialExamId,
                                tilePadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 2,
                                ),
                                childrenPadding: const EdgeInsets.fromLTRB(
                                  12,
                                  0,
                                  12,
                                  12,
                                ),
                                iconColor: primary,
                                collapsedIconColor: secondaryText,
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
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _dateCell({
    required DateTime day,
    required Set<int> weekdays,
    required Color softFill,
    required Color borderColor,
    required Color primary,
    required Color primaryOnFill,
    required Color textPrimary,
    required Color secondaryText,
  }) {
    final selected = weekdays.contains(day.weekday);
    final weekday = day.weekday == DateTime.sunday
        ? 'CN'
        : 'T${day.weekday + 1}';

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
          color: selected ? primary : softFill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
            side: BorderSide(
              color: selected ? primary : borderColor,
              width: 0.9,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey(('review-day', day)),
            onTap: _saving ? null : toggle,
            child: SizedBox(
              width: 68,
              height: 54,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekday,
                    style: TextStyle(
                      color: selected ? primaryOnFill : secondaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      color: selected ? primaryOnFill : textPrimary,
                      fontSize: 16,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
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

InputDecoration _decoration(
  Color fillColor,
  Color borderColor,
  Color primary,
) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: borderColor),
  );
  return InputDecoration(
    filled: true,
    fillColor: fillColor,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: border,
    enabledBorder: border,
    disabledBorder: border,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: primary, width: 1.5),
    ),
    suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 42),
  );
}

Widget _label(String label, Color color) => Text(
      label,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    );

Widget _heading(String label, Color color) => Text(
      label,
      style: TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    );

class _ReviewDayCard extends StatelessWidget {
  const _ReviewDayCard({required this.day, required this.examStart});
  final ReviewDay day;
  final DateTime examStart;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final duration = day.topics.length * ExamReviewPlan.topicMinutes;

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
                Text(
                  day.topics.join(' · '),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$duration phút'
                  '${DateUtils.isSameDay(day.day, examStart) ? ' · Trước ${DateFormat('HH:mm').format(examStart)}' : ''}',
                  style: TextStyle(
                    fontSize: 12,
                    color: secondaryText,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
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
          color: (warning ? AppColors.danger : AppColors.success)
              .withValues(alpha: 0.35),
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