import 'dart:io';
import 'dart:math';
import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/features/study/data/practice_store.dart';
import 'package:capgo/features/study/data/sqlite_flashcard_repository.dart';
import 'package:capgo/features/study/data/sqlite_self_study_repository.dart';
import 'package:capgo/features/study/data/sqlite_study_goal_repository.dart';
import 'package:capgo/features/study/domain/entities/exam.dart';
import 'package:capgo/features/study/domain/exam_review_plan.dart';
import 'package:capgo/features/study/domain/flashcards.dart';
import 'package:capgo/features/study/domain/pomodoro.dart';
import 'package:capgo/features/study/domain/quiz.dart';
import 'package:capgo/features/study/domain/repositories/study_goal_repository.dart';
import 'package:capgo/features/study/domain/study_deadline.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final now = DateTime(2027, 4, 2, 10);
FlashcardDeck deck(List<String> backs) => FlashcardDeck(
  id: 'a',
  title: 'SQL',
  rememberedDays: {},
  cards: [
    for (final (i, back) in backs.indexed)
      StudyFlashcard(
        id: '$i',
        nextReview: now,
        content: FlashcardContent(
          front: 'Q $i',
          back: back,
          tags: [],
          difficulty: FlashcardDifficulty.easy,
        ),
      ),
  ],
);
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('Ưu tiên theo nhóm, ghim và loại bản trùng, không lặp bài đã xong', () {
    StudyDeadline task(String id, int h, {bool done = false}) => StudyDeadline(
      id: id,
      title: id,
      courseName: 'SQL',
      dueAt: now.add(Duration(hours: h)),
      status: done ? DeadlineStatus.submitted : DeadlineStatus.todo,
    );
    final board = StudyBoard(
      goals: [
        StudyTask('g:g', 'G', now),
        StudyTask('g:x', 'X', now, done: true),
      ],
      pins: {'d:p', 'g:x'},
    );
    final plan = ExamReviewPlan.build(
      profile: (
        exam: Exam(
          id: 'e',
          courseName: 'SQL',
          startsAt: now.add(const Duration(days: 2)),
        ),
        details: const ExamDetails(topics: 'T'),
      ),
      now: now,
      minutesPerDay: 30,
      weekdays: {now.weekday},
    );
    final list = board.priorities(
      now,
      [
        task('b', 24),
        task('old', -1),
        task('b', 24),
        task('a', 1),
        task('p', 120),
        task('later', 72),
        task('gone', 3, done: true),
      ],
      [plan],
    );
    expect(list.map((t) => t.id), [
      'd:p',
      'd:old',
      'd:a',
      'd:b',
      'r:e:T',
      'g:g',
      'd:later',
    ]);
    expect(board.priorities(now, [], [plan.toggle('T', true)]).length, 1);
  });
  test('Quiz kiểm tra trùng, đảo lựa chọn, hết giờ và ôn câu sai', () {
    expect(
      () => generateQuestions(deck(['a', 'b', 'c', ' A '])),
      throwsFormatException,
    );
    final q = QuizSet(
      'q',
      'SQL',
      generateQuestions(deck(['a', 'b', 'c', 'd'])),
    ).draw(4, shuffleOptions: true, shuffleQuestions: true, random: Random(2));
    q.validate();
    for (final item in q.questions) {
      expect(item.options[item.correctIndex], 'abcd'[int.parse(item.id)]);
    }
    final a = QuizAttempt(
      q.questions,
      startedAt: now,
      duration: const Duration(seconds: 30),
    );
    a.choose(0, q.questions.first.correctIndex, now);
    a.choose(1, (q.questions[1].correctIndex + 1) % 4, now);
    final result = a.expire(now.add(const Duration(seconds: 30)))!;
    expect(a.submit(), same(result));
    expect(result.correct, 1);
    expect(q.mistakes(result).questions.length, 3);
    final record = QuizRecord('r', q, result, now, const Duration(seconds: 30));
    expect(record.blank, 2);
    expect(record.wrong, 1);
    expect(record.score, 2.5);
  });
  test('SQLite v20 lên v21, CRUD theo tài khoản và lịch sử bất biến', () async {
    final root = await Directory.systemTemp.createTemp('tv205');
    await databaseFactory.setDatabasesPath(root.path);
    final old = await databaseFactory.openDatabase(
      '${root.path}/capgo_offline.db',
    );
    await old.execute(
      'CREATE TABLE study_sessions_local(user_id TEXT,id TEXT,intervals TEXT,PRIMARY KEY(user_id,id))',
    );
    await old.execute(
      'CREATE TABLE study_goals_local(user_id TEXT,id TEXT,title TEXT,created_at INTEGER,PRIMARY KEY(user_id,id))',
    );
    await old.execute(
      'CREATE TABLE flashcard_decks_local(user_id TEXT,id TEXT,title TEXT,PRIMARY KEY(user_id,id))',
    );
    await old.execute(
      'CREATE TABLE flashcards_local(user_id TEXT,deck_id TEXT,id TEXT,next_review_at INTEGER,front_text TEXT,back_text TEXT,tags TEXT,difficulty TEXT,last_rating TEXT,PRIMARY KEY(user_id,deck_id,id))',
    );
    await old.execute(
      'CREATE TABLE flashcard_review_days_local(user_id TEXT,deck_id TEXT,study_day TEXT)',
    );
    await old.execute(
      'CREATE TABLE courses_local(user_id TEXT,id TEXT,code TEXT,name TEXT)',
    );
    await old.insert('courses_local', {
      'user_id': 'u',
      'id': 'c',
      'code': 'DB',
      'name': 'SQL',
    });
    await old.insert('study_sessions_local', {
      'user_id': 'u',
      'id': 'old',
      'intervals': '[]',
    });
    await old.insert('flashcard_decks_local', {
      'user_id': 'v',
      'id': 'old',
      'title': 'Cũ',
    });
    await old.insert('flashcards_local', {
      'user_id': 'v',
      'deck_id': 'old',
      'id': 'x',
      'next_review_at': 1,
      'front_text': 'A',
      'back_text': 'B',
      'tags': '[]',
      'difficulty': 'easy',
      'last_rating': 'remembered',
    });
    await old.setVersion(20);
    await old.close();
    final app = AppDatabase();
    final db = await app.database;
    addTearDown(() async {
      await db.close();
      await root.delete(recursive: true);
    });
    expect(await db.getVersion(), 21);
    final goals = SqliteStudyGoalRepository(app);
    await goals.addGoal('u', 'One', due: now);
    final id = (await goals.goals('u')).goals.single.source;
    await goals.addGoal('u', 'Two', id: id, due: now);
    await goals.complete('u', id, true);
    await goals.pin('u', 'g:$id', true);
    await goals.target('u', 80);
    expect((await goals.goals('u')).goals.single.done, isTrue);
    expect((await goals.goals('v')).goals, isEmpty);
    await goals.complete('u', id, false);
    await goals.remove('u', id);
    expect((await goals.goals('u')).pins, isEmpty);
    final study = SqliteSelfStudyRepository(app);
    final day = studyDay(now);
    final session = FocusSession(
      'x',
      [
        (
          start: day.subtract(const Duration(minutes: 5)),
          end: day.add(const Duration(minutes: 10)),
        ),
      ],
      courseId: 'c',
      taskId: 'g:$id',
      completed: true,
    );
    await study.saveSession('u', session);
    await study.saveSession('u', session);
    final rows = await study.sessions('u');
    expect(rows.length, 2);
    expect(
      rows
          .singleWhere((s) => s.courseId == 'c')
          .within(day, shiftStudyDay(day, 1))
          .inMinutes,
      10,
    );
    expect(await study.sessions('v'), isEmpty);
    final cards = SqliteFlashcardRepository(app);
    expect((await cards.decks('v')).single.retentionPercent, 100);
    await cards.createDeck('u', 'Test', courseId: 'c');
    final d = (await cards.decks('u')).single;
    expect(d.courseId, 'c');
    await cards.createDeck('u', 'New', deckId: d.id);
    await cards.remove('u', d.id);
    expect(await cards.decks('u'), isEmpty);
    final store = PracticeStore(app);
    final q = QuizSet(
      'q',
      'SQL',
      generateQuestions(deck(['a', 'b', 'c', 'd'])),
      courseId: 'c',
    );
    await store.save('u', q);
    final record = QuizRecord(
      'r',
      q,
      (correct: 0, answers: List<int?>.filled(4, null)),
      now,
      const Duration(minutes: 1),
    );
    await store.record('u', record);
    await store.record('u', record);
    await store.save('u', QuizSet('q', 'New', q.questions));
    expect((await store.sets('u')).single.title, 'New');
    await store.remove('u', 'q');
    expect((await store.history('u')).single.set.title, 'SQL');
    expect(await store.history('v'), isEmpty);
    expect(await store.sets('u'), isEmpty);
  });
}
