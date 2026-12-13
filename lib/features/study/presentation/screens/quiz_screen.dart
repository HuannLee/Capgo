import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/quiz.dart';
import '../providers/practice_providers.dart';

Color _progressColor(bool isDark) =>
    isDark ? AppColors.sage : AppColors.success;

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key, this.clock});
  final DateTime Function()? clock;

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  static const _secondsPerQuestion = 30;
  late final _clock = widget.clock ?? DateTime.now;
  late final AppLifecycleListener _lifecycle;
  Timer? _ticker;
  QuizAttempt? _attempt;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _tick);
  }

  void _start(List<QuizQuestion> questions) {
    setState(() {
      _index = 0;
      _attempt = QuizAttempt(
        questions,
        startedAt: _clock(),
        duration: Duration(seconds: questions.length * _secondsPerQuestion),
      );
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  void _tick() {
    final attempt = _attempt;
    if (attempt == null || attempt.result != null) return;
    setState(() => attempt.expire(_clock()));
    if (attempt.result != null) _ticker?.cancel();
  }

  void _submit(QuizAttempt attempt) {
    setState(attempt.submit);
    _ticker?.cancel();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;

    final attempt = _attempt;

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Quiz trắc nghiệm',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      bottomNavigationBar: attempt != null && attempt.result == null
          ? Container(
              decoration: BoxDecoration(
                color: surface,
                border: Border(
                  top: BorderSide(color: borderColor, width: 0.8),
                ),
              ),
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: primaryOnFill,
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => _submit(attempt),
                  child: const Text(
                    'Nộp bài',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            )
          : null,
      body: switch ((attempt, attempt?.result)) {
        (final attempt?, final result?) => _buildResult(attempt, result),
        (final attempt?, null) => _buildQuestion(attempt),
        _ => _buildCatalog(),
      },
    );
  }

  Widget _buildCatalog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return ref
        .watch(quizQuestionsProvider)
        .when(
          loading: () => Center(
            child: CircularProgressIndicator(color: primary),
          ),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(quizQuestionsProvider),
              style: TextButton.styleFrom(foregroundColor: primary),
              child: const Text(
                'Không tải được câu hỏi. Thử lại',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          data: (questions) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: warmFill,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (questions.isEmpty)
                      Text(
                        'Chưa có câu hỏi để làm bài.',
                        style: TextStyle(fontSize: 14, color: secondaryText),
                      )
                    else ...[
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: borderColor),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.quiz_outlined,
                              size: 22,
                              color: primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sẵn sàng ôn luyện',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${questions.length} câu hỏi · ${questions.length * _secondsPerQuestion} giây',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => _start(questions),
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: primaryOnFill,
                          minimumSize: const Size(double.infinity, 48),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: const Text(
                          'Bắt đầu Quiz',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
  }

  Widget _buildQuestion(QuizAttempt attempt) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final progressColor = _progressColor(isDark);

    final question = attempt.questions[_index];
    final seconds = (attempt.remaining(_clock()).inMilliseconds / 1000).ceil();
    final time =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    final answer = attempt.answerAt(_index);

    return ListView(
      key: ValueKey(_index),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Progress & Timer Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Câu ${_index + 1}/${attempt.questions.length}',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: softFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.timer_outlined, size: 15, color: primary),
                        const SizedBox(width: 5),
                        Text(
                          time,
                          semanticsLabel: 'Thời gian còn lại: $time',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (_index + 1) / attempt.questions.length,
                  minHeight: 7,
                  backgroundColor: softFill,
                  color: progressColor,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Question Prompt Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: warmFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: isDark ? 0.2 : 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  question.course,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                question.prompt,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                  color: textPrimary,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Options List
        RadioGroup<int>(
          groupValue: answer,
          onChanged: (answer) {
            if (answer == null) return;
            setState(() => attempt.choose(_index, answer, _clock()));
            if (attempt.result != null) _ticker?.cancel();
          },
          child: Column(
            children: [
              for (var i = 0; i < question.options.length; i++) ...[
                Material(
                  color: answer == i ? warmFill : surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: answer == i ? primary : borderColor,
                      width: answer == i ? 1.5 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: RadioListTile<int>(
                    value: i,
                    activeColor: primary,
                    title: Text(
                      question.options[i],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            answer == i ? FontWeight.w700 : FontWeight.w500,
                        color: textPrimary,
                      ),
                    ),
                    selected: answer == i,
                    subtitle: answer == i
                        ? Text(
                            'Đã chọn',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Prev / Next Controls
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _index == 0 ? null : () => setState(() => _index--),
                style: OutlinedButton.styleFrom(
                  foregroundColor: textPrimary,
                  disabledForegroundColor:
                      secondaryText.withValues(alpha: 0.45),
                  side: BorderSide(color: borderColor),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 44),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.chevron_left_rounded, size: 19),
                label: const Text(
                  'Câu trước',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: _index == attempt.questions.length - 1
                    ? null
                    : () => setState(() => _index++),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,
                  disabledForegroundColor:
                      secondaryText.withValues(alpha: 0.45),
                  side: BorderSide(
                    color: _index == attempt.questions.length - 1
                        ? borderColor
                        : primary.withValues(alpha: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 44),
                  shape: const StadiumBorder(),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'Câu sau',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.chevron_right_rounded, size: 19),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildResult(QuizAttempt attempt, QuizResult result) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: warmFill,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.emoji_events_rounded,
                  size: 28,
                  color: primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Điểm ${result.correct}/${attempt.questions.length}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => _QuizReviewScreen(
                questions: attempt.questions,
                result: result,
              ),
            ),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: primaryOnFill,
            minimumSize: const Size(double.infinity, 48),
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.fact_check_outlined, size: 19),
          label: const Text(
            'Xem lại đáp án',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => setState(() => _attempt = null),
          style: OutlinedButton.styleFrom(
            foregroundColor: textPrimary,
            backgroundColor: surface,
            side: BorderSide(color: borderColor),
            minimumSize: const Size(double.infinity, 46),
            shape: const StadiumBorder(),
          ),
          child: const Text(
            'Về Quiz',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _QuizReviewScreen extends StatefulWidget {
  const _QuizReviewScreen({required this.questions, required this.result});
  final List<QuizQuestion> questions;
  final QuizResult result;

  @override
  State<_QuizReviewScreen> createState() => _QuizReviewScreenState();
}

class _QuizReviewScreenState extends State<_QuizReviewScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final correctColor = _progressColor(isDark);
    final correctBg = isDark
        ? AppColors.success.withValues(alpha: 0.2)
        : AppColors.successSurface;

    final question = widget.questions[_index];
    final answer = widget.result.answers[_index];
    final count = widget.questions.length;

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Giải thích đáp án',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        key: ValueKey(_index),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Progress Header Card
          Container(
            padding: const EdgeInsets.all(14),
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        question.course,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Câu ${_index + 1}/$count',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (_index + 1) / count,
                    minHeight: 7,
                    backgroundColor: softFill,
                    color: correctColor,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Question & Explanation Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: warmFill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.prompt,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    height: 1.4,
                    color: textPrimary,
                  ),
                ),
                if (answer == null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(
                        alpha: isDark ? 0.2 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Bạn chưa chọn đáp án',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Giải thích',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        question.explanation ??
                            'Câu hỏi này chưa có lời giải thích.',
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Reviewed Options
          for (var i = 0; i < question.options.length; i++) ...[
            Material(
              color: i == question.correctIndex
                  ? correctBg
                  : (i == answer ? warmFill : surface),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: i == question.correctIndex
                      ? AppColors.success
                      : (i == answer ? primary : borderColor),
                  width: (i == question.correctIndex || i == answer) ? 1.4 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Icon(
                  i == question.correctIndex
                      ? Icons.check_circle_rounded
                      : i == answer
                      ? Icons.cancel_outlined
                      : Icons.radio_button_unchecked,
                  color: i == question.correctIndex
                      ? correctColor
                      : i == answer
                      ? primary
                      : secondaryText,
                ),
                title: Text(
                  question.options[i],
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: (i == question.correctIndex || i == answer)
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: textPrimary,
                  ),
                ),
                subtitle: switch ((i == question.correctIndex, i == answer)) {
                  (true, true) => Text(
                    'Đáp án đúng · Bạn đã chọn',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: correctColor,
                    ),
                  ),
                  (true, false) => Text(
                    'Đáp án đúng',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: correctColor,
                    ),
                  ),
                  (false, true) => Text(
                    'Bạn đã chọn',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: primary,
                    ),
                  ),
                  _ => null,
                },
              ),
            ),
            const SizedBox(height: 8),
          ],

          const SizedBox(height: 10),

          // Navigation Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      _index == 0 ? null : () => setState(() => _index--),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textPrimary,
                    disabledForegroundColor:
                        secondaryText.withValues(alpha: 0.45),
                    side: BorderSide(color: borderColor),
                    minimumSize: const Size(0, 46),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.chevron_left_rounded, size: 19),
                  label: const Text(
                    'Câu trước',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _index + 1 == count
                      ? () => Navigator.of(context).pop()
                      : () => setState(() => _index++),
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: primaryOnFill,
                    minimumSize: const Size(0, 46),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    _index + 1 == count ? 'Về kết quả' : 'Câu sau',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}