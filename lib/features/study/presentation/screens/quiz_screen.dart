import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/quiz.dart';
import '../providers/practice_providers.dart';

Color _background(ThemeData theme) => theme.brightness == Brightness.dark
    ? AppColors.darkBgMain
    : AppColors.bgSoft;

Color _warmSurface(ThemeData theme) => theme.brightness == Brightness.dark
    ? AppColors.darkSurfaceElevated
    : AppColors.bgWarm;

Color _progressColor(ThemeData theme) =>
    theme.brightness == Brightness.dark ? AppColors.sage : AppColors.success;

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
    final attempt = _attempt;
    final background = _background(Theme.of(context));
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: background,
        title: const Text('Quiz trắc nghiệm'),
      ),
      bottomNavigationBar: attempt != null && attempt.result == null
          ? SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => _submit(attempt),
                child: const Text('Nộp bài'),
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

  Widget _buildCatalog() => ref
      .watch(quizQuestionsProvider)
      .when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(quizQuestionsProvider),
            child: const Text('Không tải được câu hỏi. Thử lại'),
          ),
        ),
        data: (questions) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            PaperCard(
              backgroundColor: _warmSurface(Theme.of(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (questions.isEmpty)
                    const Text('Chưa có câu hỏi để làm bài.')
                  else ...[
                    Text(
                      '${questions.length} câu hỏi · ${questions.length * _secondsPerQuestion} giây',
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => _start(questions),
                      child: const Text('Bắt đầu Quiz'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );

  Widget _buildQuestion(QuizAttempt attempt) {
    final question = attempt.questions[_index];
    final seconds = (attempt.remaining(_clock()).inMilliseconds / 1000).ceil();
    final time =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    final theme = Theme.of(context);
    final answer = attempt.answerAt(_index);
    return ListView(
      key: ValueKey(_index),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        PaperCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Câu ${_index + 1}/${attempt.questions.length}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      time,
                      semanticsLabel: 'Thời gian còn lại: $time',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (_index + 1) / attempt.questions.length,
                color: _progressColor(theme),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PaperCard(
          backgroundColor: _warmSurface(theme),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(question.course),
              const SizedBox(height: 8),
              Text(
                question.prompt,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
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
                PaperCard(
                  padding: EdgeInsets.zero,
                  backgroundColor: answer == i ? _warmSurface(theme) : null,
                  child: RadioListTile<int>(
                    value: i,
                    title: Text(question.options[i]),
                    selected: answer == i,
                    subtitle: answer == i ? const Text('Đã chọn') : null,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: _index == 0 ? null : () => setState(() => _index--),
              child: const Text('Câu trước'),
            ),
            OutlinedButton(
              onPressed: _index == attempt.questions.length - 1
                  ? null
                  : () => setState(() => _index++),
              child: const Text('Câu sau'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildResult(QuizAttempt attempt, QuizResult result) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
    children: [
      PaperCard(
        backgroundColor: _warmSurface(Theme.of(context)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'Điểm ${result.correct}/${attempt.questions.length}',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) =>
                _QuizReviewScreen(questions: attempt.questions, result: result),
          ),
        ),
        child: const Text('Xem lại đáp án'),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: () => setState(() => _attempt = null),
        child: const Text('Về Quiz'),
      ),
    ],
  );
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
    final question = widget.questions[_index];
    final answer = widget.result.answers[_index];
    final count = widget.questions.length;
    final theme = Theme.of(context);
    final background = _background(theme);
    final correctColor = _progressColor(theme);
    final chosenColor = theme.colorScheme.primary;
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: background,
        title: const Text('Giải thích đáp án'),
      ),
      body: ListView(
        key: ValueKey(_index),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(question.course, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Text('Câu ${_index + 1}/$count', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (_index + 1) / count,
            color: correctColor,
          ),
          const SizedBox(height: 12),
          PaperCard(
            backgroundColor: _warmSurface(theme),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(question.prompt, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                if (answer == null) ...[
                  const Text('Bạn chưa chọn đáp án'),
                  const SizedBox(height: 8),
                ],
                Text('Giải thích', style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  question.explanation ?? 'Câu hỏi này chưa có lời giải thích.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < question.options.length; i++) ...[
            PaperCard(
              padding: EdgeInsets.zero,
              backgroundColor: i == question.correctIndex
                  ? Color.alphaBlend(
                      correctColor.withValues(alpha: .16),
                      theme.colorScheme.surface,
                    )
                  : i == answer
                  ? _warmSurface(theme)
                  : null,
              child: ListTile(
                leading: Icon(
                  i == question.correctIndex
                      ? Icons.check_circle
                      : i == answer
                      ? Icons.cancel_outlined
                      : Icons.radio_button_unchecked,
                  color: i == question.correctIndex
                      ? correctColor
                      : i == answer
                      ? chosenColor
                      : null,
                ),
                title: Text(question.options[i]),
                subtitle: switch ((i == question.correctIndex, i == answer)) {
                  (true, true) => const Text('Đáp án đúng · Bạn đã chọn'),
                  (true, false) => const Text('Đáp án đúng'),
                  (false, true) => const Text('Bạn đã chọn'),
                  _ => null,
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _index == 0 ? null : () => setState(() => _index--),
                child: const Text('Câu trước'),
              ),
              FilledButton(
                onPressed: _index + 1 == count
                    ? () => Navigator.of(context).pop()
                    : () => setState(() => _index++),
                child: Text(_index + 1 == count ? 'Về kết quả' : 'Câu sau'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
