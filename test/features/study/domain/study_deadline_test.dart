import 'package:capgo/features/study/domain/study_deadline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Tuần địa phương gồm Chủ nhật và kết thúc trước 00:00 thứ Hai', () {
    final monday = DateTime(2026, 12, 7);
    final sundayNight = DateTime(2026, 12, 13, 23, 59, 59, 999, 999);
    final nextMonday = DateTime(2026, 12, 14);
    final week = DeadlineWeek.containing(sundayNight);
    expect(week.start, monday);
    expect(week.contains(monday), isTrue);
    expect(week.contains(sundayNight.toUtc()), isTrue);
    expect(week.contains(nextMonday.toUtc()), isFalse);
    expect(week.shift(1).contains(nextMonday), isTrue);
    expect(week.shift(1).shift(-1).start, monday);
  });

  test('Trạng thái đã nộp được giữ sau hạn và trạng thái lưu không đổi', () {
    final due = DateTime(2026, 12, 13, 23, 59);
    final late = due.add(const Duration(microseconds: 1));
    final submitted = _deadline('Lab 1', due, DeadlineStatus.submitted);
    final inProgress = _deadline('Lab 2', due, DeadlineStatus.inProgress);
    final todo = _deadline('Lab 3', due, DeadlineStatus.todo);

    expect(submitted.statusAt(late), DeadlineStatus.submitted);
    expect(inProgress.statusAt(due), DeadlineStatus.inProgress);
    expect(inProgress.statusAt(late), DeadlineStatus.overdue);
    expect(todo.statusAt(late), DeadlineStatus.overdue);
    expect(inProgress.status, DeadlineStatus.inProgress);
    expect(todo.status, DeadlineStatus.todo);
  });

  test('Tìm theo tên kết hợp lọc trạng thái hiển thị và sắp theo hạn', () {
    final now = DateTime(2026, 12, 11);
    final early = _deadline(
      'ĐỒ ÁN 1',
      DateTime(2026, 12, 9),
      DeadlineStatus.todo,
    );
    final later = _deadline(
      'Đồ án 2',
      DateTime(2026, 12, 10),
      DeadlineStatus.inProgress,
    );
    final submitted = _deadline(
      'Đồ án 3',
      early.dueAt,
      DeadlineStatus.submitted,
    );
    final unrelated = _deadline('Lab', early.dueAt, DeadlineStatus.todo);
    expect(
      filterDeadlines(
        [later, submitted, unrelated, early],
        now: now,
        query: '  đồ ÁN ',
        status: DeadlineStatus.overdue,
      ),
      [early, later],
    );
  });
}

StudyDeadline _deadline(String title, DateTime dueAt, DeadlineStatus status) =>
    StudyDeadline(
      id: title,
      title: title,
      courseName: 'Lập trình',
      dueAt: dueAt,
      status: status,
    );
