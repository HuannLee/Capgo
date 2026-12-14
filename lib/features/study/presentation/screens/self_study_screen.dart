import '../widgets/study_ui.dart';
import '../widgets/priorities.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/pomodoro.dart';
import '../providers/practice_providers.dart';
import '../providers/self_study_providers.dart';
import 'exam_review_screen.dart';
import 'flashcard_screen.dart';
import 'pomodoro_screen.dart';
import 'quiz_screen.dart';

void openSelfStudy(
  BuildContext context,
  Widget Function({required String userId}) builder,
) {
  Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(builder: (_) => SelfStudyAccountScope(builder: builder)),
  );
}

class SelfStudyAccountScope extends ConsumerWidget {
  const SelfStudyAccountScope({super.key, required this.builder});
  final Widget Function({required String userId}) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    final userId = ref.watch(
      authControllerProvider.select((auth) => auth.user?.id),
    );
    if (userId == null) {
      return Scaffold(
        backgroundColor: canvas,
        appBar: AppBar(
          backgroundColor: canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Tự học',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
        ),
        body: Center(
          child: Text(
            'Đăng nhập để sử dụng tiện ích tự học.',
            style: TextStyle(fontSize: 14, color: secondaryText),
          ),
        ),
      );
    }
    return KeyedSubtree(
      key: ValueKey(userId),
      child: builder(userId: userId),
    );
  }
}

class SelfStudyScreen extends ConsumerWidget {
  const SelfStudyScreen({super.key, required this.userId});
  final String userId;

  Future<void> _addGoal(BuildContext context, WidgetRef ref) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill = isDark
        ? AppColors.darkSurfaceElevated
        : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    final form = GlobalKey<FormState>();
    String title = '';
    final entered = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        title: Text(
          'Thêm mục tiêu tự học',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: TextFormField(
              autofocus: true,
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: InputDecoration(
                labelText: 'Tên mục tiêu',
                labelStyle: TextStyle(fontSize: 13, color: secondaryText),
                filled: true,
                fillColor: softFill,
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
              onChanged: (value) => title = value.trim(),
              validator: (_) => title.isEmpty ? 'Nhập tên mục tiêu.' : null,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: TextButton.styleFrom(foregroundColor: secondaryText),
            child: const Text(
              'Hủy',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialogContext, title);
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: primaryOnFill,
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Lưu mục tiêu',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (entered == null || !context.mounted) return;
    try {
      await ref.read(studyGoalRepositoryProvider).addGoal(userId, entered);
      if (context.mounted) ref.invalidate(studyGoalsProvider(userId));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không lưu được mục tiêu tự học.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = studyDay(now);
    final monday = shiftStudyDay(today, DateTime.monday - now.weekday);
    final sunday = shiftStudyDay(monday, 6);
    final date = DateFormat('dd/MM');
    final sessionsProvider = focusSessionsProvider(userId);
    final statistics = ref
        .watch(sessionsProvider)
        .whenData(FocusStatistics.new);
    final decks = ref.watch(flashcardDecksProvider(userId)).valueOrNull;
    final due = decks?.fold(0, (total, deck) => total + deck.due(now).length);
    final quizzes = ref.watch(quizQuestionsProvider).valueOrNull;
    final exams =
        ref
            .watch(reviewExamsProvider(userId))
            .valueOrNull
            ?.where((e) => e.exam.startsAt.isAfter(now))
            .toList()
          ?..sort((a, b) => a.exam.startsAt.compareTo(b.exam.startsAt));
    Widget tool(
      IconData icon,
      String name,
      String info,
      Widget Function({required String userId}) builder,
    ) => Expanded(
      child: StudyBox(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 21, color: context.coffee),
                Icon(Icons.chevron_right, size: 15, color: context.coffee),
              ],
            ),
            const SizedBox(height: 10),
            Text(name, style: strong.copyWith(fontSize: 15)),
            Text(info, style: TextStyle(color: context.muted, fontSize: 12)),
          ],
        ),
        padding: 14,
        height: 108,
        onTap: () => openSelfStudy(context, builder),
      ),
    );
    Widget pair(Widget a, Widget b) => IntrinsicHeight(
      child: Row(
        spacing: 10,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [a, b],
      ),
    );
    return Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar('Tổng quan tự học'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              statistics.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => TextButton(
                  onPressed: () => ref.invalidate(sessionsProvider),
                  child: const Text('Không tải được phiên học. Thử lại'),
                ),
                data: (stats) => StudyBox(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      spreadStudy(
                        Text(
                          'TUẦN ${date.format(monday)}–${date.format(sunday)}',
                          style: strong.copyWith(
                            fontSize: 12,
                            color: context.coffee,
                          ),
                        ),
                        TextButton(
                          key: const ValueKey('overview-report'),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            foregroundColor: context.coffee,
                          ),
                          onPressed: () =>
                              openSelfStudy(context, FocusReportScreen.new),
                          child: const Text('Xem báo cáo ›'),
                        ),
                      ),
                      WeeklyTarget(
                        userId,
                        _weekDurations(
                          stats,
                          monday,
                        ).fold(Duration.zero, (a, b) => a + b),
                      ),
                    ],
                  ),
                  fill: context.sand,
                  height: 169,
                ),
              ),
              const SizedBox(height: 12),
              Priorities(userId, now, () => _addGoal(context, ref)),
              const SizedBox(height: 12),
              const Text('Công cụ tự học', style: heading),
              const SizedBox(height: 12),
              pair(
                tool(
                  Icons.timer_outlined,
                  'Pomodoro',
                  '${PomodoroMode.focus.minutes} phút tập trung',
                  PomodoroScreen.new,
                ),
                tool(
                  Icons.style_outlined,
                  'Flashcard',
                  due == null ? 'Ôn thẻ' : '$due thẻ đến hạn',
                  FlashcardLibraryScreen.new,
                ),
              ),
              const SizedBox(height: 10),
              pair(
                tool(
                  Icons.fact_check_outlined,
                  'Quiz',
                  quizzes == null
                      ? 'Luyện tập'
                      : '${quizzes.length} câu luyện tập',
                  ({required userId}) =>
                      QuizScreen(userId: userId, fromOverview: true),
                ),
                tool(
                  Icons.calendar_month_outlined,
                  'Kế hoạch ôn',
                  exams == null || exams.isEmpty
                      ? 'Lập lịch ôn'
                      : 'Thi vào ${date.format(exams.first.exam.startsAt.toLocal())}',
                  ExamReviewScreen.new,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

List<Duration> _weekDurations(FocusStatistics stats, DateTime monday) =>
    List.generate(7, (i) => stats.on(shiftStudyDay(monday, i)));

class FocusReportScreen extends ConsumerStatefulWidget {
  const FocusReportScreen({super.key, required this.userId});
  final String userId;

  @override
  ConsumerState<FocusReportScreen> createState() => _FocusReportScreenState();
}

class _FocusReportScreenState extends ConsumerState<FocusReportScreen> {
  bool _monthly = false;
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = shiftStudyDay(studyDay(now), DateTime.monday - now.weekday);
    final start = _monthly
        ? DateTime(now.year, now.month + _offset)
        : shiftStudyDay(monday, 7 * _offset);
    final days = _monthly ? DateTime(start.year, start.month + 1, 0).day : 7;
    final until = shiftStudyDay(start, days);
    final p = focusSessionsProvider(widget.userId);
    return Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar('Báo cáo tập trung'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AcademicTabs(
                const ['Tuần này', 'Tháng này'],
                _monthly ? 1 : 0,
                (i) => setState(() {
                  _monthly = i == 1;
                  _offset = 0;
                }),
              ),
              const SizedBox(height: 18),
              ref
                  .watch(p)
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(p),
                      child: const Text('Không tải được báo cáo. Thử lại'),
                    ),
                    data: (sessions) {
                      final stats = FocusStatistics(sessions);
                      final from = start;
                      final daily = List.generate(
                        days,
                        (i) => stats.on(shiftStudyDay(start, i)),
                      );
                      final total = daily.fold(Duration.zero, (a, b) => a + b);
                      final activeDays = daily
                          .where((duration) => duration > Duration.zero)
                          .length;
                      final rows =
                          sessions
                              .where(
                                (s) => s.within(from, until) > Duration.zero,
                              )
                              .toList()
                            ..sort(
                              (a, b) => b.intervals.last.end.compareTo(
                                a.intervals.last.end,
                              ),
                            );
                      final groups = <String, Duration>{};
                      String label(FocusSession s) =>
                          s.courseName ??
                          (s.courseId == null
                              ? 'Tự học không gắn môn'
                              : 'Môn đã lưu');
                      for (final s in rows) {
                        groups.update(
                          label(s),
                          (d) => d + s.within(from, until),
                          ifAbsent: () => s.within(from, until),
                        );
                      }
                      String duration(Duration d) =>
                          '${d.inMinutes} phút ${d.inSeconds % 60} giây';
                      final count = rows
                          .where(
                            (s) =>
                                s.completed == true &&
                                !s.intervals.last.end.isBefore(from) &&
                                s.intervals.last.end.isBefore(until),
                          )
                          .length;
                      final max = daily.fold<int>(
                        0,
                        (n, d) => d.inMilliseconds > n ? d.inMilliseconds : n,
                      );
                      Widget bar(int i) {
                        final day = shiftStudyDay(start, i);
                        final active = DateUtils.isSameDay(day, now);
                        final value = daily[i];
                        return Tooltip(
                          message:
                              '${DateFormat("dd/MM").format(day)} · ${_durationLabel(value)}',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                key: ValueKey(('focus-bar', day)),
                                width: 25,
                                height: value == Duration.zero || max == 0
                                    ? 3
                                    : 105 * value.inMilliseconds / max,
                                decoration: BoxDecoration(
                                  color: value == Duration.zero
                                      ? context.line
                                      : active
                                      ? context.coffee
                                      : context.olive.withValues(alpha: .65),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              const SizedBox(height: 10),
                              FittedBox(
                                child: Text(
                                  _monthly
                                      ? '${i + 1}'
                                      : i == 6
                                      ? 'CN'
                                      : 'T${i + 2}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: active
                                        ? context.coffee
                                        : context.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          StudyBox(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisAlignment: MainAxisAlignment.center,
                              spacing: 8,
                              children: [
                                Text(
                                  'THỜI GIAN HỌC',
                                  style: strong.copyWith(
                                    fontSize: 12,
                                    color: context.coffee,
                                  ),
                                ),
                                spreadStudy(
                                  Text(
                                    focusTime(total),
                                    style: heading.copyWith(fontSize: 30),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '$count phiên hoàn thành',
                                        style: strong.copyWith(fontSize: 12),
                                      ),
                                      Text(
                                        '${stats.streak(now)} ngày liên tiếp',
                                        style: strong.copyWith(
                                          fontSize: 12,
                                          color: context.olive,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            fill: context.sand,
                            height: 117,
                          ),
                          const SizedBox(height: 18),
                          StudyBox(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                spreadStudy(
                                  Text(
                                    _monthly
                                        ? 'Nhịp học trong tháng'
                                        : 'Nhịp học trong tuần',
                                    style: strong,
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Kỳ trước',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            setState(() => _offset--),
                                        icon: const Icon(
                                          Icons.chevron_left,
                                          size: 18,
                                        ),
                                      ),
                                      Text(
                                        _monthly
                                            ? DateFormat(
                                                'MM/yyyy',
                                              ).format(start)
                                            : '${DateFormat("dd/MM").format(start)}–${DateFormat("dd/MM").format(shiftStudyDay(until, -1))}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      IconButton(
                                        tooltip: 'Kỳ sau',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: _offset == 0
                                            ? null
                                            : () => setState(() => _offset++),
                                        icon: const Icon(
                                          Icons.chevron_right,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  height: 145,
                                  child: _monthly
                                      ? SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Row(
                                            children: [
                                              for (int i = 0; i < days; i++)
                                                SizedBox(
                                                  width: 38,
                                                  child: bar(i),
                                                ),
                                            ],
                                          ),
                                        )
                                      : Row(
                                          children: [
                                            for (int i = 0; i < days; i++)
                                              Expanded(child: bar(i)),
                                          ],
                                        ),
                                ),
                                if (rows.isEmpty)
                                  const Text(
                                    'Chưa có phiên học trong khoảng này.',
                                  ),
                              ],
                            ),
                          ),
                          if (rows.isNotEmpty) sectionTitle('Phiên gần nhất'),
                          for (final s in rows.take(10))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: StudyBox(
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s.taskTitle ?? label(s),
                                            style: strong,
                                          ),
                                          Text(
                                            DateFormat('dd/MM · HH:mm').format(
                                              s.intervals.first.start.toLocal(),
                                            ),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: context.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      fit: FlexFit.loose,
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          focusTime(s.within(from, until)),
                                          style: strong.copyWith(
                                            color: context.coffee,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                height: 74,
                              ),
                            ),
                          if (rows.isNotEmpty)
                            ExpansionTile(
                              title: Text(
                                '$activeDays ngày có phiên tập trung',
                              ),
                              subtitle: Text(
                                'Tổng tập trung · ${_durationLabel(total)}',
                              ),
                              children: [
                                if (_offset == 0)
                                  Text(_todaySummary(stats, studyDay(now))),
                                if (rows.any((s) => s.completed == null))
                                  const Text(
                                    'Phiên cũ chưa rõ trạng thái vẫn tính thời gian.',
                                  ),
                                for (final e in groups.entries)
                                  ListTile(
                                    title: Text(e.key),
                                    subtitle: Text(duration(e.value)),
                                  ),
                              ],
                            ),
                        ],
                      );
                    },
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

String _durationLabel(Duration duration) {
  if (duration.inHours > 0) {
    return '${duration.inHours} giờ ${duration.inMinutes.remainder(60)} phút';
  }
  if (duration.inMinutes > 0) {
    return '${duration.inMinutes} phút ${duration.inSeconds.remainder(60)} giây';
  }
  if (duration > Duration.zero && duration.inSeconds == 0) return '< 1 giây';
  return '${duration.inSeconds} giây';
}

String _todaySummary(FocusStatistics stats, DateTime today) {
  final current = stats.on(today);
  final yesterday = stats.on(shiftStudyDay(today, -1));
  final duration =
      current.inMinutes > 0 &&
          current.inMinutes < 60 &&
          current.inSeconds.remainder(60) == 0
      ? '${current.inMinutes} phút'
      : focusTime(current);
  final summary = current == Duration.zero
      ? 'Hôm nay chưa có phiên học.'
      : 'Hôm nay $duration';
  if (yesterday == Duration.zero) return summary;
  final change = ((current.inMicroseconds / yesterday.inMicroseconds - 1) * 100)
      .round();
  if (change == 0) return '$summary · Bằng hôm qua';
  return '$summary · ${change > 0 ? 'Tăng' : 'Giảm'} ${change.abs()}% so với hôm qua';
}
