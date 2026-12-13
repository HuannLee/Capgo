class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.course,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String id;
  final String course;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String? explanation;
}

typedef QuizResult = ({int correct, List<int?> answers});

class QuizAttempt {
  QuizAttempt(
    List<QuizQuestion> questions, {
    required DateTime startedAt,
    required Duration duration,
  }) : questions = List.unmodifiable(questions),
       deadline = startedAt.add(duration),
       _answers = List.filled(questions.length, null);

  final List<QuizQuestion> questions;
  final DateTime deadline;
  final List<int?> _answers;
  QuizResult? _result;

  QuizResult? get result => _result;
  int? answerAt(int index) => _answers[index];

  Duration remaining(DateTime now) =>
      now.isBefore(deadline) ? deadline.difference(now) : Duration.zero;

  void choose(int question, int answer, DateTime now) {
    expire(now);
    if (_result != null) return;
    RangeError.checkValidIndex(answer, questions[question].options);
    _answers[question] = answer;
  }

  QuizResult? expire(DateTime now) =>
      now.isBefore(deadline) ? _result : submit();

  QuizResult submit() => _result ??= (
    correct: [
      for (var i = 0; i < questions.length; i++)
        if (_answers[i] == questions[i].correctIndex) i,
    ].length,
    answers: List.unmodifiable(_answers),
  );
}
