import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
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
    final userId = ref.watch(
      authControllerProvider.select((auth) => auth.user?.id),
    );
    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tự học')),
        body: const Center(
          child: Text('Đăng nhập để sử dụng tiện ích tự học.'),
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
    final form = GlobalKey<FormState>();
    String title = '';
    final entered = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Thêm mục tiêu tự học'),
        content: Form(
          key: form,
          child: TextFormField(
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Tên mục tiêu'),
            onChanged: (value) => title = value.trim(),
            validator: (_) => title.isEmpty ? 'Nhập tên mục tiêu.' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialogContext, title);
              }
            },
            child: const Text('Lưu mục tiêu'),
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
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = dark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final background = dark ? AppColors.darkBgMain : AppColors.bgSoft;
    final surface = dark ? AppColors.darkSurface : AppColors.bgMain;
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: background,
        title: const Text('Tổng quan tự học'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            '${date.format(monday)} – ${DateFormat('dd/MM/yyyy').format(sunday)}',
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          const SizedBox(height: 12),
          statistics.when(
            loading: () => const PaperCard(child: LinearProgressIndicator()),
            error: (_, _) => PaperCard(
              child: TextButton(
                onPressed: () => ref.invalidate(sessionsProvider),
                child: const Text('Không tải được phiên học. Thử lại'),
              ),
            ),
            data: (stats) => _WeeklyOverview(
              total: _weekDurations(
                stats,
                monday,
              ).fold(Duration.zero, (total, day) => total + day),
              streak: stats.streak(now),
            ),
          ),
          const SizedBox(height: 20),
          Text('Việc ưu tiên', style: _sectionTitle(theme)),
          const SizedBox(height: 8),
          _PriorityCard(
            userId: userId,
            now: now,
            onAdd: () => _addGoal(context, ref),
          ),
          const SizedBox(height: 16),
          _StudyTools(userId: userId, now: now, surface: surface),
          const SizedBox(height: 16),
          PaperCard(
            backgroundColor: surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Nhịp học trong tuần',
                        style: _sectionTitle(theme),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('overview-report'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.only(left: 8),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () =>
                          openSelfStudy(context, FocusReportScreen.new),
                      child: const Text('Xem báo cáo'),
                    ),
                  ],
                ),
                statistics.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const Text('Không tải được biểu đồ.'),
                  data: (stats) {
                    final durations = _weekDurations(stats, monday);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        _FocusBars(
                          start: monday,
                          today: today,
                          daily: durations,
                          labelColor: muted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          durations.every((day) => day == Duration.zero)
                              ? 'Chưa có phiên học trong khoảng này.'
                              : _todaySummary(stats, today),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

List<Duration> _weekDurations(FocusStatistics stats, DateTime monday) =>
    List.generate(7, (i) => stats.on(shiftStudyDay(monday, i)));

TextStyle? _sectionTitle(ThemeData theme) => theme.textTheme.titleMedium
    ?.copyWith(fontWeight: FontWeight.w700, fontSize: 16);

class _WeeklyOverview extends StatelessWidget {
  const _WeeklyOverview({required this.total, required this.streak});
  final Duration total;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = dark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    return PaperCard(
      backgroundColor: dark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tuần này', style: _sectionTitle(theme)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _StudyMetric(
                  value: _weeklyMetric(total),
                  label: 'Thời gian đã học',
                  color: theme.colorScheme.primary,
                  muted: muted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StudyMetric(
                  value: '$streak ngày',
                  label: 'Học liên tiếp',
                  color: dark ? AppColors.sage : AppColors.success,
                  muted: muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StudyMetric extends StatelessWidget {
  const _StudyMetric({
    required this.value,
    required this.label,
    required this.color,
    required this.muted,
  });
  final String value;
  final String label;
  final Color color;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 25,
          ),
        ),
        const SizedBox(height: 3),
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
      ],
    );
  }
}

String _weeklyMetric(Duration total) {
  if (total.inHours > 0) {
    final hours = NumberFormat('0.#', 'vi').format(total.inMinutes / 60);
    return '$hours giờ';
  }
  return total.inMinutes == 0 && total > Duration.zero
      ? _durationLabel(total)
      : '${total.inMinutes} phút';
}

String _todaySummary(FocusStatistics stats, DateTime today) {
  final current = stats.on(today);
  final yesterday = stats.on(shiftStudyDay(today, -1));
  final duration =
      current.inMinutes > 0 &&
          current.inMinutes < 60 &&
          current.inSeconds.remainder(60) == 0
      ? '${current.inMinutes} phút'
      : _durationLabel(current);
  final summary = current == Duration.zero
      ? 'Hôm nay chưa có phiên học.'
      : 'Hôm nay $duration';
  if (yesterday == Duration.zero) return summary;
  final change = ((current.inMicroseconds / yesterday.inMicroseconds - 1) * 100)
      .round();
  if (change == 0) return '$summary · Bằng hôm qua';
  return '$summary · ${change > 0 ? 'Tăng' : 'Giảm'} ${change.abs()}% so với hôm qua';
}

class _PriorityCard extends ConsumerWidget {
  const _PriorityCard({
    required this.userId,
    required this.now,
    required this.onAdd,
  });
  final String userId;
  final DateTime now;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsProvider = studyGoalsProvider(userId);
    final plansProvider = reviewPlansProvider(userId);
    final goals = ref.watch(goalsProvider);
    final plans = ref.watch(plansProvider);
    final personalGoal = goals.valueOrNull?.firstOrNull;
    final plannedTopics = [
      for (final plan in plans.valueOrNull ?? const [])
        if (plan.exam.startsAt.isAfter(now))
          for (final day in plan.days)
            if (DateUtils.isSameDay(day.day, now) && day.topics.isNotEmpty)
              (
                title: day.topics.first,
                course: plan.exam.courseName,
                examTime: plan.exam.startsAt,
              ),
    ]..sort((a, b) => a.examTime.compareTo(b.examTime));
    final topic = plannedTopics.firstOrNull;
    final title = personalGoal ?? topic?.title;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    if (title == null && (goals.isLoading || plans.isLoading)) {
      return const PaperCard(child: LinearProgressIndicator());
    }
    if (title == null && (goals.hasError || plans.hasError)) {
      return PaperCard(
        child: TextButton(
          onPressed: () {
            ref.invalidate(goalsProvider);
            ref.invalidate(plansProvider);
          },
          child: const Text('Không tải được mục tiêu. Thử lại'),
        ),
      );
    }
    final subtitle = title == null
        ? 'Chưa có mục tiêu tự học.'
        : personalGoal != null
        ? 'Mục tiêu tự học'
        : topic!.course;
    return PaperCard(
      backgroundColor: dark ? AppColors.darkSurface : AppColors.bgMain,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: dark
                      ? AppColors.darkSurfaceElevated
                      : AppColors.bgWarm,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.flag_outlined,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null) Text(title, style: _sectionTitle(theme)),
                    Text(
                      subtitle,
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
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
            ),
            onPressed: title == null
                ? onAdd
                : () => openSelfStudy(
                    context,
                    ({required userId}) => PomodoroScreen(
                      userId: userId,
                      goalTitle: userId == this.userId ? title : null,
                    ),
                  ),
            icon: Icon(title == null ? Icons.add : Icons.play_arrow_rounded),
            label: Text(title == null ? 'Thêm mục tiêu' : 'Bắt đầu tập trung'),
          ),
        ],
      ),
    );
  }
}

class _StudyTools extends ConsumerWidget {
  const _StudyTools({
    required this.userId,
    required this.now,
    required this.surface,
  });
  final String userId;
  final DateTime now;
  final Color surface;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = ref.watch(flashcardDecksProvider(userId)).valueOrNull;
    final due = decks?.fold(0, (total, deck) => total + deck.due(now).length);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _tile(
                context,
                Icons.timer_outlined,
                'Pomodoro',
                PomodoroScreen.new,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _tile(
                context,
                Icons.event_note_outlined,
                'Kế hoạch ôn thi',
                ExamReviewScreen.new,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _tile(
                context,
                Icons.style_outlined,
                'Flashcard',
                FlashcardLibraryScreen.new,
                detail: due == null ? null : '$due thẻ đến hạn',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _tile(
                context,
                Icons.quiz_outlined,
                'Quiz',
                ({required userId}) => const QuizScreen(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String label,
    Widget Function({required String userId}) builder, {
    String? detail,
  }) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return PaperCard(
      backgroundColor: surface,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      onTap: () => openSelfStudy(context, builder),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 21, color: theme.colorScheme.primary),
            const SizedBox(height: 6),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (detail != null)
              Text(
                detail,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: dark ? AppColors.sage : AppColors.success,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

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
    final format = DateFormat('dd/MM/yyyy');
    final dark = Theme.of(context).brightness == Brightness.dark;
    final background = dark ? AppColors.darkBgMain : AppColors.bgSoft;
    final surface = dark ? AppColors.darkSurface : AppColors.bgMain;
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: background,
        title: const Text('Báo cáo tập trung'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          PaperCard(
            backgroundColor: surface,
            child: Column(
              children: [
                Center(
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Tuần')),
                      ButtonSegment(value: true, label: Text('Tháng')),
                    ],
                    selected: {_monthly},
                    onSelectionChanged: (selection) => setState(() {
                      _monthly = selection.single;
                      _offset = 0;
                    }),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'Kỳ trước',
                      onPressed: () => setState(() => _offset--),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Flexible(
                      child: Text(
                        '${format.format(start)} – ${format.format(shiftStudyDay(start, days - 1))}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Kỳ sau',
                      onPressed: _offset == 0
                          ? null
                          : () => setState(() => _offset++),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ref
              .watch(focusSessionsProvider(widget.userId))
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => TextButton(
                  onPressed: () =>
                      ref.invalidate(focusSessionsProvider(widget.userId)),
                  child: const Text('Không tải được báo cáo. Thử lại'),
                ),
                data: (sessions) => _FocusChart(
                  surface: surface,
                  today: now,
                  stats: FocusStatistics(sessions),
                  start: start,
                  days: days,
                ),
              ),
        ],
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

class _FocusChart extends StatelessWidget {
  const _FocusChart({
    required this.surface,
    required this.stats,
    required this.start,
    required this.days,
    required this.today,
  });

  final Color surface;
  final FocusStatistics stats;
  final DateTime start;
  final int days;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final daily = List.generate(days, (i) => stats.on(shiftStudyDay(start, i)));
    final total = daily.fold(Duration.zero, (a, b) => a + b);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final activeDays = daily
        .where((duration) => duration > Duration.zero)
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PaperCard(
          backgroundColor: dark
              ? AppColors.darkSurfaceElevated
              : AppColors.bgWarm,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tổng tập trung · ${_durationLabel(total)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text('$activeDays ngày có phiên tập trung'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PaperCard(
          backgroundColor: surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Thời gian theo ngày', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              if (total == Duration.zero)
                const Text('Chưa có phiên học trong khoảng này.'),
              _FocusBars(start: start, today: today, daily: daily),
            ],
          ),
        ),
      ],
    );
  }
}

class _FocusBars extends StatelessWidget {
  const _FocusBars({
    required this.start,
    required this.today,
    required this.daily,
    this.labelColor,
  });
  static const _weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const _height = 96.0;
  final DateTime start;
  final DateTime today;
  final List<Duration> daily;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final dates = List.generate(daily.length, (i) => shiftStudyDay(start, i));
    final max = daily.fold(Duration.zero, (a, b) => a > b ? a : b);
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(color: labelColor);
    final barColor = theme.brightness == Brightness.dark
        ? AppColors.sage
        : AppColors.success;
    final calendarLabel = DateFormat('dd/MM');
    final monthly = daily.length > _weekdays.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final groupWidth = constraints.maxWidth / _weekdays.length;
        final columnWidth = monthly ? 32.0 : groupWidth;
        final chart = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < dates.length; i++)
              _column(
                dates[i],
                daily[i],
                max,
                columnWidth,
                monthly ? '${dates[i].day}' : _weekdays[dates[i].weekday - 1],
                calendarLabel.format(dates[i]),
                labelStyle,
                DateUtils.isSameDay(dates[i], today)
                    ? theme.colorScheme.primary
                    : barColor,
              ),
          ],
        );
        return monthly
            ? SingleChildScrollView(
                key: ValueKey(start),
                scrollDirection: Axis.horizontal,
                child: chart,
              )
            : chart;
      },
    );
  }

  Widget _column(
    DateTime date,
    Duration value,
    Duration max,
    double width,
    String label,
    String dateLabel,
    TextStyle? labelStyle,
    Color color,
  ) {
    final description = '$dateLabel · ${_durationLabel(value)}';
    final fraction = max == Duration.zero
        ? 0.0
        : value.inMicroseconds / max.inMicroseconds;
    return Semantics(
      label: description,
      child: ExcludeSemantics(
        child: Tooltip(
          message: description,
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                SizedBox(
                  height: _height,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      key: ValueKey(('focus-bar', date)),
                      width: (width * 0.44).clamp(0.0, 22.0),
                      height: _height * fraction,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(label, style: labelStyle, maxLines: 1),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
