import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/quiz.dart';

class QuizCatalog {
  const QuizCatalog();

  Future<List<QuizQuestion>> load() async {
    final data =
        jsonDecode(
              await rootBundle.loadString('assets/study/quiz_questions.json'),
            )
            as List;
    return [
      for (final row in data.cast<Map<String, dynamic>>())
        QuizQuestion(
          id: row['id'] as String,
          course: row['course_name'] as String,
          prompt: row['question'] as String,
          options: List.unmodifiable((row['options'] as List).cast<String>()),
          correctIndex: row['correct_index'] as int,
          explanation: row['explanation'] as String?,
        ),
    ];
  }
}
