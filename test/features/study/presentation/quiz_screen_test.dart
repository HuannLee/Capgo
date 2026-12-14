import 'package:capgo/features/study/data/quiz_catalog.dart';
import 'package:capgo/features/study/domain/quiz.dart';
import 'package:capgo/features/study/presentation/providers/practice_providers.dart';
import 'package:capgo/features/study/presentation/screens/quiz_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled seed questions carry valid answers and explanations', () async {
    final questions = await const QuizCatalog().load();
    expect(questions, hasLength(5));
    for (final question in questions) {
      expect(
        question.correctIndex,
        inInclusiveRange(0, question.options.length - 1),
      );
      expect(question.explanation, isNotEmpty);
    }
  });

  for (final brightness in Brightness.values) {
    for (final manual in [true, false]) {
      testWidgets(
        'quiz ${manual ? 'manual submit' : 'timeout'} in ${brightness.name} mode',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(320, 550));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          var now = DateTime(2026, 12, 11);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                quizQuestionsProvider.overrideWith(
                  (_) async => const [
                    QuizQuestion(
                      id: 'q',
                      course: 'Course',
                      prompt: 'Question',
                      options: ['A', 'B'],
                      correctIndex: 1,
                      explanation: 'Reason',
                    ),
                    QuizQuestion(
                      id: 'q2',
                      course: 'Course',
                      prompt: 'Second question',
                      options: ['C', 'D'],
                      correctIndex: 0,
                      explanation: 'Second reason',
                    ),
                  ],
                ),
              ],
              child: MaterialApp(
                theme: ThemeData(
                  brightness: brightness,
                  splashFactory: InkRipple.splashFactory,
                ),
                home: QuizScreen(clock: () => now),
              ),
            ),
          );
          await tester.pumpAndSettle();
          Future<void> tap(String label) async {
            final item = find.text(label).last;
            await tester.ensureVisible(item);
            await tester.tap(item);
            await tester.pumpAndSettle();
          }

          await tap('Bắt đầu Quiz');
          await tap('Làm bài');
          expect(find.text('Câu 1 / 2'), findsOneWidget);
          expect(find.text('Còn 01:00'), findsOneWidget);
          await tap('B');
          await tap('Xác nhận đáp án');
          await tap('D');
          if (manual) {
            expect(find.text('Nộp bài').hitTestable(), findsOneWidget);
            await tap('Nộp bài');
            await tap('Xác nhận nộp');
          }
          now = now.add(const Duration(seconds: 60));
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('1 / 2'), findsOneWidget);
          expect(find.text('Reason'), findsNothing);
          await tap('1');
          expect(find.text('Câu 1 / 2'), findsOneWidget);
          expect(find.text('A'), findsNWidgets(2));
          expect(find.text('B'), findsNWidgets(2));
          expect(find.text('Đáp án đúng · Bạn đã chọn'), findsOneWidget);
          expect(find.text('Reason'), findsOneWidget);
          expect(find.text('Second question'), findsNothing);

          await tap('Câu sau');
          expect(find.text('Câu 2 / 2'), findsOneWidget);
          expect(find.text('Bạn đã chọn'), findsOneWidget);
          expect(find.text('Đáp án đúng'), findsOneWidget);
          expect(find.text('Second reason'), findsOneWidget);
          await tap('Câu trước');
          expect(find.text('Question'), findsOneWidget);
          await tap('Câu sau');
          await tap('Về kết quả');
          expect(find.text('1 / 2'), findsOneWidget);
          await tap('2');
          expect(find.text('Second reason'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('empty catalog has no start action', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [quizQuestionsProvider.overrideWith((_) async => [])],
        child: const MaterialApp(home: QuizScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa có câu hỏi để làm bài.'), findsOneWidget);
    expect(find.text('Bắt đầu Quiz'), findsNothing);
  });
}
