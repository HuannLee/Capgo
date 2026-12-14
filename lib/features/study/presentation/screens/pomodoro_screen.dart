import '../widgets/study_ui.dart';
import '../widgets/practice_widgets.dart';
import '../providers/practice_providers.dart';
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/pomodoro.dart';
import '../providers/self_study_providers.dart';

class PomodoroScreen extends ConsumerStatefulWidget {
  const PomodoroScreen({
    super.key,
    required this.userId,
    this.clock,
    this.goalTitle,
    this.courseId,
    this.taskId,
  });
  final String userId;
  final DateTime Function()? clock;
  final String? goalTitle, courseId, taskId;

  @override
  ConsumerState<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends ConsumerState<PomodoroScreen>
    with WidgetsBindingObserver {
  late String? _course = widget.courseId;
  static const _policy = MethodChannel('capgo/pomodoro_policy');
  static const _labels = {
    PomodoroMode.focus: 'Tập trung',
    PomodoroMode.shortBreak: 'Nghỉ ngắn',
    PomodoroMode.longBreak: 'Nghỉ dài',
  };
  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  late final _timer = PomodoroTimer(clock: widget.clock);
  Timer? _ticker;
  AudioPlayer? _player;
  Future<void> _audioOperation = Future.value();
  bool _audioWanted = false;
  bool _rain = false;
  bool _hasAccess = false;
  bool _quiet = false;
  bool _quietApplied = false;
  bool _finished = false;
  bool _saving = false;
  FocusSession? _pending;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_android) unawaited(_checkAccess());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tick();
      if (_android) unawaited(_checkAccess());
    }
  }

  Future<void> _checkAccess() async {
    try {
      final hasAccess = await _policy.invokeMethod<bool>('hasAccess') ?? false;
      if (!mounted) return;
      setState(() => _hasAccess = hasAccess);
      _syncEffects(reconcileQuiet: hasAccess);
    } on PlatformException {
      if (mounted) setState(() => _hasAccess = false);
    } on MissingPluginException {
      if (mounted) setState(() => _hasAccess = false);
    }
  }

  Future<void> _changeQuiet(bool value) async {
    try {
      await _policy.invokeMethod<void>('setQuiet', value);
    } on PlatformException {
      if (mounted) {
        setState(() => _error = 'Không thể cập nhật chế độ Không làm phiền.');
      }
    } on MissingPluginException {
      // The timer remains usable without Android notification policy access.
    }
  }

  void _syncEffects({bool reconcileQuiet = false}) {
    final focus = _timer.running && _timer.mode == PomodoroMode.focus;
    final quiet = focus && _quiet && _hasAccess;
    if (quiet != _quietApplied || reconcileQuiet) {
      _quietApplied = quiet;
      unawaited(_changeQuiet(quiet));
    }
    final play = focus && _rain;
    if (play == _audioWanted) return;
    _audioWanted = play;
    _audioOperation = _audioOperation.then((_) async {
      try {
        if (play) {
          final player = _player ??= AudioPlayer();
          await player.setReleaseMode(ReleaseMode.loop);
          await player.play(AssetSource('audio/rain.wav'), volume: .55);
        } else {
          await _player?.stop();
        }
      } catch (_) {
        if (mounted && play) {
          setState(() {
            _rain = false;
            _error = 'Không phát được tiếng mưa.';
          });
          _syncEffects();
        }
      }
    });
  }

  void _tick() {
    if (!_timer.running) return;
    final session = _timer.reconcile();
    setState(() => _finished = !_timer.active);
    if (!_timer.running) _updateTicker();
    _syncEffects();
    _record(session);
  }

  void _updateTicker() {
    _ticker?.cancel();
    _ticker = _timer.running
        ? Timer.periodic(const Duration(milliseconds: 250), (_) => _tick())
        : null;
  }

  void _act(FocusSession? Function() action) {
    final session = action();
    setState(() {
      _finished = !_timer.active;
      _error = null;
    });
    _updateTicker();
    _syncEffects();
    _record(session);
  }

  void _record(FocusSession? session) {
    if (session == null) return;
    _pending = FocusSession(
      session.id,
      session.intervals,
      courseId: _course,
      courseName: ref
          .read(courseChoicesProvider(widget.userId))
          .valueOrNull?[_course],
      taskId: widget.taskId,
      taskTitle: widget.goalTitle,
      completed: session.completed,
    );
    unawaited(_save());
  }

  Future<void> _save() async {
    final session = _pending;
    if (session == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(selfStudyRepositoryProvider)
          .saveSession(widget.userId, session);
      if (!mounted) return;
      _pending = null;
      ref.invalidate(focusSessionsProvider(widget.userId));
    } catch (_) {
      if (mounted) _error = 'Không lưu được phiên tập trung.';
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openPolicySettings() async {
    try {
      await _policy.invokeMethod<void>('openSettings');
    } on PlatformException {
      if (mounted) {
        setState(() => _error = 'Không mở được cài đặt Không làm phiền.');
      }
    } on MissingPluginException {
      if (mounted) {
        setState(() => _error = 'Thiết bị không hỗ trợ cài đặt này.');
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    if (_quietApplied) unawaited(_changeQuiet(false));
    unawaited(_audioOperation.then((_) => _player?.dispose()));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _finished
        ? 0
        : (_timer.remaining.inMilliseconds / 1000).ceil();
    final time =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    final locked = _pending != null;
    final isFocusMode = _timer.mode == PomodoroMode.focus;
    final today = (widget.clock ?? DateTime.now)();
    final completed = ref
        .watch(focusSessionsProvider(widget.userId))
        .valueOrNull
        ?.where(
          (s) =>
              s.completed == true &&
              s.intervals.isNotEmpty &&
              DateUtils.isSameDay(s.intervals.last.end.toLocal(), today),
        )
        .length;
    final progress = (1 - seconds / _timer.mode.duration.inSeconds).clamp(
      0.0,
      1.0,
    );
    final active = _timer.active;
    return PopScope(
      canPop: !_timer.active && !_saving,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _timer.active) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Kết thúc phiên trước khi rời Pomodoro.'),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: context.page,
        appBar: context.studyBar('Phiên tập trung'),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              IgnorePointer(
                ignoring: active || locked,
                child: AcademicTabs(
                  _labels.values.toList(),
                  _timer.mode.index,
                  (i) => setState(() {
                    _timer.select(PomodoroMode.values[i]);
                    _finished = false;
                  }),
                ),
              ),
              SizedBox(
                height: MediaQuery.sizeOf(context).height < 650 ? 8 : 20,
              ),
              Center(
                child: TextButton(
                  onPressed: active || locked
                      ? null
                      : () => showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          builder: (sheet) => SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: CoursePicker(widget.userId, _course, (v) {
                                setState(() => _course = v);
                                Navigator.pop(sheet);
                              }),
                            ),
                          ),
                        ),
                  child: Text(
                    (ref
                                .watch(courseChoicesProvider(widget.userId))
                                .valueOrNull?[_course] ??
                            (_course == null ? 'Chọn môn học' : 'Môn đã lưu'))
                        .toUpperCase(),
                    textAlign: TextAlign.center,
                    style: strong.copyWith(color: context.coffee, fontSize: 12),
                  ),
                ),
              ),
              Text(
                isFocusMode
                    ? widget.goalTitle ?? 'Phiên tự học'
                    : 'Nghỉ ${_timer.mode.minutes} phút',
                style: heading.copyWith(fontSize: 24),
                textAlign: TextAlign.center,
              ),
              SizedBox(
                height: MediaQuery.sizeOf(context).height < 650 ? 8 : 26,
              ),
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: (MediaQuery.sizeOf(context).height * 0.43 - 68)
                        .clamp(156.0, 256.0),
                  ),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(end: progress),
                              duration: Duration(
                                milliseconds: _timer.running ? 650 : 0,
                              ),
                              builder: (_, v, _) => CircularProgressIndicator(
                                value: v,
                                strokeCap: StrokeCap.round,
                                strokeWidth: 12,
                                color: isFocusMode
                                    ? context.olive
                                    : context.coffee,
                                backgroundColor: context.line,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              children: [
                                Text(
                                  time,
                                  style: heading.copyWith(
                                    fontSize: 56,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Text(
                                  _finished
                                      ? 'Đã kết thúc'
                                      : active && !_timer.running
                                      ? 'Đang tạm dừng'
                                      : isFocusMode && completed != null
                                      ? 'Phiên ${completed + 1}'
                                      : _timer.running
                                      ? 'Đang chạy'
                                      : 'Sẵn sàng',
                                  style: TextStyle(color: context.muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: MediaQuery.sizeOf(context).height < 650 ? 8 : 36,
              ),
              Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: FilledButton(
                      style: context.mainStyle,
                      onPressed: locked
                          ? null
                          : () => _act(() {
                              if (_timer.running) return _timer.pause();
                              if (_timer.active) {
                                _timer.resume();
                              } else {
                                _timer.start();
                              }
                              return null;
                            }),
                      child: Text(
                        _timer.running
                            ? 'Tạm dừng'
                            : _timer.active
                            ? 'Tiếp tục'
                            : 'Bắt đầu',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  if (active)
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: context.paper,
                          foregroundColor: context.coffee,
                          side: BorderSide(color: context.line),
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _act(_timer.finish),
                        child: const Text('Kết thúc'),
                      ),
                    ),
                ],
              ),
              SizedBox(
                height: MediaQuery.sizeOf(context).height < 650 ? 8 : 20,
              ),
              StudyBox(
                Column(
                  children: [
                    SwitchListTile(
                      inactiveThumbColor: context.paper,
                      inactiveTrackColor: context.line,
                      trackOutlineColor: const WidgetStatePropertyAll(
                        Colors.transparent,
                      ),
                      activeThumbColor: context.paper,
                      activeTrackColor: context.olive,
                      title: const Text('Âm thanh mưa nhẹ', style: strong),
                      value: _rain,
                      onChanged: (value) {
                        setState(() => _rain = value);
                        _syncEffects();
                      },
                    ),
                    if (_android) ...[
                      SwitchListTile(
                        inactiveThumbColor: context.paper,
                        inactiveTrackColor: context.line,
                        trackOutlineColor: const WidgetStatePropertyAll(
                          Colors.transparent,
                        ),
                        activeThumbColor: context.paper,
                        activeTrackColor: context.olive,
                        title: const Text('Không làm phiền', style: strong),
                        value: _quiet && _hasAccess,
                        onChanged: !_hasAccess
                            ? null
                            : (value) {
                                setState(() => _quiet = value);
                                _syncEffects();
                              },
                      ),
                      if (!_hasAccess)
                        TextButton(
                          onPressed: _openPolicySettings,
                          child: const Text('Mở cài đặt Không làm phiền'),
                        ),
                    ],
                  ],
                ),
                padding: 4,
              ),
              if (_error != null)
                Text(_error!, style: TextStyle(color: context.urgent)),
              if (locked && !_saving)
                TextButton(onPressed: _save, child: const Text('Thử lưu lại')),
            ],
          ),
        ),
      ),
    );
  }
}
