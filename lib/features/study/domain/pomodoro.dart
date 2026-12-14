import 'package:uuid/uuid.dart';

enum PomodoroMode {
  focus(25),
  shortBreak(5),
  longBreak(15);

  const PomodoroMode(this.minutes);
  final int minutes;
  Duration get duration => Duration(minutes: minutes);
}

typedef FocusInterval = ({DateTime start, DateTime end});

class FocusSession {
  const FocusSession(
    this.id,
    this.intervals, {
    this.courseId,
    this.courseName,
    this.taskId,
    this.taskTitle,
    this.completed,
  });
  final String? courseId, courseName, taskId, taskTitle;
  final bool? completed;
  Duration within(DateTime from, DateTime until) {
    var total = Duration.zero;
    for (final interval in intervals) {
      final a = interval.start.isBefore(from) ? from : interval.start;
      final b = interval.end.isAfter(until) ? until : interval.end;
      if (b.isAfter(a)) total += b.difference(a);
    }
    return total;
  }

  final String id;
  final List<FocusInterval> intervals;
}

class PomodoroTimer {
  PomodoroTimer({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final List<FocusInterval> _intervals = [];
  PomodoroMode _mode = PomodoroMode.focus;
  String? _id;
  DateTime? _segmentStart;
  DateTime? _deadline;
  Duration _pausedRemaining = Duration.zero;

  PomodoroMode get mode => _mode;
  bool get active => _id != null;
  bool get running => _deadline != null;

  Duration get remaining {
    if (!active) return mode.duration;
    final deadline = _deadline;
    if (deadline == null) return _pausedRemaining;
    final left = deadline.difference(_clock());
    return left.isNegative ? Duration.zero : left;
  }

  void select(PomodoroMode mode) {
    if (!active) _mode = mode;
  }

  void start() {
    if (active) return;
    _id = const Uuid().v4();
    _pausedRemaining = mode.duration;
    resume();
  }

  void resume() {
    if (!active || running || _pausedRemaining == Duration.zero) return;
    _segmentStart = _clock();
    _deadline = _segmentStart!.add(_pausedRemaining);
  }

  FocusSession? pause() {
    if (!running) return null;
    final now = _clock();
    if (!now.isBefore(_deadline!)) return _finish(_deadline!);
    _pausedRemaining = _deadline!.difference(now);
    _closeSegment(now);
    return null;
  }

  FocusSession? reconcile() {
    final deadline = _deadline;
    return deadline != null && !_clock().isBefore(deadline)
        ? _finish(deadline)
        : null;
  }

  FocusSession? finish() {
    final now = _clock();
    final deadline = _deadline;
    return _finish(deadline != null && now.isAfter(deadline) ? deadline : now);
  }

  FocusSession? _finish(DateTime end) {
    _closeSegment(end);
    final id = _id;
    _id = null;
    final session = id != null && _intervals.isNotEmpty
        ? FocusSession(
            id,
            List.unmodifiable(_intervals),
            completed:
                _intervals.fold<Duration>(
                  Duration.zero,
                  (sum, i) => sum + i.end.difference(i.start),
                ) >=
                mode.duration,
          )
        : null;
    _intervals.clear();
    return session;
  }

  void _closeSegment(DateTime end) {
    final start = _segmentStart;
    if (mode == PomodoroMode.focus && start != null && end.isAfter(start)) {
      _intervals.add((start: start, end: end));
    }
    _segmentStart = null;
    _deadline = null;
  }
}

DateTime studyDay(DateTime time) => DateTime(time.year, time.month, time.day);
DateTime shiftStudyDay(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

class FocusStatistics {
  FocusStatistics(Iterable<FocusSession> sessions) {
    for (final session in sessions) {
      for (final interval in session.intervals) {
        var start = interval.start.toLocal();
        final end = interval.end.toLocal();
        while (start.isBefore(end)) {
          final day = studyDay(start);
          final midnight = shiftStudyDay(day, 1);
          final stop = end.isBefore(midnight) ? end : midnight;
          _daily[day] = on(day) + stop.difference(start);
          start = stop;
        }
      }
    }
  }

  final Map<DateTime, Duration> _daily = {};
  Duration on(DateTime day) => _daily[studyDay(day)] ?? Duration.zero;

  int streak(DateTime now) {
    var day = studyDay(now);
    if (on(day) == Duration.zero) day = shiftStudyDay(day, -1);
    var count = 0;
    while (on(day) > Duration.zero) {
      count++;
      day = shiftStudyDay(day, -1);
    }
    return count;
  }
}
