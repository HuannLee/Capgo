import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/presentation/controllers/auth_controller.dart';
import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/features/study/data/sqlite_study_course_repository.dart';
import 'package:capgo/features/study/domain/study_course.dart';
import 'package:capgo/features/study/domain/study_deadline.dart';
import 'package:capgo/features/study/presentation/providers/study_deadline_providers.dart';
import 'package:capgo/features/study/presentation/providers/study_schedule_providers.dart';
import 'package:capgo/features/study/presentation/screens/study_deadlines_screen.dart';
import 'package:capgo/features/study/presentation/screens/study_courses_screen.dart';
import 'package:capgo/features/study/presentation/screens/study_utilities_hub_screen.dart';
import 'package:capgo/features/study/presentation/study_file_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';

class _Repository extends Mock implements DeadlineRepository {}

class _Files extends Mock implements StudyFileActions {}

class _AppDatabase extends Mock implements AppDatabase {}

class _Database extends Mock implements Database {}

class _Transaction extends Mock implements Transaction {}

class _AuthController extends AuthController {
  @override
  AuthState build() => const AuthState(
    user: UserProfile(
      id: 'u1',
      fullName: 'An',
      username: 'an',
      email: 'an@example.com',
      studentId: '',
      className: '',
      university: '',
    ),
  );
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Form bài tập 320dp chữ lớn và bàn phím $brightness', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _Repository();
      when(() => repo.list('u1')).thenAnswer((_) async => right([]));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_AuthController.new),
            deadlineRepositoryProvider.overrideWithValue(repo),
            studyCoursesProvider('u1').overrideWith(
              (_) async => [
                const StudyCourse(
                  id: 'a',
                  name:
                      'Cơ sở dữ liệu nâng cao và thực hành lập trình ứng dụng',
                ),
              ],
            ),
          ],
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(
                ctx,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: const StudyDeadlinesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tạo bài tập cá nhân'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu bài tập'));
      await tester.pumpAndSettle();
      expect(find.text('Nhập tên bài tập'), findsOneWidget);
      expect(find.text('Chọn môn học'), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.enterText(
        find.byType(TextFormField).first,
        'Tên bài tập dài ' * 12,
      );
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(find.text('Lưu bài tập')).dy, lessThan(380));
      expect(tester.takeException(), isNull);
    });
  }
  for (final brightness in Brightness.values) {
    testWidgets('Bài cá nhân trên màn hình nhỏ $brightness', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _Repository();
      final item = StudyDeadline(
        id: 'a',
        title: 'Báo cáo',
        courseId: 'c',
        courseName: 'Cơ sở dữ liệu nâng cao và thực hành',
        dueAt: DateTime.now(),
        status: DeadlineStatus.todo,
        personal: true,
      );
      when(() => repository.list('u1')).thenAnswer((_) async => right([item]));
      when(
        () => repository.find('u1', 'a'),
      ).thenAnswer((_) async => right(item));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_AuthController.new),
            deadlineRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(
                ctx,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: const StudyDeadlinesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Báo cáo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Báo cáo'));
      await tester.pumpAndSettle();
      expect(find.text('Đánh dấu hoàn thành'), findsOneWidget);
      expect(find.text('Chọn file để nộp'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Chi tiết môn tối 320px, ba tab và đúng ba nguồn', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _Repository();
    when(() => repo.list('u1')).thenAnswer((_) async => right([]));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_AuthController.new),
          deadlineRepositoryProvider.overrideWithValue(repo),
          studyCoursesProvider('u1').overrideWith(
            (_) async => [
              const StudyCourse(
                id: 'a',
                name: 'Cơ sở dữ liệu nâng cao',
                code: 'SQL',
                credits: 3,
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const StudyCoursesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cơ sở dữ liệu nâng cao'));
    await tester.pumpAndSettle();
    expect(find.byType(Tab), findsNWidgets(3));
    await tester.tap(find.byTooltip('Thêm Slide'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(ListTile),
      ),
      findsNWidgets(3),
    );
    for (final s in [
      'Chọn file từ thiết bị',
      'Chọn từ thư viện tài liệu TV2-06',
      'Thêm đường dẫn HTTP/HTTPS',
    ]) {
      expect(find.text(s), findsOneWidget);
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bài tập'));
    await tester.pumpAndSettle();
    expect(find.text('Thêm bài tập'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  setUpAll(() {
    registerFallbackValue((Transaction _) async => <StudyCourse>[]);
  });

  testWidgets('Chuyển tuần và xem tất cả, kết hợp tìm kiếm và trạng thái', (
    tester,
  ) async {
    final repository = _Repository();
    when(() => repository.list('u1')).thenAnswer(
      (_) async => right([
        StudyDeadline(
          id: 'monday',
          title: 'Lab thứ Hai',
          courseName: 'Lập trình',
          dueAt: DateTime(2026, 12, 14),
          status: DeadlineStatus.todo,
        ),
        StudyDeadline(
          id: 'sunday',
          title: 'Lab Chủ nhật',
          courseName: 'Cơ sở dữ liệu',
          dueAt: DateTime(2026, 12, 13, 23, 59),
          status: DeadlineStatus.submitted,
        ),
      ]),
    );
    await _open(
      tester,
      repository,
      StudyDeadlinesScreen(clock: () => DateTime(2026, 12, 13)),
    );

    expect(find.text('Tuần 7 – 13/12'), findsOneWidget);
    expect(find.text('Lab Chủ nhật'), findsNothing);
    await tester.tap(find.text('Đã hoàn thành (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Lab Chủ nhật'), findsOneWidget);
    expect(find.text('Cơ sở dữ liệu'), findsOneWidget);
    expect(find.byTooltip('Hạn nộp 13/12/2026 23:59'), findsOneWidget);
    expect(find.text('Lab thứ Hai'), findsNothing);

    await tester.tap(find.byTooltip('Tuần sau'));
    await tester.pumpAndSettle();
    expect(find.text('Tuần 14 – 20/12'), findsOneWidget);
    expect(find.text('Lab thứ Hai'), findsOneWidget);
    expect(find.text('Lab Chủ nhật'), findsNothing);

    await tester.tap(find.byTooltip('Tuần trước'));
    await tester.pumpAndSettle();
    expect(find.text('Lab Chủ nhật'), findsOneWidget);
    expect(find.text('Lab thứ Hai'), findsNothing);

    await tester.tap(find.text('Tất cả'));
    await tester.pumpAndSettle();
    expect(find.text('Lab Chủ nhật'), findsOneWidget);
    expect(find.text('Lab thứ Hai'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'LAB');
    await tester.tap(find.byTooltip('Lọc bài tập'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<DeadlineStatus>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đã nộp').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Áp dụng'));
    await tester.pumpAndSettle();
    expect(find.text('Lab Chủ nhật'), findsOneWidget);
    expect(find.text('Lab thứ Hai'), findsNothing);
    await tester.enterText(find.byType(TextField), 'thứ hai');
    await tester.pumpAndSettle();
    expect(find.text('Không tìm thấy deadline'), findsOneWidget);
    verify(() => repository.list('u1')).called(1);
  });

  testWidgets('Mở Deadline từ Tiện ích và báo danh sách trống', (tester) async {
    final repository = _Repository();
    when(() => repository.list('u1')).thenAnswer((_) async => right([]));
    await _open(tester, repository, const StudyUtilitiesHubScreen());

    await tester.tap(find.text('Deadline & bài tập'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có deadline'), findsOneWidget);
    verify(() => repository.list('u1')).called(1);
  });

  testWidgets(
    'Mở đúng bài, hủy chọn file và báo tài liệu chưa tải khi offline',
    (tester) async {
      final repository = _Repository();
      final files = _Files();
      final first = _assignment('first');
      final second = _assignment('second');
      when(
        () => repository.list('u1'),
      ).thenAnswer((_) async => right([first, second]));
      when(
        () => repository.find('u1', 'second'),
      ).thenAnswer((_) async => right(second));
      when(() => files.pickSubmission()).thenAnswer((_) async => null);
      when(
        () => files.openInstructorFile(null, second.instructorFileUrl),
      ).thenAnswer((_) async => StudyOpenResult.offline);
      await _open(
        tester,
        repository,
        StudyDeadlinesScreen(clock: () => DateTime(2026, 12, 11)),
        files: files,
      );

      await tester.tap(find.text('Bài second'));
      await tester.pumpAndSettle();
      expect(find.text('Yêu cầu second'), findsOneWidget);
      expect(find.text('Yêu cầu first'), findsNothing);
      await tester.tap(find.text('Chọn file để nộp'));
      await tester.pumpAndSettle();
      expect(find.text('Xác nhận nộp bài'), findsNothing);
      expect(find.text('Đã nộp'), findsNothing);
      verify(() => repository.find('u1', 'second')).called(1);
      verify(() => repository.list('u1')).called(1);
      verifyNoMoreInteractions(repository);

      await tester.tap(find.text('Mở tài liệu giảng viên'));
      await tester.pumpAndSettle();
      expect(
        find.text('Đang offline và tài liệu chưa được tải.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Lưu lỗi giữ trạng thái, nộp thành công làm mới lọc và mở lại file',
    (tester) async {
      final repository = _Repository();
      final files = _Files();
      var assignment = _assignment('target');
      const file = SubmissionFile(name: 'Bài nộp.txt', path: '/picked');
      when(
        () => repository.list('u1'),
      ).thenAnswer((_) async => right([assignment]));
      when(
        () => repository.find('u1', 'target'),
      ).thenAnswer((_) async => right(assignment));
      when(() => files.pickSubmission()).thenAnswer((_) async => file);
      when(
        () => files.openSubmission('stored.txt'),
      ).thenAnswer((_) async => StudyOpenResult.opened);
      when(() => repository.submit('u1', 'target', file)).thenAnswer(
        (_) async => left(const CacheFailure('Không thể lưu bài nộp.')),
      );
      await _open(
        tester,
        repository,
        StudyDeadlinesScreen(clock: () => DateTime(2026, 12, 11)),
        files: files,
      );
      await tester.tap(find.text('Bài target'));
      await tester.pumpAndSettle();

      Future<void> selectAndConfirm(String action) async {
        await tester.tap(find.text('Chọn file để nộp'));
        await tester.pumpAndSettle();
        expect(find.text('Bài nộp.txt'), findsOneWidget);
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
      }

      await selectAndConfirm('Hủy');
      verifyNever(() => repository.submit('u1', 'target', file));
      await selectAndConfirm('Nộp bài');
      expect(find.text('Không thể lưu bài nộp.'), findsOneWidget);
      expect(find.text('Đã nộp'), findsNothing);

      when(() => repository.submit('u1', 'target', file)).thenAnswer((_) async {
        assignment = _assignment('target', submitted: true);
        return right(unit);
      });
      await selectAndConfirm('Nộp bài');
      expect(find.text('Đã nộp'), findsOneWidget);
      expect(find.text('Chờ đồng bộ'), findsOneWidget);
      await tester.tap(find.text('Xem bài nộp'));
      await tester.pumpAndSettle();
      verify(() => files.openSubmission('stored.txt')).called(1);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Lọc bài tập'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<DeadlineStatus>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đã nộp').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();
      expect(find.text('Bài target'), findsOneWidget);
    },
  );

  testWidgets(
    'Hiện 50%, tách bài và tài liệu theo môn, mở được môn thiếu tài liệu',
    (tester) async {
      final appDatabase = _AppDatabase();
      final db = _Database();
      final transaction = _Transaction();
      when(() => appDatabase.database).thenAnswer((_) async => db);
      when(() => db.transaction<List<StudyCourse>>(any())).thenAnswer(
        (call) =>
            (call.positionalArguments.single
                as Future<List<StudyCourse>> Function(Transaction))(
              transaction,
            ),
      );
      when(() => transaction.rawQuery(any(), ['u1'])).thenAnswer(
        (_) async => [
          {
            'id': 'database',
            'name': 'Cơ sở dữ liệu',
            'syllabus_info': 'Đề cương SQL',
          },
          {
            'id': 'mobile',
            'name': 'Lập trình di động',
            'syllabus_info': 'Đề cương Flutter',
          },
          {'id': 'empty', 'name': 'Quản trị dự án'},
        ],
      );
      when(
        () => transaction.query(
          'documents_local',
          columns: [
            'id',
            'remote_owner',
            'course_id',
            'title',
            'content_text',
            'file_url',
            'resource_kind',
          ],
          where:
              "user_id = ? AND resource_kind IN ('slide', 'reference','local_syllabus','local_slide','local_reference')",
          whereArgs: ['u1'],
          orderBy: 'title COLLATE NOCASE',
        ),
      ).thenAnswer(
        (_) async => [
          {
            'course_id': 'database',
            'title': 'Slide SQL',
            'resource_kind': 'slide',
          },
          {
            'course_id': 'mobile',
            'title': 'Slide Flutter',
            'resource_kind': 'slide',
          },
          {
            'course_id': 'database',
            'title': 'Giáo trình SQL',
            'resource_kind': 'reference',
          },
          {
            'course_id': 'mobile',
            'title': 'Giáo trình Flutter',
            'resource_kind': 'reference',
          },
        ],
      );
      await tester.binding.setSurfaceSize(const Size(800, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _Repository();
      final matching = _assignment(
        'linked',
        courseId: 'database',
        submitted: true,
      );
      final pending = _assignment('assigned', courseId: 'database');
      final other = _assignment('same-name', courseId: 'old-database');
      final mobile = _assignment('flutter', courseId: 'mobile');
      when(
        () => repository.list('u1'),
      ).thenAnswer((_) async => right([matching, pending, other, mobile]));
      when(
        () => repository.find('u1', 'linked'),
      ).thenAnswer((_) async => right(matching));
      await _open(
        tester,
        repository,
        const StudyCoursesScreen(),
        loadCourses: () =>
            SqliteStudyCourseRepository(appDatabase).listCurrent('u1'),
      );
      expect(find.text('50% hoàn thành'), findsOneWidget);
      expect(find.text('Chưa có bài tập'), findsOneWidget);
      await tester.tap(find.text('Cơ sở dữ liệu'));
      await tester.pumpAndSettle();
      expect(find.text('Đề cương SQL'), findsOneWidget);
      expect(find.text('Slide SQL'), findsOneWidget);
      expect(find.text('Giáo trình SQL'), findsOneWidget);
      expect(find.text('Slide Flutter'), findsNothing);
      expect(find.text('Giáo trình Flutter'), findsNothing);
      await tester.tap(find.text('Bài tập'));
      await tester.pumpAndSettle();
      expect(find.text('Bài flutter'), findsNothing);
      expect(find.text('Bài linked'), findsOneWidget);
      expect(find.text('Bài assigned'), findsOneWidget);
      expect(find.text('Bài same-name'), findsNothing);
      await tester.tap(find.text('Bài linked'));
      await tester.pumpAndSettle();
      expect(find.text('Yêu cầu linked'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lập trình di động'));
      await tester.pumpAndSettle();
      expect(find.text('Đề cương Flutter'), findsOneWidget);
      expect(find.text('Slide Flutter'), findsOneWidget);
      expect(find.text('Giáo trình Flutter'), findsOneWidget);
      await tester.tap(find.text('Bài tập'));
      await tester.pumpAndSettle();
      expect(find.text('Bài flutter'), findsOneWidget);
      expect(find.text('Slide SQL'), findsNothing);
      expect(find.text('Giáo trình SQL'), findsNothing);
      expect(find.text('Bài linked'), findsNothing);
      expect(find.text('Bài assigned'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quản trị dự án'));
      await tester.pumpAndSettle();
      expect(find.text('Quản trị dự án'), findsOneWidget);
      for (final label in ['Đề cương', 'Slide', 'Tham khảo']) {
        expect(find.text('Chưa có $label.'), findsOneWidget);
      }
      await tester.tap(find.text('Thông tin'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có Link Meet.'), findsOneWidget);
      await tester.tap(find.text('Bài tập'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có bài tập.'), findsOneWidget);
    },
  );
}

StudyDeadline _assignment(
  String id, {
  String? courseId,
  bool submitted = false,
}) => StudyDeadline(
  id: id,
  title: 'Bài $id',
  description: 'Yêu cầu $id',
  courseName: 'Cơ sở dữ liệu',
  courseId: courseId,
  dueAt: DateTime(2026, 12, 12),
  status: submitted ? DeadlineStatus.submitted : DeadlineStatus.todo,
  instructorFileUrl: 'https://example.com/guide.pdf',
  submissionName: submitted ? 'Bài nộp.txt' : null,
  submissionPath: submitted ? 'stored.txt' : null,
);

Future<void> _open(
  WidgetTester tester,
  DeadlineRepository repository,
  Widget screen, {
  StudyFileActions? files,
  Future<List<StudyCourse>> Function()? loadCourses,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(_AuthController.new),
        deadlineRepositoryProvider.overrideWithValue(repository),
        scheduleEventsProvider('u1').overrideWith((_) async => right([])),
        if (files != null) studyFileActionsProvider.overrideWithValue(files),
        if (loadCourses != null)
          studyCoursesProvider('u1').overrideWith((_) => loadCourses()),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
}
