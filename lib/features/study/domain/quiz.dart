import 'dart:math';
import 'flashcards.dart';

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

String normalized(String s) =>
    s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

class QuizSet {
  const QuizSet(
    this.id,
    this.title,
    this.questions, {
    this.courseId,
    this.course,
  });
  final String id, title;
  final String? courseId, course;
  final List<QuizQuestion> questions;
  void validate() {
    if (title.trim().isEmpty || questions.isEmpty) {
      throw const FormatException('Nhập tên bộ và ít nhất một câu hỏi.');
    }
    final seen = <String>{};
    for (final q in questions) {
      final options = q.options.map(normalized).toSet();
      if (q.prompt.trim().isEmpty ||
          !seen.add(normalized(q.prompt)) ||
          q.options.length != 4 ||
          options.length != 4 ||
          options.contains('') ||
          q.correctIndex < 0 ||
          q.correctIndex > 3) {
        throw const FormatException(
          'Câu hỏi không trùng, có 4 phương án riêng biệt và một đáp án đúng.',
        );
      }
    }
  }

  QuizSet draw(
    int count, {
    bool shuffleQuestions = false,
    bool shuffleOptions = false,
    Random? random,
  }) {
    if (count < 1 || count > questions.length) {
      throw const FormatException('Số câu không hợp lệ.');
    }
    final pool = questions.toList();
    if (shuffleQuestions) pool.shuffle(random);
    return QuizSet(
      id,
      title,
      [
        for (final q in pool.take(count))
          shuffleOptions ? shuffledQuestion(q, random) : q,
      ],
      courseId: courseId,
      course: course,
    );
  }

  QuizSet mistakes(QuizResult result) => QuizSet(
    id,
    title,
    [
      for (final (i, q) in questions.indexed)
        if (result.answers[i] != q.correctIndex) q,
    ],
    courseId: courseId,
    course: course,
  );
  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'courseId': courseId,
    'course': course,
    'questions': [
      for (final q in questions)
        {
          'id': q.id,
          'course': q.course,
          'prompt': q.prompt,
          'options': q.options,
          'answer': q.correctIndex,
          'explanation': q.explanation,
        },
    ],
  };
  factory QuizSet.decode(Map<String, dynamic> m) => QuizSet(
    m['id'] as String,
    m['title'] as String,
    [
      for (final q in m['questions'] as List)
        QuizQuestion(
          id: q['id'] as String,
          course: q['course'] as String,
          prompt: q['prompt'] as String,
          options: (q['options'] as List).cast<String>(),
          correctIndex: q['answer'] as int,
          explanation: q['explanation'] as String?,
        ),
    ],
    courseId: m['courseId'] as String?,
    course: m['course'] as String?,
  );
}

QuizQuestion shuffledQuestion(QuizQuestion q, Random? random) {
  final order = [0, 1, 2, 3]..shuffle(random);
  return QuizQuestion(
    id: q.id,
    course: q.course,
    prompt: q.prompt,
    options: [for (final i in order) q.options[i]],
    correctIndex: order.indexOf(q.correctIndex),
    explanation: q.explanation,
  );
}

List<QuizQuestion> generateQuestions(FlashcardDeck deck, {Random? random}) {
  final prompts = <String, StudyFlashcard>{};
  final ambiguous = <String>{};
  for (final c in deck.cards) {
    final key = normalized(c.content.front);
    if (key.isEmpty || normalized(c.content.back).isEmpty) continue;
    if (prompts.containsKey(key) &&
        normalized(prompts[key]!.content.back) != normalized(c.content.back)) {
      ambiguous.add(key);
    }
    prompts[key] = c;
  }
  prompts.removeWhere((k, _) => ambiguous.contains(k));
  final answers = {
    for (final c in prompts.values) normalized(c.content.back): c.content.back,
  };
  if (answers.length < 4) {
    throw const FormatException(
      'Cần ít nhất 4 đáp án khác nhau với mặt trước không mơ hồ.',
    );
  }
  return [
    for (final c in prompts.values)
      shuffledQuestion(
        QuizQuestion(
          id: c.id,
          course: deck.title,
          prompt: c.content.front,
          options: [
            c.content.back,
            ...(answers.entries
                    .where((e) => e.key != normalized(c.content.back))
                    .map((e) => e.value)
                    .toList()
                  ..shuffle(random))
                .take(3),
          ],
          correctIndex: 0,
          explanation: null,
        ),
        random,
      ),
  ];
}

class QuizRecord {
  const QuizRecord(this.id, this.set, this.result, this.date, this.elapsed);
  final String id;
  final QuizSet set;
  final QuizResult result;
  final DateTime date;
  final Duration elapsed;
  int get blank => result.answers.where((a) => a == null).length;
  int get wrong => set.questions.length - result.correct - blank;
  double get score => 10 * result.correct / set.questions.length;
}
