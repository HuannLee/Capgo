import '../widgets/study_ui.dart';
import 'self_study_screen.dart';
import 'dart:async';
import 'package:uuid/uuid.dart';
import 'quiz_editor.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/quiz.dart';
import '../providers/practice_providers.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({
    super.key,
    this.clock,
    this.userId,
    this.fromOverview = false,
  });
  final String? userId;
  final bool fromOverview;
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

  QuizSet? _set;
  QuizRecord? _record;
  DateTime? _started;
  bool _failed = false, _confirming = false;
  BuildContext? _dialog;
  Future<void> _configure(QuizSet set) async {
    final config = await configureQuiz(context, set);
    if (config == null || !mounted) return;
    _start(config.$1, config.$2);
  }

  void _start(QuizSet set, Duration duration) {
    _ticker?.cancel();
    setState(() {
      _index = 0;
      _set = set;
      _started = _clock();
      _failed = false;
      _record = null;
      _attempt = QuizAttempt(
        set.questions,
        startedAt: _started!,
        duration: duration,
      );
    });
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  Future<void> _saveResult(QuizRecord r) async {
    final user = widget.userId;
    if (user == null) return;
    try {
      await ref.read(practiceStoreProvider).record(user, r);
      if (mounted) {
        ref.invalidate(quizRecordsProvider(user));
        if (_record == r) setState(() => _failed = false);
      }
    } catch (_) {
      if (mounted && _record == r) setState(() => _failed = true);
    }
  }

  void _finish(QuizAttempt attempt) {
    if (_record != null || _attempt != attempt) return;
    _ticker?.cancel();
    final now = _clock();
    final end = now.isAfter(attempt.deadline) ? attempt.deadline : now;
    final record = QuizRecord(
      const Uuid().v4(),
      _set!,
      attempt.submit(),
      end,
      end.difference(_started!),
    );
    setState(() => _record = record);
    final dialog = _dialog;
    if (dialog != null &&
        dialog.mounted &&
        ModalRoute.of(dialog)?.isCurrent == true) {
      Navigator.pop(dialog, false);
    }
    unawaited(_saveResult(record));
  }

  void _tick() {
    final attempt = _attempt;
    if (attempt == null || _record != null) return;
    if (attempt.expire(_clock()) != null) {
      _finish(attempt);
    } else {
      setState(() {});
    }
  }

  Future<void> _submit(QuizAttempt attempt) async {
    if (_confirming || _record != null) return;
    _confirming = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) {
        _dialog = c;
        return AlertDialog(
          title: const Text('Nộp bài trước khi hết giờ?'),
          content: const Text('Câu bỏ trống không được tính điểm.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Tiếp tục'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Xác nhận nộp'),
            ),
          ],
        );
      },
    );
    _dialog = null;
    _confirming = false;
    if (mounted && ok == true) _finish(attempt);
  }

  void _history(QuizRecord r) {
    final attempt = QuizAttempt(
      r.set.questions,
      startedAt: r.date,
      duration: const Duration(seconds: 1),
    );
    for (final (i, a) in r.result.answers.indexed) {
      if (a != null) attempt.choose(i, a, r.date);
    }
    attempt.submit();
    setState(() {
      _set = r.set;
      _record = r;
      _attempt = attempt;
      _failed = false;
    });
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
    final result = attempt?.result;
    final last = attempt != null && _index == attempt.questions.length - 1;
    return Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar(
        attempt == null
            ? 'Quiz trắc nghiệm'
            : result == null
            ? 'Kiểm tra nhanh'
            : 'Kết quả Quiz',
        actions: attempt == null
            ? null
            : [
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_horiz),
                  onSelected: (v) {
                    switch (v) {
                      case 'previous':
                        setState(() => _index--);
                      case 'skip':
                        setState(() => _index++);
                      case 'submit':
                        _submit(attempt);
                      case 'list':
                        setState(() => _attempt = null);
                      case 'wrong':
                        _configure(_set!.mistakes(result!));
                    }
                  },
                  itemBuilder: (_) => [
                    if (result == null && _index > 0)
                      const PopupMenuItem(
                        value: 'previous',
                        child: Text('Câu trước'),
                      ),
                    if (result == null && !last)
                      const PopupMenuItem(value: 'skip', child: Text('Bỏ qua')),
                    if (result == null)
                      const PopupMenuItem(
                        value: 'submit',
                        child: Text('Nộp bài'),
                      )
                    else ...[
                      const PopupMenuItem(
                        value: 'list',
                        child: Text('Danh sách Quiz'),
                      ),
                      if (_record!.wrong + _record!.blank > 0)
                        const PopupMenuItem(
                          value: 'wrong',
                          child: Text('Ôn câu sai và bỏ trống'),
                        ),
                    ],
                  ],
                ),
              ],
      ),
      bottomNavigationBar: attempt == null
          ? null
          : result != null
          ? studyFooter(
              context,
              widget.userId == null ? 'Danh sách Quiz' : 'Về tổng quan tự học',
              () {
                if (widget.fromOverview && Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else if (widget.userId != null) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SelfStudyAccountScope(
                        builder: SelfStudyScreen.new,
                      ),
                    ),
                  );
                } else {
                  setState(() => _attempt = null);
                }
              },
            )
          : studyFooter(
              context,
              last ? 'Nộp bài' : 'Xác nhận đáp án',
              last ? () => _submit(attempt) : () => setState(() => _index++),
            ),
      body: switch ((attempt, attempt?.result)) {
        (final attempt?, final result?) => _buildResult(attempt, result),
        (final attempt?, null) => _buildQuestion(attempt),
        _ => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            if (widget.userId case final user?)
              QuizShelf(user, _configure, _history),
            _buildCatalog(),
          ],
        ),
      },
    );
  }

  Widget _buildCatalog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final warmFill = isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    return ref
        .watch(quizQuestionsProvider)
        .when(
          loading: () =>
              Center(child: CircularProgressIndicator(color: primary)),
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
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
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
                        onPressed: () => _configure(
                          QuizSet('sample', 'Quiz mẫu', questions),
                        ),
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
    final question = attempt.questions[_index];
    final seconds = (attempt.remaining(_clock()).inMilliseconds / 1000).ceil();
    final time =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    final answer = attempt.answerAt(_index);
    return _QuestionPage(
      index: _index,
      count: attempt.questions.length,
      question: question,
      answer: answer,
      time: time,
      onPick: (i) {
        setState(() => attempt.choose(_index, i, _clock()));
        if (attempt.result != null) _finish(attempt);
      },
      move: (i) => setState(() => _index = i),
    );
  }

  Widget _buildResult(QuizAttempt attempt, QuizResult result) {
    final r = _record!;
    final questions = attempt.questions;
    bool correct(int i) => result.answers[i] == questions[i].correctIndex;
    final missed = List.generate(
      questions.length,
      (i) => i,
    ).where((i) => !correct(i));
    void review(int i) => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _QuizReviewScreen(questions, result, i),
      ),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StudyBox(
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Text(
                    (r.set.course ??
                            (questions.map((q) => q.course).toSet().length == 1
                                ? questions.first.course
                                : r.set.title))
                        .toUpperCase(),
                    textAlign: TextAlign.center,
                    style: strong.copyWith(color: context.coffee, fontSize: 12),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${result.correct} / ${questions.length}',
                      style: heading.copyWith(fontSize: 60),
                    ),
                  ),
                  const Text('câu trả lời đúng', style: heading),
                  Text(
                    '${r.score.toStringAsFixed(2)}/10 · ${(r.score * 10).toStringAsFixed(1)}% chính xác',
                    style: TextStyle(color: context.muted, fontSize: 12),
                  ),
                  Text(
                    'Thời gian làm bài · ${r.elapsed.inMinutes} phút ${r.elapsed.inSeconds % 60} giây',
                    style: TextStyle(color: context.muted, fontSize: 13),
                  ),
                ],
              ),
              height: 282,
              fill: context.sand,
            ),
            if (_failed)
              TextButton(
                onPressed: () => _saveResult(r),
                child: const Text('Lưu thất bại. Thử lại'),
              ),
            sectionTitle('Xem lại từng câu'),
            LayoutBuilder(
              builder: (ctx, c) {
                final columns =
                    (c.maxWidth / MediaQuery.textScalerOf(ctx).scale(64))
                        .floor()
                        .clamp(1, 5);
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (int i = 0; i < questions.length; i++)
                      SizedBox(
                        width: (c.maxWidth - 10 * (columns - 1)) / columns,
                        child: Semantics(
                          label: correct(i)
                              ? 'Đúng'
                              : result.answers[i] == null
                              ? 'Bỏ trống'
                              : 'Sai',
                          child: StudyBox(
                            Center(
                              child: Text(
                                '${i + 1}',
                                style: heading.copyWith(
                                  color: correct(i)
                                      ? context.olive
                                      : context.coffee,
                                ),
                              ),
                            ),
                            padding: 6,
                            height: 55,
                            fill: correct(i) ? context.leaf : context.sand,
                            onTap: () => review(i),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),
            for (final i in missed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: StudyBox(
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Câu ${i + 1} · ${result.answers[i] == null ? "Bỏ trống" : "Sai"}',
                              style: strong,
                            ),
                            Text(
                              questions[i].prompt,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'Giải thích ›',
                        style: strong.copyWith(
                          color: context.coffee,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  onTap: () => review(i),
                  height: 74,
                ),
              ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => _configure(r.set),
              child: const Text('Làm lại bài'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionPage extends StatelessWidget {
  const _QuestionPage({
    required this.index,
    required this.count,
    required this.question,
    required this.answer,
    required this.move,
    this.onPick,
    this.time,
  });
  final int index, count;
  final int? answer;
  final QuizQuestion question;
  final String? time;
  final ValueChanged<int> move;
  final ValueChanged<int>? onPick;
  @override
  Widget build(BuildContext context) {
    final review = onPick == null;
    final right = answer == question.correctIndex;
    String letter(int i) => String.fromCharCode(65 + i);
    Widget option(int i) {
      final correct = review && i == question.correctIndex;
      final chosen = answer == i;
      final color = correct ? context.olive : context.coffee;
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Semantics(
          selected: chosen,
          child: StudyBox(
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: chosen || correct ? color : context.line,
                  child: FittedBox(
                    child: Text(
                      letter(i),
                      style: strong.copyWith(
                        fontSize: 13,
                        color: chosen || correct
                            ? context.night
                                  ? context.scheme.surface
                                  : Colors.white
                            : context.scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(question.options[i], style: strong),
                      if (review && (correct || chosen))
                        Text(
                          correct && chosen
                              ? 'Đáp án đúng · Bạn đã chọn'
                              : correct
                              ? 'Đáp án đúng'
                              : 'Bạn đã chọn',
                          style: TextStyle(fontSize: 12, color: color),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            height: 58,
            padding: 13,
            border: correct || chosen ? color : null,
            fill: correct
                ? context.leaf
                : chosen
                ? context.sand
                : null,
            onTap: review ? null : () => onPick!(i),
          ),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        key: ValueKey(index),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            spreadStudy(
              Text(
                'Câu ${index + 1} / $count',
                style: heading.copyWith(fontSize: 16),
              ),
              Text(
                review
                    ? right
                          ? 'Trả lời đúng'
                          : answer == null
                          ? 'Bỏ trống'
                          : 'Trả lời sai'
                    : 'Còn $time',
                style: strong.copyWith(
                  fontSize: 13,
                  color: review && right ? context.olive : context.coffee,
                ),
              ),
            ),
            const SizedBox(height: 14),
            studyLine(context, (index + 1) / count, coffee: true),
            const SizedBox(height: 24),
            StudyBox(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  Text(
                    question.course.toUpperCase(),
                    style: strong.copyWith(fontSize: 12, color: context.coffee),
                  ),
                  Text(
                    question.prompt,
                    style: heading.copyWith(fontSize: 19, height: 1.45),
                  ),
                ],
              ),
              height: 131,
              fill: context.sand,
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < question.options.length; i++) option(i),
            SizedBox(height: review ? 18 : 44),
            if (review)
              StudyBox(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Text(
                      'Đáp án đúng là ${letter(question.correctIndex)}',
                      style: strong.copyWith(color: context.olive),
                    ),
                    Text(
                      question.explanation ??
                          'Chưa có giải thích cho câu hỏi này.',
                    ),
                  ],
                ),
                fill: context.leaf,
                height: 116,
              )
            else
              Text(
                'Bạn có thể đổi lựa chọn trước khi xác nhận.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted, fontSize: 13),
              ),
            if (review) const SizedBox(height: 16),
            if (review)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  if (index > 0)
                    TextButton(
                      onPressed: () => move(index - 1),
                      child: const Text('Câu trước'),
                    ),
                  if (index + 1 < count)
                    TextButton(
                      onPressed: () => move(index + 1),
                      child: Text(review ? 'Câu sau' : 'Bỏ qua'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _QuizReviewScreen extends StatefulWidget {
  const _QuizReviewScreen(this.questions, this.result, this.initial);
  final List<QuizQuestion> questions;
  final QuizResult result;
  final int initial;
  @override
  State<_QuizReviewScreen> createState() => _QuizReviewScreenState();
}

class _QuizReviewScreenState extends State<_QuizReviewScreen> {
  late int index = widget.initial;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.page,
    appBar: context.studyBar('Xem lại đáp án'),
    bottomNavigationBar: studyFooter(
      context,
      'Về kết quả',
      () => Navigator.pop(context),
    ),
    body: _QuestionPage(
      index: index,
      count: widget.questions.length,
      question: widget.questions[index],
      answer: widget.result.answers[index],
      move: (v) => setState(() => index = v),
    ),
  );
}
