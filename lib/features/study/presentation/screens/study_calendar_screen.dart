import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart' show Either, Left, Unit;
import 'package:intl/intl.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/local_schedule_reminder_notifications.dart';
import '../../domain/schedule_event.dart';
import '../../domain/schedule_reminders.dart';
import '../providers/study_schedule_providers.dart';
import '../widgets/schedule_event_appearance.dart';
import 'study_event_detail_screen.dart';

final scheduleRemindersProvider = Provider<ScheduleReminders>(
  (_) => ScheduleReminders(LocalScheduleReminderNotifications()),
);

final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
final _timeFormat = DateFormat('HH:mm');
final _dateFormat = DateFormat('dd/MM/yyyy');
final _monthFormat = DateFormat('MM/yyyy');
const _weekdays = [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ nhật',
];
const _shortWeekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

enum _CalendarView {
  day('Ngày'),
  week('Tuần'),
  month('Tháng');

  const _CalendarView(this.label);

  final String label;
}

class StudyCalendarScreen extends ConsumerStatefulWidget {
  const StudyCalendarScreen({super.key});

  @override
  ConsumerState<StudyCalendarScreen> createState() =>
      _StudyCalendarScreenState();
}

class _StudyCalendarScreenState extends ConsumerState<StudyCalendarScreen> {
  late final AppLifecycleListener _lifecycle;
  DateTime _selectedDay = DateUtils.dateOnly(DateTime.now());
  _CalendarView _view = _CalendarView.day;

  @override
  void initState() {
    super.initState();
    final user = authControllerProvider.select((state) => state.user?.id);
    ref.listenManual(
      user,
      (_, userId) => _refreshReminders(userId),
      fireImmediately: true,
    );
    _lifecycle = AppLifecycleListener(
      onResume: () => _refreshReminders(ref.read(user)),
    );
  }

  void _refreshReminders(String? userId) {
    if (userId == null) return;
    final repository = ref.read(scheduleRepositoryProvider);
    unawaited(
      ref.read(scheduleRemindersProvider).refreshSeries(() async {
        if (!mounted || ref.read(authControllerProvider).user?.id != userId) {
          return [];
        }
        final result = await repository.list(userId);
        if (!mounted || ref.read(authControllerProvider).user?.id != userId) {
          return [];
        }
        return result.match((_) => [], (events) => events);
      }),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  DateTime get _weekStart => DateUtils.addDaysToDate(
    _selectedDay,
    DateTime.monday - _selectedDay.weekday,
  );

  String get _periodLabel => switch (_view) {
    _CalendarView.day => _dateFormat.format(_selectedDay),
    _CalendarView.week =>
      '${_dateFormat.format(_weekStart)} – ${_dateFormat.format(DateUtils.addDaysToDate(_weekStart, 6))}',
    _CalendarView.month => _monthFormat.format(_selectedDay),
  };

  void _movePeriod(int offset) {
    setState(() {
      if (_view == _CalendarView.month) {
        final month = DateUtils.addMonthsToMonthDate(_selectedDay, offset);
        final lastDay = DateUtils.getDaysInMonth(month.year, month.month);
        _selectedDay = DateTime(
          month.year,
          month.month,
          _selectedDay.day.clamp(1, lastDay),
        );
        return;
      }
      final step = _view == _CalendarView.week ? DateTime.daysPerWeek : 1;
      _selectedDay = DateUtils.addDaysToDate(_selectedDay, offset * step);
    });
  }

  Future<ScheduleEvent?> _editEvent(
    BuildContext context,
    String userId,
    ScheduleEvent event,
  ) async {
    final updateEvent = UpdateScheduleEvent(
      ref.read(scheduleRepositoryProvider),
    );
    final saved = await Navigator.of(context).push<ScheduleEvent>(
      MaterialPageRoute(
        builder: (_) => _EventForm(
          initialEvent: event,
          reminders: ref.read(scheduleRemindersProvider),
          onSave: (title, start, end, repeat, reminder, metadata) async {
            if (ref.read(authControllerProvider).user?.id != userId) {
              return const Left(
                AuthFailure(
                  'Phiên đăng nhập đã thay đổi. Vui lòng mở lại lịch.',
                ),
              );
            }
            return updateEvent(
              userId: userId,
              eventId: event.id,
              title: title,
              start: start,
              end: end,
              repeat: repeat,
              reminder: reminder,
              metadata: metadata,
            );
          },
        ),
      ),
    );
    if (context.mounted && saved != null) {
      ref.invalidate(scheduleEventsProvider(userId));
    }
    return saved;
  }

  Future<Either<Failure, Unit>> _deleteEvent(
    BuildContext context,
    String userId,
    String eventId,
  ) async {
    if (ref.read(authControllerProvider).user?.id != userId) {
      return const Left(
        AuthFailure('Phiên đăng nhập đã thay đổi. Vui lòng mở lại lịch.'),
      );
    }
    final reminders = ref.read(scheduleRemindersProvider);
    final result = await ref
        .read(scheduleRepositoryProvider)
        .delete(userId: userId, eventId: eventId);
    if (result.isRight()) {
      final warning = await reminders.afterDelete(eventId);
      if (context.mounted) {
        ref.invalidate(scheduleEventsProvider(userId));
        if (warning != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(warning)));
        }
      }
    }
    return result;
  }

  List<ScheduleOccurrence> _occurrencesForDay(
    List<ScheduleEvent> events,
    DateTime day,
  ) =>
      scheduleOccurrencesOn(events, day).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  Widget _eventTile(
    BuildContext context,
    String userId,
    ScheduleOccurrence occurrence,
  ) {
    final event = occurrence.event;
    final end = occurrence.end;
    final start = occurrence.start;
    final range = end == null
        ? _timeFormat.format(start)
        : DateUtils.isSameDay(start, end)
        ? '${_timeFormat.format(start)} – ${_timeFormat.format(end)}'
        : '${_dateTimeFormat.format(start)} – ${_dateTimeFormat.format(end)}';
    final accent =
        scheduleEventColor(event.metadata.colorHex) ??
        Theme.of(context).colorScheme.primary;
    return PaperCard(
      key: ValueKey((event.id, occurrence.dayOffset)),
      padding: EdgeInsets.zero,
      child: ListTile(
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (detailContext) => StudyEventDetailScreen(
              event: event,
              occurrenceDayOffset: occurrence.dayOffset,
              onEdit: (current) => _editEvent(detailContext, userId, current),
              onDelete: (eventId) =>
                  _deleteEvent(detailContext, userId, eventId),
            ),
          ),
        ),
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: .13),
          child: Icon(
            scheduleEventIcon(event.metadata.iconName),
            color: accent,
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        title: Text(
          event.title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          range,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  Widget _weekView(String userId, List<ScheduleEvent> events) {
    final monday = _weekStart;
    return ListView.builder(
      key: ValueKey(monday),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: DateTime.daysPerWeek,
      itemBuilder: (context, index) {
        final day = DateUtils.addDaysToDate(monday, index);
        final dayEvents = _occurrencesForDay(events, day);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${_weekdays[index]}, ${_dateFormat.format(day)}',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (dayEvents.isEmpty) const Text('Không có sự kiện'),
              for (final occurrence in dayEvents)
                Padding(
                  key: ValueKey((occurrence.event.id, occurrence.dayOffset)),
                  padding: const EdgeInsets.only(top: 8),
                  child: _eventTile(context, userId, occurrence),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _monthView(List<ScheduleEvent> events) {
    final first = DateTime(_selectedDay.year, _selectedDay.month);
    final offset = first.weekday - DateTime.monday;
    final dayCount = DateUtils.getDaysInMonth(first.year, first.month);
    final colors = Theme.of(context).colorScheme;

    return GridView.builder(
      key: ValueKey(first),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: DateTime.daysPerWeek,
        mainAxisExtent: 48,
      ),
      itemCount: DateTime.daysPerWeek + offset + dayCount,
      itemBuilder: (context, index) {
        if (index < DateTime.daysPerWeek) {
          return Center(
            child: Text(
              _shortWeekdays[index],
              semanticsLabel: _weekdays[index],
            ),
          );
        }
        final number = index - DateTime.daysPerWeek - offset + 1;
        if (number < 1) return const SizedBox.shrink();

        final day = DateTime(first.year, first.month, number);
        final selected = DateUtils.isSameDay(day, _selectedDay);
        final hasEvents = events.any((event) => event.occursOn(day));
        return Semantics(
          button: true,
          selected: selected,
          label:
              'Ngày ${_dateFormat.format(day)}${hasEvents ? ', có sự kiện' : ''}',
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              _selectedDay = day;
              _view = _CalendarView.day;
            }),
            child: Container(
              decoration: BoxDecoration(
                color: selected
                    ? colors.primary
                    : hasEvents
                    ? colors.primary.withValues(alpha: .09)
                    : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ExcludeSemantics(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$number',
                      style: TextStyle(
                        fontWeight: selected || hasEvents
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: selected ? colors.onPrimary : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (hasEvents)
                      Icon(
                        Icons.circle,
                        size: 6,
                        color: selected ? colors.onPrimary : colors.primary,
                      )
                    else
                      const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    if (userId == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBgMain
            : AppColors.bgSoft,
        appBar: AppBar(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkBgMain
              : AppColors.bgSoft,
          centerTitle: true,
          title: const Text('Lịch học & Thời khóa biểu'),
        ),
        body: const Center(child: Text('Vui lòng đăng nhập để xem lịch học.')),
      );
    }

    final provider = scheduleEventsProvider(userId);
    final periodLabel = _periodLabel;
    Widget loadError(String message) => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Thử lại'),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkBgMain
          : AppColors.bgSoft,
      appBar: AppBar(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBgMain
            : AppColors.bgSoft,
        centerTitle: true,
        title: const Text('Lịch học & Thời khóa biểu'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: PaperCard(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Column(
                children: [
                  SegmentedButton<_CalendarView>(
                    expandedInsets: EdgeInsets.zero,
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: Theme.of(
                        context,
                      ).colorScheme.primary,
                      selectedForegroundColor: Theme.of(
                        context,
                      ).colorScheme.onPrimary,
                      textStyle: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    segments: [
                      for (final view in _CalendarView.values)
                        ButtonSegment(value: view, label: Text(view.label)),
                    ],
                    selected: {_view},
                    onSelectionChanged: (selection) =>
                        setState(() => _view = selection.single),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    periodLabel,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    semanticsLabel: '${_view.label} $periodLabel',
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () => _movePeriod(-1),
                        label: Text('${_view.label} trước'),
                      ),
                      TextButton.icon(
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () => _movePeriod(1),
                        label: Text('${_view.label} sau'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ref
                .watch(provider)
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => loadError('Không thể tải lịch học.'),
                  data: (result) => result.match(
                    (failure) => loadError(failure.message),
                    (events) {
                      if (_view == _CalendarView.week) {
                        return _weekView(userId, events);
                      }
                      if (_view == _CalendarView.month) {
                        return _monthView(events);
                      }
                      final dayEvents = _occurrencesForDay(
                        events,
                        _selectedDay,
                      );
                      if (dayEvents.isEmpty) {
                        return const Center(
                          child: Text('Không có sự kiện trong ngày này.'),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: dayEvents.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) =>
                            _eventTile(context, userId, dayEvents[index]),
                      );
                    },
                  ),
                ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        onPressed: () async {
          final addEvent = AddScheduleEvent(
            ref.read(scheduleRepositoryProvider),
          );
          final saved = await Navigator.of(context).push<ScheduleEvent>(
            MaterialPageRoute(
              builder: (_) => _EventForm(
                initialDay: _selectedDay,
                reminders: ref.read(scheduleRemindersProvider),
                onSave: (title, start, end, repeat, reminder, metadata) =>
                    addEvent(
                      userId: userId,
                      title: title,
                      start: start,
                      end: end,
                      repeat: repeat,
                      reminder: reminder,
                      metadata: metadata,
                    ),
              ),
            ),
          );
          if (context.mounted && saved != null) ref.invalidate(provider);
        },
        icon: const Icon(Icons.add),
        label: const Text('Thêm sự kiện'),
      ),
    );
  }
}

class _EventForm extends StatefulWidget {
  const _EventForm({
    required this.onSave,
    required this.reminders,
    this.initialEvent,
    this.initialDay,
  });

  final ScheduleEvent? initialEvent;
  final DateTime? initialDay;
  final ScheduleReminders reminders;
  final Future<Either<Failure, ScheduleEvent>> Function(
    String title,
    DateTime start,
    DateTime end,
    ScheduleRepeat repeat,
    ScheduleReminder reminder,
    ScheduleEventMetadata metadata,
  )
  onSave;

  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  late DateTime _start;
  DateTime? _end;
  ScheduleRepeat _repeat = ScheduleRepeat.none;
  ScheduleReminder _reminder = ScheduleReminder.off;
  String _iconName = const ScheduleEventMetadata().iconName;
  String _colorHex = const ScheduleEventMetadata().colorHex;
  bool _showSchedule = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initialEvent = widget.initialEvent;
    if (initialEvent != null) {
      _title.text = initialEvent.title;
      _start = initialEvent.start.toLocal();
      _end = initialEvent.end?.toLocal();
      _repeat = initialEvent.repeat;
      _reminder = initialEvent.reminder;
      _notes.text = initialEvent.metadata.notes;
      _iconName = initialEvent.metadata.iconName;
      _colorHex = initialEvent.metadata.colorHex;
      return;
    }
    final now = DateTime.now();
    final day = widget.initialDay ?? now;
    _start = DateTime(day.year, day.month, day.day, now.hour, now.minute);
    _end = _start.add(const Duration(hours: 1));
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime current) async {
    final day = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (!mounted || day == null) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null) return null;
    return DateTime(day.year, day.month, day.day, time.hour, time.minute);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final end = _end;
    if (end == null) {
      setState(() => _error = 'Vui lòng chọn giờ kết thúc.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await widget.onSave(
      _title.text,
      _start,
      end,
      _repeat,
      _reminder,
      ScheduleEventMetadata(
        notes: _notes.text,
        colorHex: _colorHex,
        iconName: _iconName,
      ),
    );
    if (!mounted) return;
    await result.match(
      (failure) async => setState(() {
        _saving = false;
        _error = failure.message;
      }),
      (saved) async {
        final warning = await widget.reminders.afterSave(
          saved,
          previous: widget.initialEvent,
        );
        if (!mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop(saved);
        if (warning != null) {
          messenger.showSnackBar(SnackBar(content: Text(warning)));
        }
      },
    );
  }

  void _nextStep() {
    FocusScope.of(context).unfocus();
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Vui lòng nhập tiêu đề.');
      return;
    }
    setState(() {
      _error = null;
      _showSchedule = true;
    });
  }

  void _previousStep() {
    setState(() {
      _error = null;
      _showSchedule = false;
    });
  }

  List<Widget> _metadataFields() {
    final icons = {
      ...scheduleEventIcons,
      if (!scheduleEventIcons.containsKey(_iconName))
        _iconName: (
          label: 'Biểu tượng hiện tại',
          icon: scheduleEventIcon(_iconName),
        ),
    };
    final colors = {
      ...scheduleEventColors,
      if (!scheduleEventColors.containsKey(_colorHex))
        _colorHex: 'Màu hiện tại',
    };
    return [
      TextField(
        key: const ValueKey('schedule-event-title'),
        controller: _title,
        enabled: !_saving,
        decoration: const InputDecoration(labelText: 'Tiêu đề'),
        textCapitalization: TextCapitalization.sentences,
      ),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey('schedule-event-notes'),
        controller: _notes,
        enabled: !_saving,
        decoration: const InputDecoration(labelText: 'Ghi chú'),
        textCapitalization: TextCapitalization.sentences,
        minLines: 2,
        maxLines: 4,
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: _iconName,
        decoration: const InputDecoration(labelText: 'Biểu tượng'),
        items: [
          for (final icon in icons.entries)
            DropdownMenuItem(
              value: icon.key,
              child: _appearanceOption(Icon(icon.value.icon), icon.value.label),
            ),
        ],
        onChanged: _saving
            ? null
            : (value) {
                if (value != null) setState(() => _iconName = value);
              },
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        initialValue: _colorHex,
        decoration: const InputDecoration(labelText: 'Màu sắc'),
        items: [
          for (final color in colors.entries)
            DropdownMenuItem(
              value: color.key,
              child: _appearanceOption(
                Icon(
                  Icons.circle,
                  size: 18,
                  color: scheduleEventColor(color.key),
                ),
                color.value,
              ),
            ),
        ],
        onChanged: _saving
            ? null
            : (value) {
                if (value != null) setState(() => _colorHex = value);
              },
      ),
    ];
  }

  Widget _appearanceOption(Widget icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [icon, const SizedBox(width: 8), Text(label)],
  );

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final end = _end;
    final isAdding = widget.initialEvent == null;
    return PopScope(
      canPop: !_saving && !_showSchedule,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _showSchedule && !_saving) _previousStep();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBgMain
            : AppColors.bgSoft,
        appBar: AppBar(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkBgMain
              : AppColors.bgSoft,
          centerTitle: true,
          title: Text(
            widget.initialEvent == null ? 'Thêm sự kiện' : 'Sửa sự kiện',
          ),
        ),
        body: ListView(
          key: ValueKey(_showSchedule),
          padding: const EdgeInsets.all(16),
          children: [
            if (isAdding) ...[
              Text(
                _showSchedule
                    ? 'Bước 2/2 · Ngày giờ và lời nhắc'
                    : 'Bước 1/2 · Thông tin sự kiện',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
            ],
            if (!_showSchedule)
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _metadataFields(),
                ),
              ),
            if (!isAdding || _showSchedule) ...[
              const SizedBox(height: 12),
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<ScheduleRepeat>(
                      isExpanded: true,
                      initialValue: _repeat,
                      decoration: const InputDecoration(labelText: 'Lặp lại'),
                      items: [
                        for (final repeat in ScheduleRepeat.values)
                          DropdownMenuItem(
                            value: repeat,
                            child: Text(repeat.label),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (repeat) {
                              if (repeat != null) {
                                setState(() => _repeat = repeat);
                              }
                            },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<ScheduleReminder>(
                      isExpanded: true,
                      initialValue: _reminder,
                      decoration: const InputDecoration(
                        labelText: 'Nhắc trước',
                      ),
                      items: [
                        for (final reminder in ScheduleReminder.values)
                          DropdownMenuItem(
                            value: reminder,
                            child: Text(reminder.label),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (reminder) {
                              if (reminder != null) {
                                setState(() => _reminder = reminder);
                              }
                            },
                    ),
                    if ((widget.initialEvent?.repeat ?? ScheduleRepeat.none) !=
                        ScheduleRepeat.none)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          'Thay đổi áp dụng cho cả chuỗi. Form hiển thị ngày giờ của sự kiện gốc.',
                        ),
                      ),
                    ListTile(
                      title: const Text('Bắt đầu'),
                      subtitle: Text(_dateTimeFormat.format(_start)),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: _saving
                          ? null
                          : () async {
                              final value = await _pickDateTime(_start);
                              if (mounted && value != null) {
                                setState(() => _start = value);
                              }
                            },
                    ),
                    ListTile(
                      title: const Text('Kết thúc'),
                      subtitle: Text(
                        end == null ? 'Chưa có' : _dateTimeFormat.format(end),
                      ),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: _saving
                          ? null
                          : () async {
                              final value = await _pickDateTime(
                                end ?? _start.add(const Duration(hours: 1)),
                              );
                              if (mounted && value != null) {
                                setState(() => _end = value);
                              }
                            },
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              Row(
                children: [
                  if (_showSchedule) ...[
                    TextButton(
                      onPressed: _saving ? null : _previousStep,
                      child: const Text('Quay lại'),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: isAdding && !_showSchedule
                        ? FilledButton(
                            onPressed: _nextStep,
                            child: const Text('Tiếp tục'),
                          )
                        : FilledButton(
                            onPressed: _saving ? null : _save,
                            child: Text(_saving ? 'Đang lưu…' : 'Lưu sự kiện'),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
