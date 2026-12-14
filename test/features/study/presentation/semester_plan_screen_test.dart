import 'package:capgo/core/di/injection_container.dart';
import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/core/constants/app_colors.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/features/study/domain/course_session_conflicts.dart';
import 'package:capgo/features/study/data/repositories/course_repository_impl.dart';
import 'package:capgo/features/study/domain/entities/course.dart';
import 'package:capgo/features/study/domain/entities/exam.dart';
import 'package:capgo/features/study/domain/entities/semester.dart';
import 'package:capgo/features/study/domain/repositories/course_repository.dart';
import 'package:capgo/features/study/domain/repositories/exam_repository.dart';
import 'package:capgo/features/study/domain/repositories/semester_repository.dart';
import 'package:capgo/features/study/domain/usecases/course_usecases.dart';
import 'package:capgo/features/study/domain/usecases/exam_usecases.dart';
import 'package:capgo/features/study/domain/usecases/semester_usecases.dart';
import 'package:capgo/features/study/presentation/screens/semester_exams_screen.dart';
import 'package:capgo/features/study/presentation/screens/semester_plan_screen.dart';
import 'package:capgo/features/study/presentation/screens/semester_transcript_screen.dart';
import 'package:capgo/features/study/presentation/screens/study_utilities_hub_screen.dart';
import 'package:capgo/features/study/presentation/screens/weekly_timetable_screen.dart';
import 'package:capgo/features/study/presentation/widgets/gpa_history_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';

class _GradeAppDatabase extends Mock implements AppDatabase {}

class _GradeDatabase extends Mock implements Database {}

class _MockSemesterRepository extends Mock implements SemesterRepository {}

class _MockCourseRepository extends Mock implements CourseRepository {}

class _MockExamRepository extends Mock implements ExamRepository {}

class _MockUserProfile extends Mock implements UserProfile {}

class _TestAuthController extends AuthController {
  _TestAuthController(this.user);

  final UserProfile user;

  @override
  AuthState build() => AuthState(user: user);
}

void main() {
  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(const ExamDetails());
    registerFallbackValue(
      const CourseSession(
        classCode: '',
        weekday: 1,
        startMinute: 0,
        endMinute: 1,
      ),
    );
  });
  tearDown(() => sl.reset());

  for (final brightness in Brightness.values) {
    testWidgets('Lưu và mở lại điểm, cập nhật GPA · ${brightness.name}', (
      tester,
    ) async {
      final semesters = _MockSemesterRepository();
      final appDatabase = _GradeAppDatabase();
      final database = _GradeDatabase();
      final user = _MockUserProfile();
      final edited = <String, Object?>{
        'id': 'edited',
        'code': 'A',
        'name': 'Môn chỉnh điểm',
        'credits': 3,
        'final_score_10': 9.0,
        'gpa_4': 4.0,
        'letter_grade': 'A',
      };
      final other = <String, Object?>{
        'id': 'other',
        'code': 'B',
        'name': 'Môn kỳ trước',
        'credits': 1,
        'final_score_10': 8.0,
        'gpa_4': 3.0,
        'letter_grade': 'B',
      };
      when(() => user.id).thenReturn('student');
      final semesterRows = [
        Semester(id: 'current', name: 'Học kỳ 2', academicYear: '2026–2027'),
        Semester(id: 'previous', name: 'Học kỳ 1', academicYear: '2026–2027'),
      ];
      when(
        () => semesters.list('student'),
      ).thenAnswer((_) async => semesterRows);
      when(() => appDatabase.database).thenAnswer((_) async => database);
      when(
        () => database.query(
          'courses_local',
          where: 'user_id = ? AND semester_id = ?',
          whereArgs: ['student', 'current'],
          orderBy: 'code COLLATE NOCASE',
        ),
      ).thenAnswer((_) async => [edited]);
      when(
        () => database.query(
          'courses_local',
          where: 'user_id = ? AND semester_id = ?',
          whereArgs: ['student', 'previous'],
          orderBy: 'code COLLATE NOCASE',
        ),
      ).thenAnswer((_) async => [other]);
      final targets = <Map<String, Object?>>[];
      when(
        () => database.query(
          'gpa_targets_local',
          where: 'user_id = ?',
          whereArgs: ['student'],
        ),
      ).thenAnswer((_) async => targets);
      when(
        () => database.insert(
          'gpa_targets_local',
          any(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        ),
      ).thenAnswer((invocation) async {
        targets
          ..clear()
          ..add(invocation.positionalArguments[1] as Map<String, Object?>);
        return 1;
      });
      when(
        () => database.update(
          'courses_local',
          any(),
          where: any(named: 'where'),
          whereArgs: ['edited', 'student', 'current'],
        ),
      ).thenAnswer((invocation) async {
        edited.addAll(
          invocation.positionalArguments[1] as Map<String, Object?>,
        );
        return 1;
      });
      sl.registerSingleton<AppDatabase>(appDatabase);
      sl.registerSingleton(GetSemestersUseCase(semesters));
      sl.registerSingleton(
        GetCoursesUseCase(CourseRepositoryImpl(appDatabase)),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _TestAuthController(user),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: const SemesterTranscriptScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thang điểm'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNWidgets(16));
      await tester.enterText(find.byType(TextFormField).first, '1');
      await tester.tap(find.text('Lưu thang điểm'));
      await tester.pumpAndSettle();
      expect(find.textContaining('phải giảm dần'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Khôi phục thang điểm mẫu'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Khôi phục thang điểm mẫu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu thang điểm'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tổng quan GPA'));
      await tester.pumpAndSettle();
      expect(find.text('3.75'), findsOneWidget);
      expect(find.text('● GPA học kỳ', findRichText: true), findsOneWidget);
      expect(
        tester.widget<GpaHistoryChart>(find.byType(GpaHistoryChart)).points,
        [3, 4],
      );
      await tester.tap(find.text('Mục tiêu GPA: 3.30'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '3,6');
      await tester.tap(find.text('Lưu mục tiêu'));
      await tester.pumpAndSettle();
      expect(find.text('Mục tiêu GPA: 3.60'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Môn chỉnh điểm'));
      await tester.pumpAndSettle();
      expect(find.text('Hệ 4: 4.00/4'), findsOneWidget);
      expect(find.text('Điểm chữ: A'), findsOneWidget);
      final fields = find.byType(TextFormField);
      final firstWeight = tester.widget<TextFormField>(fields.at(1)).controller;
      final weight = find.byWidgetPredicate(
        (widget) => widget is TextFormField && widget.controller == firstWeight,
      );
      final formScroll = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.tap(find.text('Dự tính cuối kỳ'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('final-target')), '8');
      await tester.tap(find.text('Tính điểm cần đạt'));
      await tester.pumpAndSettle();
      expect(find.text('Lưu điểm'), findsNothing);
      await tester.tap(find.text('Điểm thực tế'));
      await tester.pumpAndSettle();
      await tester.enterText(weight, '9');
      await tester.pumpAndSettle();
      expect(find.text('Tổng trọng số: 99.00% / 100%'), findsOneWidget);
      await tester.tap(find.text('Lưu điểm'));
      await tester.pumpAndSettle();
      expect(find.text('Tổng trọng số phải bằng 100%.'), findsOneWidget);
      await tester.scrollUntilVisible(weight, -200, scrollable: formScroll);
      await tester.enterText(weight, '10');
      for (final (index, score) in ['0', '5', '10', '10'].indexed) {
        await tester.ensureVisible(fields.at(index * 2));
        await tester.enterText(fields.at(index * 2), score);
      }
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Lưu điểm'));
      await tester.pumpAndSettle();
      expect(find.text('Tổng trọng số: 100.00% / 100%'), findsOneWidget);
      await tester.tap(find.text('Lưu điểm'));
      await tester.pumpAndSettle();
      expect(find.textContaining('8.00/10'), findsOneWidget);
      expect(find.textContaining('4.0/4'), findsOneWidget);

      await tester.tap(find.text('Môn chỉnh điểm'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextFormField>(fields.at(0)).controller!.text,
        '0.0',
      );
      expect(
        tester.widget<TextFormField>(fields.at(1)).controller!.text,
        '10.0',
      );
      expect(
        tester.widget<TextFormField>(fields.at(2)).controller!.text,
        '5.0',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Tổng quan GPA'));
      await tester.pumpAndSettle();
      expect(find.text('Tính GPA · TC'), findsOneWidget);
      expect(find.text('4'), findsWidgets);
      expect(find.text('Mục tiêu GPA: 3.60'), findsOneWidget);
      expect(
        tester.widget<GpaHistoryChart>(find.byType(GpaHistoryChart)).points,
        [3, 4],
      );
      await tester.scrollUntilVisible(
        find.text('Dự đoán GPA'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dự đoán GPA'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '4');
      await tester.enterText(find.byType(TextFormField).last, '1');
      await tester.tap(find.text('Tính GPA cần đạt'));
      await tester.pumpAndSettle();
      expect(find.text('Mục tiêu vượt khả năng của thang 4.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '3.6');
      await tester.enterText(find.byType(TextFormField).last, '3');
      await tester.tap(find.text('Tính GPA cần đạt'));
      await tester.pumpAndSettle();
      expect(find.text('GPA trung bình cần đạt'), findsOneWidget);
      expect(find.text('3.400/4'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      semesterRows.removeAt(0);
      await tester.tap(find.byTooltip('Tổng quan GPA'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<GpaHistoryChart>(find.byType(GpaHistoryChart)).points,
        [3],
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      other.remove('gpa_4');
      await tester.tap(find.byTooltip('Tổng quan GPA'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<GpaHistoryChart>(find.byType(GpaHistoryChart)).points,
        [3],
      );
    });
  }

  testWidgets('Bảng điểm tải môn của tài khoản theo học kỳ đã chọn', (
    tester,
  ) async {
    final semesters = _MockSemesterRepository();
    final courses = _MockCourseRepository();
    final user = _MockUserProfile();
    when(() => user.id).thenReturn('student');
    when(() => semesters.list('student')).thenAnswer(
      (_) async => const [
        Semester(id: 'one', name: 'Học kỳ 1', academicYear: '2026–2027'),
        Semester(id: 'two', name: 'Học kỳ 2', academicYear: '2026–2027'),
      ],
    );
    when(() => courses.list(userId: 'student', semesterId: 'one')).thenAnswer(
      (_) async => const [
        Course(
          id: 'a',
          code: 'A',
          name: 'Môn có điểm',
          credits: 3,
          finalScore10: 0,
          gpa4: 0,
          letterGrade: 'F',
        ),
      ],
    );
    when(() => courses.list(userId: 'student', semesterId: 'two')).thenAnswer(
      (_) async => const [
        Course(id: 'b', code: 'B', name: 'Môn kỳ 2', credits: 2),
      ],
    );
    sl.registerSingleton(GetSemestersUseCase(semesters));
    sl.registerSingleton(GetCoursesUseCase(courses));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _TestAuthController(user)),
        ],
        child: const MaterialApp(home: SemesterTranscriptScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Môn có điểm'), findsOneWidget);
    expect(find.textContaining('0.0/10 · 0.0/4 · F'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học kỳ 2 · 2026–2027').last);
    await tester.pumpAndSettle();

    expect(find.text('Môn có điểm'), findsNothing);
    expect(find.text('Môn kỳ 2'), findsOneWidget);
    expect(find.textContaining('Chưa có điểm'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('05.11 giữ nút thêm môn khi cuộn ở chế độ ${brightness.name}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final semesters = _MockSemesterRepository();
      final courses = _MockCourseRepository();
      final user = _MockUserProfile();
      const longSemester =
          'Học kỳ thực hành chuyên ngành công nghệ thông tin và phát triển phần mềm';
      const lastCourse =
          'Môn chuyên đề ứng dụng công nghệ thông tin vào thực tế';
      when(() => user.id).thenReturn('student');
      when(() => semesters.list('student')).thenAnswer(
        (_) async => const [
          Semester(
            id: 'empty',
            name: 'Học kỳ trống',
            academicYear: '2026–2027',
          ),
          Semester(id: 'full', name: longSemester, academicYear: '2027–2028'),
        ],
      );
      when(
        () => courses.list(userId: 'student', semesterId: 'empty'),
      ).thenAnswer((_) async => []);
      when(
        () => courses.list(userId: 'student', semesterId: 'full'),
      ).thenAnswer(
        (_) async => [
          for (var index = 0; index < 20; index++)
            Course(
              id: 'course-$index',
              code: 'CS$index',
              name: index == 19 ? lastCourse : 'Môn chuyên ngành $index',
              credits: 3,
            ),
        ],
      );
      sl.registerSingleton(GetSemestersUseCase(semesters));
      sl.registerSingleton(GetCoursesUseCase(courses));
      final light = brightness == Brightness.light;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _TestAuthController(user),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData.from(
              colorScheme: light
                  ? const ColorScheme.light(
                      primary: AppColors.primary,
                      surface: AppColors.bgWhite,
                      onSurface: AppColors.textPrimary,
                    )
                  : const ColorScheme.dark(
                      primary: AppColors.darkPrimary,
                      onPrimary: AppColors.darkBgMain,
                      surface: AppColors.darkSurface,
                      onSurface: AppColors.darkTextPrimary,
                    ),
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.5)),
              child: child!,
            ),
            home: const SemesterPlanScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final addCourse = find.text('Thêm môn học');
      expect(addCourse.hitTestable(), findsOneWidget);
      await tester.tap(addCourse);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();

      final dropdown = find.byType(DropdownButton<String>);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text(longSemester).hitTestable().last);
      await tester.pumpAndSettle();
      expect(tester.widget<DropdownButton<String>>(dropdown).value, 'full');
      expect(find.text('Học kỳ đang chọn'), findsOneWidget);
      expect(find.text('2027–2028'), findsOneWidget);
      expect(find.text('60 tín chỉ'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final buttonPosition = tester.getCenter(addCourse);
      await tester.scrollUntilVisible(
        find.textContaining('Xem thêm'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.textContaining('Xem thêm'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(lastCourse),
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(lastCourse).hitTestable(), findsOneWidget);
      expect(tester.getCenter(addCourse), buttonPosition);
      expect(addCourse.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(addCourse);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Tiện ích mở kế hoạch, kiểm tra dữ liệu và hiện học kỳ đã lưu', (
    tester,
  ) async {
    final repo = _MockSemesterRepository();
    final user = _MockUserProfile();
    when(() => user.id).thenReturn('student');
    final semesters = <Semester>[];
    when(() => repo.list('student')).thenAnswer((_) async => semesters);
    when(
      () => repo.create(
        userId: 'student',
        name: 'Học kỳ 1',
        academicYear: '2026–2027',
      ),
    ).thenAnswer((_) async {
      semesters.add(
        const Semester(id: 's1', name: 'Học kỳ 1', academicYear: '2026–2027'),
      );
    });
    sl.registerSingleton(GetSemestersUseCase(repo));
    sl.registerSingleton(CreateSemesterUseCase(repo));
    final courses = _MockCourseRepository();
    when(
      () => courses.list(userId: 'student', semesterId: 's1'),
    ).thenAnswer((_) async => []);
    sl.registerSingleton(GetCoursesUseCase(courses));

    final router = GoRouter(
      initialLocation: '/utilities',
      routes: [
        GoRoute(
          path: '/utilities',
          builder: (_, _) => const StudyUtilitiesHubScreen(),
        ),
        GoRoute(
          path: '/utilities/semesters',
          builder: (_, _) => const SemesterPlanScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _TestAuthController(user)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('Kế hoạch học kỳ'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có học kỳ nào.'), findsOneWidget);

    await tester.tap(find.text('Tạo học kỳ'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '   ');
    await tester.enterText(fields.at(1), '2026/27');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Nhập tên học kỳ.'), findsOneWidget);
    expect(find.text('Nhập năm học theo mẫu 2026–2027.'), findsOneWidget);
    expect(semesters, isEmpty);

    await tester.enterText(fields.at(0), ' Học kỳ 1 ');
    await tester.enterText(fields.at(1), '2026 - 2027');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Học kỳ 1'), findsOneWidget);
    expect(find.text('2026–2027'), findsOneWidget);
  });

  testWidgets(
    'Cập nhật danh sách và tổng tín chỉ khi thêm môn hoặc đổi học kỳ',
    (tester) async {
      final semesters = _MockSemesterRepository();
      final courses = _MockCourseRepository();
      final user = _MockUserProfile();
      when(() => user.id).thenReturn('student');
      when(() => semesters.list('student')).thenAnswer(
        (_) async => const [
          Semester(id: 's1', name: 'Học kỳ 1', academicYear: '2026–2027'),
          Semester(id: 's2', name: 'Học kỳ 2', academicYear: '2026–2027'),
        ],
      );
      final saved = [
        const Course(id: 'c0', code: 'MA101', name: 'Đại số', credits: 2),
      ];
      when(
        () => courses.list(userId: 'student', semesterId: 's1'),
      ).thenAnswer((_) async => const []);
      when(
        () => courses.list(userId: 'student', semesterId: 's2'),
      ).thenAnswer((_) async => List.of(saved));
      final saveCourse = when(
        () => courses.create(
          userId: 'student',
          semesterId: 's2',
          code: 'CS101',
          name: 'Lập trình',
          credits: 3,
        ),
      );
      saveCourse.thenAnswer((_) async {
        if (saved.any((course) => course.code == 'CS101')) {
          throw const DuplicateCourseCode();
        }
        saved.add(
          const Course(id: 'c1', code: 'CS101', name: 'Lập trình', credits: 3),
        );
      });
      sl.registerSingleton(GetSemestersUseCase(semesters));
      sl.registerSingleton(GetCoursesUseCase(courses));
      sl.registerSingleton(CreateCourseUseCase(courses));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _TestAuthController(user),
            ),
          ],
          child: const MaterialApp(home: SemesterPlanScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tín chỉ đăng ký'), findsOneWidget);
      expect(find.text('0 tín chỉ'), findsOneWidget);
      final picker = find.byType(DropdownButton<String>);
      await tester.tap(picker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Học kỳ 2').last);
      await tester.pumpAndSettle();
      expect(find.text('2 tín chỉ'), findsOneWidget);
      expect(find.text('0 tín chỉ'), findsNothing);

      await tester.tap(find.text('Thêm môn học'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(2), '1.5');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(find.text('Nhập mã môn.'), findsOneWidget);
      expect(find.text('Nhập tên môn.'), findsOneWidget);
      expect(find.text('Nhập số tín chỉ là số nguyên dương.'), findsOneWidget);
      expect(saved, hasLength(1));

      Future<void> fillAndSave() async {
        await tester.enterText(fields.at(0), ' cs101 ');
        await tester.enterText(fields.at(1), ' Lập trình ');
        await tester.enterText(fields.at(2), '3');
        await tester.tap(find.text('Lưu'));
        await tester.pumpAndSettle();
      }

      await fillAndSave();
      expect(find.byType(AlertDialog), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Lập trình'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Lập trình'), findsOneWidget);
      expect(find.text('CS101 · 3 tín chỉ'), findsOneWidget);
      expect(find.text('5 tín chỉ'), findsOneWidget);
      expect(find.text('2 tín chỉ'), findsNothing);

      await tester.tap(find.text('Thêm môn học'));
      await tester.pumpAndSettle();
      await fillAndSave();
      expect(find.text('Mã môn đã có trong học kỳ này.'), findsOneWidget);
      expect(saved, hasLength(2));
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      await tester.tap(picker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Học kỳ 1').last);
      await tester.pumpAndSettle();
      expect(find.text('Học kỳ này chưa có môn học.'), findsOneWidget);
      expect(find.text('Lập trình'), findsNothing);
      expect(find.text('0 tín chỉ'), findsOneWidget);
      expect(find.text('5 tín chỉ'), findsNothing);
    },
  );

  testWidgets('Xếp lớp kiểm tra dữ liệu, lưu đúng môn và điền sẵn khi sửa', (
    tester,
  ) async {
    final semesters = _MockSemesterRepository();
    final courses = _MockCourseRepository();
    final user = _MockUserProfile();
    when(() => user.id).thenReturn('student');
    when(() => semesters.list('student')).thenAnswer(
      (_) async => const [
        Semester(id: 's1', name: 'Học kỳ 1', academicYear: '2026–2027'),
      ],
    );
    CourseSession? saved;
    var hasConflict = true;
    when(() => courses.list(userId: 'student', semesterId: 's1')).thenAnswer(
      (_) async => [
        Course(
          id: 'c1',
          code: 'CS101',
          name: 'Lập trình',
          credits: 3,
          session: saved,
        ),
      ],
    );
    when(
      () => courses.saveSession(
        userId: 'student',
        semesterId: 's1',
        courseId: 'c1',
        session: any(named: 'session'),
      ),
    ).thenAnswer((call) async {
      if (hasConflict) {
        throw CourseSessionConflicts([
          (courseName: 'Đại số', startMinute: 480, endMinute: 540),
        ]);
      }
      saved = call.namedArguments[#session] as CourseSession;
    });
    sl.registerSingleton(GetSemestersUseCase(semesters));
    sl.registerSingleton(GetCoursesUseCase(courses));
    sl.registerSingleton(SaveCourseSessionUseCase(courses));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _TestAuthController(user)),
        ],
        child: const MaterialApp(home: SemesterPlanScreen()),
      ),
    );
    await tester.pumpAndSettle();
    final scheduleButton = find.text('Xếp lớp');
    Future<void> openSchedule() async {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(
        scheduleButton.evaluate().isEmpty
            ? find.byTooltip('Xếp lớp')
            : scheduleButton,
      );
    }

    await openSchedule();
    await tester.pumpAndSettle();

    Future<void> setTime(String label, String hour, String minute) async {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final dialog = find.byType(TimePickerDialog);
      final inputs = find.descendant(
        of: dialog,
        matching: find.byType(TextField),
      );
      await tester.enterText(inputs.at(0), hour);
      await tester.enterText(inputs.at(1), minute);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await setTime('Giờ kết thúc: 08:00', '07', '00');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Nhập mã lớp.'), findsOneWidget);
    expect(find.text('Giờ kết thúc phải sau giờ bắt đầu.'), findsOneWidget);
    expect(saved, isNull);

    await setTime('Giờ kết thúc: 07:00', '09', '15');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, ' CS101-L2 ');
    await tester.ensureVisible(fields.last);
    await tester.enterText(fields.last, ' B204 ');
    final day = find.byType(DropdownButtonFormField<int>);
    await tester.ensureVisible(day);
    await tester.tap(day);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thứ tư').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Trùng giờ với'), findsOneWidget);
    expect(find.text('Đại số'), findsOneWidget);
    expect(find.text('Thứ tư · 08:00–09:00'), findsOneWidget);
    expect(find.text(' CS101-L2 '), findsOneWidget);
    expect(find.text(' B204 '), findsOneWidget);
    expect(find.text('Giờ kết thúc: 09:15'), findsOneWidget);
    expect(saved, isNull);

    hasConflict = false;
    await setTime('Giờ bắt đầu: 07:00', '09', '00');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(saved?.weekday, DateTime.wednesday);
    expect(saved?.startMinute, 540);
    expect(find.text('Lớp CS101-L2'), findsOneWidget);
    expect(find.text('Thứ tư · 09:00–09:15'), findsOneWidget);
    expect(find.text('Phòng B204'), findsOneWidget);

    await openSchedule();
    await tester.pumpAndSettle();
    expect(find.text('CS101-L2'), findsOneWidget);
    expect(find.text('Thứ tư'), findsOneWidget);
    expect(find.text('Giờ bắt đầu: 09:00'), findsOneWidget);
    expect(find.text('Giờ kết thúc: 09:15'), findsOneWidget);
    expect(find.text('B204'), findsOneWidget);
    await tester.ensureVisible(fields.last);
    await tester.enterText(fields.last, '');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(saved?.room, isNull);
    expect(find.text('Lớp CS101-L2'), findsOneWidget);
    expect(find.text('Phòng B204'), findsNothing);
  });

  testWidgets('Thời khóa biểu sắp theo thứ và giờ, theo đúng học kỳ đã chọn', (
    tester,
  ) async {
    final semesters = _MockSemesterRepository();
    final courses = _MockCourseRepository();
    final user = _MockUserProfile();
    when(() => user.id).thenReturn('student');
    when(() => semesters.list('student')).thenAnswer(
      (_) async => const [
        Semester(id: 's1', name: 'Học kỳ 1', academicYear: '2026–2027'),
        Semester(id: 's2', name: 'Học kỳ 2', academicYear: '2026–2027'),
      ],
    );
    when(() => courses.list(userId: 'student', semesterId: 's1')).thenAnswer(
      (_) async => const [
        Course(
          id: 'c1',
          code: 'MA101',
          name: 'Đại số',
          credits: 2,
          session: CourseSession(
            classCode: 'MA-L1',
            weekday: DateTime.monday,
            startMinute: 600,
            endMinute: 660,
          ),
        ),
        Course(
          id: 'c2',
          code: 'PE101',
          name: 'Thể dục',
          credits: 2,
          session: CourseSession(
            classCode: 'PE-L1',
            weekday: DateTime.sunday,
            startMinute: 420,
            endMinute: 480,
          ),
        ),
        Course(
          id: 'c3',
          code: 'CS101',
          name: 'Lập trình',
          credits: 3,
          session: CourseSession(
            classCode: 'CS-L2',
            weekday: DateTime.monday,
            startMinute: 480,
            endMinute: 600,
            room: 'B204',
          ),
        ),
        Course(id: 'c4', code: 'EN101', name: 'Ngoại ngữ', credits: 2),
      ],
    );
    when(() => courses.list(userId: 'student', semesterId: 's2')).thenAnswer(
      (_) async => const [
        Course(id: 'c5', code: 'CH101', name: 'Hóa học', credits: 3),
      ],
    );
    sl.registerSingleton(GetSemestersUseCase(semesters));
    sl.registerSingleton(GetCoursesUseCase(courses));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _TestAuthController(user)),
        ],
        child: const MaterialApp(home: SemesterPlanScreen()),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> openTimetable() async {
      await tester.tap(find.text('Xem thời khóa biểu'));
      await tester.pumpAndSettle();
      expect(find.text('Thời khóa biểu'), findsOneWidget);
    }

    await openTimetable();
    expect(find.text('Học kỳ 1'), findsOneWidget);
    expect(find.text('Lớp CS-L2'), findsOneWidget);
    expect(find.text('08:00–10:00'), findsOneWidget);
    expect(find.text('Phòng B204'), findsOneWidget);
    expect(find.text('Ngoại ngữ'), findsNothing);
    final labels = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data);
    expect(
      labels,
      containsAllInOrder([
        'Thứ hai',
        'Lập trình',
        'Đại số',
        'Thứ ba',
        'Thứ tư',
        'Thứ năm',
        'Thứ sáu',
        'Thứ bảy',
        'Chủ nhật',
        'Thể dục',
      ]),
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học kỳ 2').last);
    await tester.pumpAndSettle();
    await openTimetable();
    expect(find.text('Học kỳ 2'), findsOneWidget);
    expect(find.text('Chưa có buổi học nào được xếp'), findsOneWidget);
    expect(find.text('Lập trình'), findsNothing);
    expect(find.text('Hóa học'), findsNothing);
    expect(find.textContaining('Quay lại Kế hoạch học kỳ'), findsOneWidget);
  });

  testWidgets('Lịch tuần dễ cuộn trên điện thoại tối với tên môn dài', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 580));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final user = _MockUserProfile();
    when(() => user.id).thenReturn('student');
    const name =
        'Thiết kế và phát triển hệ thống thông tin quản lý doanh nghiệp';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _TestAuthController(user)),
        ],
        child: MaterialApp(
          theme: ThemeData.from(
            colorScheme: const ColorScheme.dark(
              surface: AppColors.darkSurface,
              onSurface: AppColors.darkTextPrimary,
            ),
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.5)),
            child: child!,
          ),
          home: const WeeklyTimetableScreen(
            userId: 'student',
            semester: Semester(
              id: 's1',
              name: 'Học kỳ 1',
              academicYear: '2026–2027',
            ),
            courses: [
              Course(
                id: 'c1',
                code: 'CS1',
                name: name,
                credits: 3,
                session: CourseSession(
                  classCode: 'CS1-L2',
                  weekday: DateTime.monday,
                  startMinute: 480,
                  endMinute: 600,
                  room: 'B204',
                ),
              ),
              Course(
                id: 'c2',
                code: 'PE1',
                name: 'Thể dục',
                credits: 1,
                session: CourseSession(
                  classCode: 'PE1-L1',
                  weekday: DateTime.sunday,
                  startMinute: 600,
                  endMinute: 660,
                  room: 'Sân A',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thứ hai').hitTestable(), findsOneWidget);
    expect(find.text('08:00–10:00').hitTestable(), findsOneWidget);
    expect(find.text(name).hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.text('Phòng B204'));
    await tester.pumpAndSettle();
    expect(find.text('Phòng B204').hitTestable(), findsOneWidget);
    expect(tester.getSize(find.text(name)).height, greaterThan(48));
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(find.text('Phòng Sân A'), 300);
    await tester.pumpAndSettle();
    expect(find.text('Chủ nhật').hitTestable(), findsOneWidget);
    expect(find.text('10:00–11:00').hitTestable(), findsOneWidget);
    expect(find.text('Phòng Sân A').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Lịch thi kiểm tra trường bắt buộc, lưu và lọc theo học kỳ', (
    tester,
  ) async {
    final semesters = _MockSemesterRepository();
    final courses = _MockCourseRepository();
    final exams = _MockExamRepository();
    final user = _MockUserProfile();
    when(() => user.id).thenReturn('student');
    when(() => semesters.list('student')).thenAnswer(
      (_) async => const [
        Semester(id: 's1', name: 'Học kỳ 1', academicYear: '2026–2027'),
        Semester(id: 's2', name: 'Học kỳ 2', academicYear: '2026–2027'),
      ],
    );
    when(() => courses.list(userId: 'student', semesterId: 's1')).thenAnswer(
      (_) async => const [
        Course(id: 'c1', code: 'MA101', name: 'Đại số', credits: 2),
      ],
    );
    when(() => courses.list(userId: 'student', semesterId: 's2')).thenAnswer(
      (_) async => const [
        Course(id: 'c2', code: 'CH101', name: 'Hóa học', credits: 3),
      ],
    );
    final saved = <Exam>[];
    ExamDetails? details;
    when(
      () => exams.list(userId: 'student', semesterId: 's1'),
    ).thenAnswer((_) async => List.of(saved));
    when(
      () => exams.list(userId: 'student', semesterId: 's2'),
    ).thenAnswer((_) async => const []);
    when(
      () => exams.create(
        userId: 'student',
        semesterId: 's1',
        courseId: 'c1',
        startsAt: any(named: 'startsAt'),
        details: any(named: 'details'),
      ),
    ).thenAnswer((call) async {
      details = call.namedArguments[#details] as ExamDetails;
      final startsAt = call.namedArguments[#startsAt] as DateTime;
      saved.add(Exam(id: 'exam1', courseName: 'Đại số', startsAt: startsAt));
    });
    sl.registerSingleton(GetSemestersUseCase(semesters));
    sl.registerSingleton(GetCoursesUseCase(courses));
    sl.registerSingleton(GetExamsUseCase(exams));
    sl.registerSingleton(CreateExamUseCase(exams));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _TestAuthController(user)),
        ],
        child: const MaterialApp(home: SemesterPlanScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lịch thi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thêm lịch thi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Chọn môn thi.'), findsOneWidget);
    expect(find.text('Chọn ngày thi.'), findsOneWidget);
    expect(find.text('Chọn giờ thi.'), findsOneWidget);
    expect(saved, isEmpty);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MA101 · Đại số').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ngày thi'));
    await tester.pumpAndSettle();
    final date = tester
        .widget<DatePickerDialog>(find.byType(DatePickerDialog))
        .initialDate!;
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Giờ thi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final room = find.widgetWithText(TextFormField, 'Phòng thi');
    await tester.ensureVisible(room);
    await tester.enterText(room, ' B204 ');
    final topics = find.widgetWithText(TextFormField, 'Chủ đề ôn tập');
    await tester.scrollUntilVisible(
      topics,
      150,
      scrollable: find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.enterText(topics, ' Ma trận\nĐịnh thức ');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(saved.single.startsAt, DateTime(date.year, date.month, date.day, 8));
    expect(details?.room, 'B204');
    expect(details?.topics, 'Ma trận\nĐịnh thức');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Đại số'), findsOneWidget);
    final context = tester.element(find.text('Đại số'));
    final formattedDate = MaterialLocalizations.of(
      context,
    ).formatCompactDate(date);
    expect(find.text('$formattedDate · 08:00'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học kỳ 2').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lịch thi'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có lịch thi sắp tới'), findsOneWidget);
    expect(find.text('Đại số'), findsNothing);
    verify(() => exams.list(userId: 'student', semesterId: 's2')).called(1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Lịch thi sắp tới xếp theo giờ và đếm theo ngày trên máy', (
    tester,
  ) async {
    final exams = _MockExamRepository();
    final user = _MockUserProfile();
    when(() => user.id).thenReturn('student');
    var now = DateTime(2026, 12, 11, 9, 30);
    when(() => exams.list(userId: 'student', semesterId: 's1')).thenAnswer(
      (_) async => [
        Exam(
          id: 'later',
          courseName: 'Hóa học',
          startsAt: DateTime(2026, 12, 11, 15),
        ),
        Exam(
          id: 'passed',
          courseName: 'Đại số',
          startsAt: DateTime(2026, 12, 11, 9),
        ),
        Exam(
          id: 'tomorrow',
          courseName: 'Vật lý',
          startsAt: DateTime(2026, 12, 12, 8),
        ),
        Exam(
          id: 'earlier',
          courseName: 'Lập trình',
          startsAt: DateTime(2026, 12, 11, 10),
        ),
        Exam(
          id: 'future',
          courseName: 'Ngoại ngữ',
          startsAt: DateTime(2026, 12, 14, 8),
        ),
      ],
    );
    sl.registerSingleton(GetExamsUseCase(exams));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => _TestAuthController(user)),
        ],
        child: MaterialApp(
          home: SemesterExamsScreen(
            userId: 'student',
            semester: const Semester(
              id: 's1',
              name: 'Học kỳ 1',
              academicYear: '2026–2027',
            ),
            courses: const [],
            now: () => now,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Iterable<String?> labels() =>
        tester.widgetList<Text>(find.byType(Text)).map((text) => text.data);
    expect(
      labels(),
      containsAllInOrder([
        'Lịch thi sắp tới',
        'Lập trình',
        'Hôm nay',
        'Hóa học',
        'Hôm nay',
        'Vật lý',
        'Ngày mai',
        'Ngoại ngữ',
        'Còn 3 ngày',
        'Lịch thi đã qua',
        'Đại số',
      ]),
    );
    expect(find.text('Đại số'), findsOneWidget);

    now = DateTime(2026, 12, 11, 23, 50);
    await tester.pump(const Duration(seconds: 30));
    expect(
      labels(),
      containsAllInOrder([
        'Lịch thi sắp tới',
        'Vật lý',
        'Ngày mai',
        'Lịch thi đã qua',
      ]),
    );
    expect(find.text('Hôm nay'), findsNothing);

    now = DateTime(2026, 12, 15);
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('Chưa có lịch thi sắp tới'), findsOneWidget);
    verify(() => exams.list(userId: 'student', semesterId: 's1')).called(1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Chi tiết và checklist theo đúng buổi thi khi quay lại danh sách',
    (tester) async {
      final exams = _MockExamRepository();
      final user = _MockUserProfile();
      when(() => user.id).thenReturn('student');
      final first = Exam(
        id: 'midterm',
        courseName: 'Đại số',
        startsAt: DateTime(2026, 12, 12, 8),
      );
      final second = Exam(
        id: 'final',
        courseName: 'Đại số',
        startsAt: DateTime(2026, 12, 15, 14, 30),
      );
      final checklist = [const ExamChecklistItem(title: 'Thẻ sinh viên')];
      when(
        () => exams.list(userId: 'student', semesterId: 's1'),
      ).thenAnswer((_) async => [first, second]);
      when(
        () => exams.getById(
          userId: 'student',
          semesterId: 's1',
          examId: 'midterm',
        ),
      ).thenAnswer(
        (_) async => (exam: first, details: const ExamDetails(room: 'A101')),
      );
      when(
        () =>
            exams.getById(userId: 'student', semesterId: 's1', examId: 'final'),
      ).thenAnswer(
        (_) async => (
          exam: second,
          details: ExamDetails(
            type: 'Cuối kỳ',
            room: 'B204',
            seatNumber: '12',
            durationMinutes: 90,
            weightPercent: 0,
            format: '  ',
            topics: 'Ma trận',
            checklist: List.of(checklist),
          ),
        ),
      );
      when(
        () => exams.addChecklistItem(
          userId: 'student',
          semesterId: 's1',
          examId: 'final',
          title: 'Ôn ma trận',
        ),
      ).thenAnswer((_) async {
        checklist.add(const ExamChecklistItem(title: 'Ôn ma trận'));
      });
      when(
        () => exams.setChecklistItemCompleted(
          userId: 'student',
          semesterId: 's1',
          examId: 'final',
          index: 1,
          completed: any(named: 'completed'),
        ),
      ).thenAnswer((call) async {
        checklist[1] = ExamChecklistItem(
          title: 'Ôn ma trận',
          completed: call.namedArguments[#completed] as bool,
        );
      });
      sl.registerSingleton(GetExamsUseCase(exams));
      sl.registerSingleton(GetExamDetailsUseCase(exams));
      sl.registerSingleton(ManageExamChecklistUseCase(exams));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _TestAuthController(user),
            ),
          ],
          child: MaterialApp(
            home: SemesterExamsScreen(
              userId: 'student',
              semester: const Semester(
                id: 's1',
                name: 'Học kỳ 1',
                academicYear: '2026–2027',
              ),
              courses: const [],
              now: () => DateTime(2026, 12, 11),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Đại số'), findsNWidgets(2));
      await tester.tap(find.byKey(const ValueKey('final')));
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết lịch thi'), findsOneWidget);
      expect(find.text('Đại số'), findsOneWidget);
      final context = tester.element(find.text('Đại số'));
      expect(
        find.text(
          MaterialLocalizations.of(context).formatCompactDate(second.startsAt),
        ),
        findsOneWidget,
      );
      for (final value in ['14:30', 'B204', '12', '90 phút', '0%']) {
        expect(find.text(value), findsOneWidget);
      }
      expect(find.text('Chưa cập nhật'), findsOneWidget);
      expect(find.text('A101'), findsNothing);

      final addButton = find.text('Thêm việc');
      Future<void> showChecklist() async {
        await tester.scrollUntilVisible(
          addButton,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }

      final nameField = find.widgetWithText(TextFormField, 'Tên việc');
      await tester.scrollUntilVisible(find.text('Ma trận'), 160);
      expect(find.text('Chủ đề ôn thi'), findsOneWidget);
      await showChecklist();
      expect(find.text('Thẻ sinh viên'), findsOneWidget);
      await tester.enterText(nameField, '   ');
      await tester.tap(addButton);
      await tester.pumpAndSettle();
      expect(find.text('Nhập tên việc.'), findsOneWidget);
      expect(checklist, hasLength(1));

      await tester.enterText(nameField, ' Ôn ma trận ');
      await tester.tap(addButton);
      await tester.pumpAndSettle();
      final item = find.widgetWithText(CheckboxListTile, 'Ôn ma trận');
      expect(tester.widget<CheckboxListTile>(item).value, isFalse);
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(tester.widget<CheckboxListTile>(item).value, isTrue);
      expect(find.text('1/2 việc đã hoàn thành'), findsOneWidget);
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(tester.widget<CheckboxListTile>(item).value, isFalse);
      expect(find.text('0/2 việc đã hoàn thành'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Lịch thi sắp tới'), findsOneWidget);
      expect(find.text('Đại số'), findsNWidgets(2));
      await tester.tap(find.byKey(const ValueKey('midterm')));
      await tester.pumpAndSettle();
      expect(find.text('08:00'), findsOneWidget);
      expect(find.text('A101'), findsOneWidget);
      expect(find.text('B204'), findsNothing);
      await tester.scrollUntilVisible(find.text('Chủ đề ôn thi'), 160);
      expect(
        find.descendant(
          of: find
              .ancestor(
                of: find.text('Chủ đề ôn thi'),
                matching: find.byType(Column),
              )
              .first,
          matching: find.text('Chưa cập nhật'),
        ),
        findsOneWidget,
      );
      await showChecklist();
      expect(find.text('Chưa có việc nào.'), findsOneWidget);
      expect(item, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('final')));
      await tester.pumpAndSettle();
      await showChecklist();
      expect(tester.widget<CheckboxListTile>(item).value, isFalse);
      verify(
        () => exams.getById(
          userId: 'student',
          semesterId: 's1',
          examId: 'midterm',
        ),
      ).called(1);
      verify(
        () =>
            exams.getById(userId: 'student', semesterId: 's1', examId: 'final'),
      ).called(5);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      '05.13 và 05.14 đọc được trên màn hình hẹp ở chế độ ${brightness.name}',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final exams = _MockExamRepository();
        final user = _MockUserProfile();
        when(() => user.id).thenReturn('student');
        const name =
            'Thiết kế và triển khai hệ thống thông tin quản lý doanh nghiệp';
        final today = Exam(
          id: 'today',
          courseName: name,
          startsAt: DateTime(2026, 12, 11, 14),
        );
        final tomorrow = Exam(
          id: 'tomorrow',
          courseName: name,
          startsAt: DateTime(2026, 12, 12, 8),
        );
        when(
          () => exams.list(userId: 'student', semesterId: 's1'),
        ).thenAnswer((_) async => [tomorrow, today]);
        when(
          () => exams.getById(
            userId: 'student',
            semesterId: 's1',
            examId: 'today',
          ),
        ).thenAnswer(
          (_) async => (exam: today, details: const ExamDetails(room: 'A101')),
        );
        final longTopics = List.filled(
          12,
          'Ôn quy trình quản lý dữ liệu và mô hình nghiệp vụ.',
        ).join('\n');
        when(
          () => exams.getById(
            userId: 'student',
            semesterId: 's1',
            examId: 'tomorrow',
          ),
        ).thenAnswer(
          (_) async => (
            exam: tomorrow,
            details: ExamDetails(
              room: 'B204',
              topics: longTopics,
              checklist: const [
                ExamChecklistItem(
                  title: 'Mang thẻ sinh viên và tài liệu được phép sử dụng',
                ),
              ],
            ),
          ),
        );
        sl.registerSingleton(GetExamsUseCase(exams));
        sl.registerSingleton(GetExamDetailsUseCase(exams));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                () => _TestAuthController(user),
              ),
            ],
            child: MaterialApp(
              theme: ThemeData.from(
                colorScheme: brightness == Brightness.light
                    ? const ColorScheme.light(
                        surface: AppColors.bgWhite,
                        onSurface: AppColors.textPrimary,
                        secondary: AppColors.warmSand,
                        onSecondary: AppColors.textPrimary,
                      )
                    : const ColorScheme.dark(
                        surface: AppColors.darkSurface,
                        onSurface: AppColors.darkTextPrimary,
                        secondary: AppColors.warmSand,
                        onSecondary: AppColors.darkBgMain,
                      ),
              ),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(1.5)),
                child: child!,
              ),
              home: SemesterExamsScreen(
                userId: 'student',
                semester: const Semester(
                  id: 's1',
                  name: 'Học kỳ 1',
                  academicYear: '2026–2027',
                ),
                courses: const [],
                now: () => DateTime(2026, 12, 11, 9),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final todayCard = find.byKey(const ValueKey('today'));
        final tomorrowCard = find.byKey(const ValueKey('tomorrow'));
        expect(
          tester.getTopLeft(todayCard).dy,
          lessThan(tester.getTopLeft(tomorrowCard).dy),
        );
        expect(
          tester
              .getSize(
                find.descendant(of: todayCard, matching: find.text(name)),
              )
              .height,
          greaterThan(40),
        );
        expect(
          find.descendant(of: todayCard, matching: find.text('Hôm nay')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: tomorrowCard, matching: find.text('Ngày mai')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(tomorrowCard, 160);
        await tester.pumpAndSettle();
        await tester.tap(tomorrowCard);
        await tester.pumpAndSettle();
        expect(find.text('Chi tiết lịch thi'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('08:00'), 160);
        await tester.pumpAndSettle();
        expect(find.text('08:00').hitTestable(), findsOneWidget);
        await tester.ensureVisible(find.text('B204'));
        await tester.pumpAndSettle();
        expect(find.text('B204').hitTestable(), findsOneWidget);
        expect(find.text('A101'), findsNothing);
        await tester.scrollUntilVisible(find.text('Chủ đề ôn thi'), 160);
        await tester.pumpAndSettle();
        expect(find.text(longTopics), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Checklist ôn thi'),
          220,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(CheckboxListTile), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Lịch thi sắp tới'), findsOneWidget);
        await tester.ensureVisible(todayCard);
        await tester.pumpAndSettle();
        await tester.tap(todayCard);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text('A101'), 160);
        await tester.pumpAndSettle();
        expect(find.text('A101').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
