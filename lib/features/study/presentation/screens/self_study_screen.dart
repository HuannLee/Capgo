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
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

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
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final now = DateTime.now();
    final today = studyDay(now);
    final monday = shiftStudyDay(today, DateTime.monday - now.weekday);
    final sunday = shiftStudyDay(monday, 6);
    final date = DateFormat('dd/MM');
    final sessionsProvider = focusSessionsProvider(userId);
    final statistics = ref
        .watch(sessionsProvider)
        .whenData(FocusStatistics.new);

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Tổng quan tự học',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 13.5,
                color: secondaryText,
              ),
              const SizedBox(width: 6),
              Text(
                '${date.format(monday)} – ${DateFormat('dd/MM/yyyy').format(sunday)}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: secondaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          statistics.when(
            loading: () => Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  color: primary,
                  backgroundColor: softFill,
                ),
              ),
            ),
            error: (_, _) => Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: TextButton(
                onPressed: () => ref.invalidate(sessionsProvider),
                style: TextButton.styleFrom(foregroundColor: primary),
                child: const Text(
                  'Không tải được phiên học. Thử lại',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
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

          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Việc ưu tiên',
              style: _sectionTitle(textPrimary),
            ),
          ),
          _PriorityCard(
            userId: userId,
            now: now,
            onAdd: () => _addGoal(context, ref),
          ),

          const SizedBox(height: 16),

          _StudyTools(
            userId: userId,
            now: now,
            surface: surface,
            softFill: softFill,
            borderColor: borderColor,
            primary: primary,
            textPrimary: textPrimary,
          ),

          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Nhịp học trong tuần',
                        style: _sectionTitle(textPrimary),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('overview-report'),
                      style: TextButton.styleFrom(
                        foregroundColor: primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () =>
                          openSelfStudy(context, FocusReportScreen.new),
                      child: const Text('Xem báo cáo'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                statistics.when(
                  loading: () => ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      color: primary,
                      backgroundColor: softFill,
                    ),
                  ),
                  error: (_, _) => Text(
                    'Không tải được biểu đồ.',
                    style: TextStyle(fontSize: 13, color: secondaryText),
                  ),
                  data: (stats) {
                    final durations = _weekDurations(stats, monday);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FocusBars(
                          start: monday,
                          today: today,
                          daily: durations,
                          labelColor: secondaryText,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          durations.every((day) => day == Duration.zero)
                              ? 'Chưa có phiên học trong khoảng này.'
                              : _todaySummary(stats, today),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: secondaryText,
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

TextStyle _sectionTitle(Color color) => TextStyle(
      fontWeight: FontWeight.w800,
      fontSize: 15.5,
      letterSpacing: -0.2,
      color: color,
    );

class _WeeklyOverview extends StatelessWidget {
  const _WeeklyOverview({required this.total, required this.streak});
  final Duration total;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: warmFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tuần này', style: _sectionTitle(textPrimary)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StudyMetric(
                    value: _weeklyMetric(total),
                    label: 'Thời gian đã học',
                    color: primary,
                    muted: secondaryText,
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: borderColor,
                ),
                Expanded(
                  child: _StudyMetric(
                    value: '$streak ngày',
                    label: 'Học liên tiếp',
                    color: isDark ? AppColors.sage : AppColors.success,
                    muted: secondaryText,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 23,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: muted),
        ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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

    if (title == null && (goals.isLoading || plans.isLoading)) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            color: primary,
            backgroundColor: softFill,
          ),
        ),
      );
    }
    if (title == null && (goals.hasError || plans.hasError)) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
        ),
        child: TextButton(
          onPressed: () {
            ref.invalidate(goalsProvider);
            ref.invalidate(plansProvider);
          },
          style: TextButton.styleFrom(foregroundColor: primary),
          child: const Text(
            'Không tải được mục tiêu. Thử lại',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
    }
    final subtitle = title == null
        ? 'Chưa có mục tiêu tự học.'
        : personalGoal != null
        ? 'Mục tiêu tự học'
        : topic!.course;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: softFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor, width: 0.8),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.flag_outlined, size: 20, color: primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: primaryOnFill,
              minimumSize: const Size.fromHeight(46),
              shape: const StadiumBorder(),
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
            icon: Icon(
              title == null ? Icons.add_rounded : Icons.play_arrow_rounded,
              size: 19,
            ),
            label: Text(
              title == null ? 'Thêm mục tiêu' : 'Bắt đầu tập trung',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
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
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.textPrimary,
  });
  final String userId;
  final DateTime now;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color textPrimary;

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openSelfStudy(context, builder),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 20, color: primary),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.sage : AppColors.success,
                    ),
                  ),
                ],
              ],
            ),
          ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final now = DateTime.now();
    final monday = shiftStudyDay(studyDay(now), DateTime.monday - now.weekday);
    final start = _monthly
        ? DateTime(now.year, now.month + _offset)
        : shiftStudyDay(monday, 7 * _offset);
    final days = _monthly ? DateTime(start.year, start.month + 1, 0).day : 7;
    final format = DateFormat('dd/MM/yyyy');

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Báo cáo tập trung',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                // Pill Segmented Bar (Tuần / Tháng)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor, width: 0.8),
                  ),
                  child: Row(
                    children: [
                      for (final entry in const [
                        (false, 'Tuần'),
                        (true, 'Tháng'),
                      ])
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() {
                              _monthly = entry.$1;
                              _offset = 0;
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOut,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: _monthly == entry.$1
                                    ? surface
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: _monthly == entry.$1
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: isDark ? 0.28 : 0.07,
                                          ),
                                          blurRadius: 6,
                                          offset: const Offset(0, 1),
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                entry.$2,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: _monthly == entry.$1
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: _monthly == entry.$1
                                      ? textPrimary
                                      : secondaryText,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _PeriodCircleButton(
                      tooltip: 'Kỳ trước',
                      icon: Icons.chevron_left_rounded,
                      surface: softFill,
                      borderColor: borderColor,
                      iconColor: textPrimary,
                      onTap: () => setState(() => _offset--),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${format.format(start)} – ${format.format(shiftStudyDay(start, days - 1))}',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _PeriodCircleButton(
                      tooltip: 'Kỳ sau',
                      icon: Icons.chevron_right_rounded,
                      surface: softFill,
                      borderColor: borderColor,
                      iconColor: _offset == 0
                          ? secondaryText.withValues(alpha: 0.4)
                          : textPrimary,
                      onTap: _offset == 0
                          ? null
                          : () => setState(() => _offset++),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          ref
              .watch(focusSessionsProvider(widget.userId))
              .when(
                loading: () => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: CircularProgressIndicator(color: primary),
                  ),
                ),
                error: (_, _) => Center(
                  child: TextButton(
                    onPressed: () =>
                        ref.invalidate(focusSessionsProvider(widget.userId)),
                    style: TextButton.styleFrom(foregroundColor: primary),
                    child: const Text(
                      'Không tải được báo cáo. Thử lại',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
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

class _PeriodCircleButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color surface;
  final Color borderColor;
  final Color iconColor;
  final VoidCallback? onTap;

  const _PeriodCircleButton({
    required this.tooltip,
    required this.icon,
    required this.surface,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: surface,
        shape: CircleBorder(
          side: BorderSide(color: borderColor, width: 0.9),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 20, color: iconColor),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final daily = List.generate(days, (i) => stats.on(shiftStudyDay(start, i)));
    final total = daily.fold(Duration.zero, (a, b) => a + b);
    final activeDays = daily
        .where((duration) => duration > Duration.zero)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: warmFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tổng tập trung · ${_durationLabel(total)}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$activeDays ngày có phiên tập trung',
                style: TextStyle(fontSize: 13, color: secondaryText),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Thời gian theo ngày',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              if (total == Duration.zero)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Chưa có phiên học trong khoảng này.',
                    style: TextStyle(fontSize: 13, color: secondaryText),
                  ),
                ),
              _FocusBars(
                start: start,
                today: today,
                daily: daily,
                labelColor: secondaryText,
              ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final barColor = isDark ? AppColors.sage : AppColors.success;

    final dates = List.generate(daily.length, (i) => shiftStudyDay(start, i));
    final max = daily.fold(Duration.zero, (a, b) => a > b ? a : b);
    final labelStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: labelColor ??
          (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
    );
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
                DateUtils.isSameDay(dates[i], today) ? primary : barColor,
                softFill,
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
    TextStyle labelStyle,
    Color color,
    Color trackColor,
  ) {
    final description = '$dateLabel · ${_durationLabel(value)}';
    final fraction = max == Duration.zero
        ? 0.0
        : value.inMicroseconds / max.inMicroseconds;
    final barWidth = (width * 0.44).clamp(0.0, 22.0);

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
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Container(
                        width: barWidth,
                        height: _height,
                        decoration: BoxDecoration(
                          color: trackColor.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      Container(
                        key: ValueKey(('focus-bar', date)),
                        width: barWidth,
                        height: _height * fraction,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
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