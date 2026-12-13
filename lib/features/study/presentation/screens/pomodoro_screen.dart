import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final successColor = isDark ? const Color(0xFFAEC493) : AppColors.success;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final seconds = _finished
        ? 0
        : (_timer.remaining.inMilliseconds / 1000).ceil();
    final time =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    final locked = _pending != null;
    final isFocusMode = _timer.mode == PomodoroMode.focus;
    final ringColor = isFocusMode ? primary : successColor;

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
        backgroundColor: canvas,
        appBar: AppBar(
          backgroundColor: canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Pomodoro',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: textPrimary,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (widget.goalTitle case final title?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: softFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.flag_outlined,
                          size: 14,
                          color: primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Mode Segmented Control
            _PomodoroModeSegmentedBar(
              currentMode: _timer.mode,
              labels: _labels,
              enabled: !_timer.active && !locked,
              trackColor: softFill,
              activeColor: surface,
              borderColor: borderColor,
              activeText: textPrimary,
              inactiveText: secondaryText,
              isDark: isDark,
              onSelect: (mode) => setState(() {
                _timer.select(mode);
                _finished = false;
              }),
            ),

            const SizedBox(height: 18),

            // Timer Hero Card
            Container(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
              decoration: BoxDecoration(
                color: warmFill,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: SizedBox.square(
                      dimension: 220,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                            value: seconds / _timer.mode.duration.inSeconds,
                            strokeWidth: 9,
                            strokeCap: StrokeCap.round,
                            color: ringColor,
                            backgroundColor: surface.withValues(
                              alpha: isDark ? 0.5 : 0.75,
                            ),
                          ),
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  time,
                                  style: TextStyle(
                                    fontSize: 44,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.0,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _timer.running
                                      ? 'Đang chạy'
                                      : _timer.active
                                      ? 'Đang tạm dừng'
                                      : 'Sẵn sàng',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: primaryOnFill,
                      minimumSize: const Size.fromHeight(48),
                      shape: const StadiumBorder(),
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
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (_timer.active) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => _act(_timer.finish),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textPrimary,
                        backgroundColor: surface,
                        side: BorderSide(color: borderColor),
                        minimumSize: const Size.fromHeight(44),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Kết thúc',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Session Settings Header
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'Cài đặt phiên',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
            ),

            // Session Settings Card
            Material(
              color: surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: borderColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    secondary: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: softFill,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.water_drop_outlined,
                        size: 19,
                        color: primary,
                      ),
                    ),
                    title: Text(
                      'Tiếng mưa',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    value: _rain,
                    activeThumbColor: primary,
                    onChanged: (value) {
                      setState(() => _rain = value);
                      _syncEffects();
                    },
                  ),
                  if (_android) ...[
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 62,
                      endIndent: 14,
                      color: dividerColor,
                    ),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      secondary: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: softFill,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.do_not_disturb_on_outlined,
                          size: 19,
                          color: primary,
                        ),
                      ),
                      title: Text(
                        'Không làm phiền',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        _hasAccess
                            ? 'Hạn chế thông báo khi tập trung'
                            : 'Cần cấp quyền Không làm phiền trong cài đặt Android',
                        style: TextStyle(
                          fontSize: 12,
                          color: secondaryText,
                        ),
                      ),
                      value: _quiet && _hasAccess,
                      activeThumbColor: primary,
                      onChanged: !_hasAccess
                          ? null
                          : (value) {
                              setState(() => _quiet = value);
                              _syncEffects();
                            },
                    ),
                    if (!_hasAccess)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                        child: TextButton(
                          onPressed: _openPolicySettings,
                          style: TextButton.styleFrom(
                            foregroundColor: primary,
                          ),
                          child: const Text(
                            'Mở cài đặt Không làm phiền',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),

            if (_saving) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  color: primary,
                  backgroundColor: softFill,
                ),
              ),
            ],

            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(
                    alpha: isDark ? 0.2 : 0.1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ),
            ],

            if (locked && !_saving) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: _save,
                  style: TextButton.styleFrom(foregroundColor: primary),
                  child: const Text(
                    'Thử lưu lại',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PomodoroModeSegmentedBar extends StatelessWidget {
  final PomodoroMode currentMode;
  final Map<PomodoroMode, String> labels;
  final bool enabled;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<PomodoroMode> onSelect;

  const _PomodoroModeSegmentedBar({
    required this.currentMode,
    required this.labels,
    required this.enabled,
    required this.trackColor,
    required this.activeColor,
    required this.borderColor,
    required this.activeText,
    required this.inactiveText,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.65,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: trackColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderColor, width: 0.8),
        ),
        child: Row(
          children: PomodoroMode.values.map((mode) {
            final active = currentMode == mode;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: enabled ? () => onSelect(mode) : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? activeColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: isDark ? 0.28 : 0.07),
                              blurRadius: 6,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[mode]!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      color: active ? activeText : inactiveText,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}