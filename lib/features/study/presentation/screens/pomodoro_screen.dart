import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/pomodoro.dart';
import '../providers/self_study_providers.dart';

class PomodoroScreen extends ConsumerStatefulWidget {
  const PomodoroScreen({
    super.key,
    required this.userId,
    this.clock,
    this.goalTitle,
  });
  final String userId;
  final DateTime Function()? clock;
  final String? goalTitle;

  @override
  ConsumerState<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends ConsumerState<PomodoroScreen>
    with WidgetsBindingObserver {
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
    _pending = session;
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final background = dark ? AppColors.darkBgMain : AppColors.bgSoft;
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
        backgroundColor: background,
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: background,
          title: const Text('Pomodoro'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            if (widget.goalTitle case final title?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(title, textAlign: TextAlign.center),
              ),
            Center(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: [
                  for (final mode in PomodoroMode.values)
                    ChoiceChip(
                      label: Text(_labels[mode]!),
                      selected: mode == _timer.mode,
                      onSelected: _timer.active || locked
                          ? null
                          : (_) => setState(() {
                              _timer.select(mode);
                              _finished = false;
                            }),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            PaperCard(
              backgroundColor: dark
                  ? AppColors.darkSurfaceElevated
                  : AppColors.bgWarm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: SizedBox.square(
                      dimension: 208,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                            value: seconds / _timer.mode.duration.inSeconds,
                            strokeWidth: 8,
                            backgroundColor: colors.surfaceContainerHighest,
                          ),
                          Center(
                            child: Text(
                              time,
                              style: theme.textTheme.displayMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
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
                        ),
                      ),
                      if (_timer.active) ...[
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: () => _act(_timer.finish),
                          child: const Text('Kết thúc'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PaperCard(
              backgroundColor: dark ? AppColors.darkSurface : AppColors.bgMain,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Cài đặt phiên', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Tiếng mưa'),
                    value: _rain,
                    onChanged: (value) {
                      setState(() => _rain = value);
                      _syncEffects();
                    },
                  ),
                  if (_android) ...[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Không làm phiền'),
                      subtitle: Text(
                        _hasAccess
                            ? 'Hạn chế thông báo khi tập trung'
                            : 'Cần cấp quyền Không làm phiền trong cài đặt Android',
                      ),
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
            ),
            if (_saving) const LinearProgressIndicator(),
            if (_error case final error?)
              Text(error, textAlign: TextAlign.center),
            if (locked && !_saving)
              TextButton(onPressed: _save, child: const Text('Thử lưu lại')),
          ],
        ),
      ),
    );
  }
}
