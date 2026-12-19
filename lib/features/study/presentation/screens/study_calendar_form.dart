part of 'study_calendar_screen.dart';

class _EventForm extends StatefulWidget {
  const _EventForm({
    required this.onSave,
    required this.reminders,
    this.initialEvent,
    this.initialDay,
    this.now = DateTime.now,
  });

  final ScheduleEvent? initialEvent;
  final DateTime? initialDay;
  final DateTime Function() now;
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
    final now = widget.now();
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
        if (widget.initialEvent == null) {
          setState(() => _showSchedule = false);
          await scheduleDialog(
            context,
            title: 'Thêm sự kiện thành công!',
            message:
                '${saved.title} đã được thêm vào lịch.\nBạn có thể xem lại ở Lịch ngày.',
          );
          if (!mounted) return;
        }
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

  late DateTime _month = DateUtils.dateOnly(_start);
  bool _dateOpen = true, _timeOpen = true;

  void _change(DateTime value) {
    setState(() {
      if (widget.initialEvent == null && _end != null) {
        _end = value.add(_end!.difference(_start));
      }
      _start = value;
      _month = DateTime(value.year, value.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initialEvent != null;
    return PopScope(
      canPop: !_saving && !_showSchedule,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_saving && _showSchedule) {
          _previousStep();
        }
      },
      child: SchedulePage(
        title: editing ? 'Chỉnh sửa sự kiện' : 'Thêm sự kiện',
        back: _showSchedule && !_saving ? _previousStep : null,
        content: AbsorbPointer(
          absorbing: _saving,
          child: Column(
            key: ValueKey(_showSchedule),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_showSchedule) ..._appearance(),
              if (editing || _showSchedule) ..._schedule(editing),
            ],
          ),
        ),
        footer: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ScheduleButton(
              _saving
                  ? 'Đang lưu…'
                  : editing
                  ? 'Lưu sự kiện'
                  : _showSchedule
                  ? 'Thêm sự kiện'
                  : 'Tiếp tục',
              _saving
                  ? null
                  : editing || _showSchedule
                  ? _save
                  : _nextStep,
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String key,
    TextEditingController controller,
    String hint, {
    bool notes = false,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: context.line),
    );
    return TextField(
      key: ValueKey('schedule-event-$key'),
      controller: controller,
      minLines: 1,
      maxLines: notes ? 4 : 1,
      style: TextStyle(fontSize: 13.5, color: context.ink),
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: context.tile,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        suffixIcon: notes
            ? null
            : Icon(
                Icons.calendar_month_outlined,
                color: context.accent,
                size: 20,
              ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: coffee),
        ),
      ),
    );
  }

  List<Widget> _appearance() {
    final color = scheduleEventColor(_colorHex) ?? coffee;
    return [
      const SizedBox(height: 10),
      Text('Tiêu đề', style: bold(12)),
      const SizedBox(height: 9),
      Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: color,
            child: Icon(scheduleEventIcon(_iconName), color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(child: _field('title', _title, 'Tên sự kiện')),
        ],
      ),
      const SizedBox(height: 13),
      Text('Ghi chú', style: bold(12)),
      const SizedBox(height: 9),
      _field('notes', _notes, 'Thêm ghi chú', notes: true),
      const SizedBox(height: 23),
      Text('Biểu tượng', style: bold(16)),
      const SizedBox(height: 14),
      _choices([
        for (final e in scheduleEventIcons.entries)
          _choice(
            e.value.label,
            e.key == _iconName,
            () => setState(() => _iconName = e.key),
            icon: e.value.icon,
          ),
      ]),
      const SizedBox(height: 47),
      Text('Màu sắc', style: bold(16)),
      const SizedBox(height: 13),
      _choices([
        for (final e in scheduleEventColors.entries)
          _choice(
            e.value,
            e.key == _colorHex,
            () => setState(() => _colorHex = e.key),
            color: scheduleEventColor(e.key),
          ),
      ]),
      const SizedBox(height: 44),
      if (widget.initialEvent == null) ...[
        Text('Nhắc nhở', style: bold(16)),
        _section(
          'Ngày',
          _dateFormat.format(_start),
          _dateOpen,
          (v) => setState(() => _dateOpen = v),
          tap: _nextStep,
        ),
        _section(
          'Thời gian',
          '${_timeFormat.format(_start)} · $_reminderText',
          _timeOpen,
          (v) => setState(() => _timeOpen = v),
          tap: _nextStep,
        ),
      ],
    ];
  }

  String get _reminderText => _reminder == ScheduleReminder.off
      ? 'Không nhắc'
      : 'Nhắc trước ${_reminder.label}';
  Widget _choices(List<Widget> children) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 4,
      runSpacing: 10,
      children: children,
    ),
  );
  Widget _choice(
    String name,
    bool active,
    VoidCallback tap, {
    IconData? icon,
    Color? color,
  }) => Semantics(
    selected: active,
    button: true,
    child: Tooltip(
      message: name,
      child: Material(
        shape: CircleBorder(side: BorderSide(color: context.line)),
        color: color ?? (active ? coffee : context.tile),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: tap,
          child: SizedBox.square(
            dimension: 46,
            child: icon != null
                ? Icon(icon, color: active ? Colors.white : context.accent)
                : active
                ? const Icon(Icons.check, color: Colors.white)
                : null,
          ),
        ),
      ),
    ),
  );
  Widget _section(
    String title,
    String sub,
    bool expanded,
    ValueChanged<bool> toggle, {
    VoidCallback? tap,
  }) => Column(
    children: [
      InkWell(
        onTap: tap ?? () => toggle(!expanded),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 74),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: bold(13.5)),
                    const SizedBox(height: 5),
                    Text(
                      sub,
                      style: TextStyle(fontSize: 11, color: context.muted),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: expanded,
                activeTrackColor: coffee,
                inactiveTrackColor: const Color(0xff595858),
                inactiveThumbColor: Colors.white,
                activeThumbColor: Colors.white,
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
                onChanged: toggle,
              ),
            ],
          ),
        ),
      ),
      Divider(height: 1, color: context.line),
    ],
  );

  List<Widget> _schedule(bool editing) {
    final end = _end;
    return [
      if (widget.initialEvent?.repeat != null &&
          widget.initialEvent!.repeat != ScheduleRepeat.none)
        const Text(
          'Thay đổi áp dụng cho cả chuỗi. Form hiển thị ngày giờ của sự kiện gốc.',
        ),
      if (editing)
        ScheduleRow(
          icon: Icons.calendar_today,
          title: 'Bắt đầu',
          subtitle: _dateTimeFormat.format(_start),
          onTap: () async {
            final value = await _pickDateTime(_start);
            if (mounted && value != null) {
              _change(value);
            }
          },
        ),
      if (!editing) ...[
        _section(
          'Ngày',
          _dateOpen ? 'Chọn ngày diễn ra sự kiện' : _dateFormat.format(_start),
          _dateOpen,
          (v) => setState(() => _dateOpen = v),
        ),
        if (_dateOpen) ...[
          const SizedBox(height: 16),
          PaperCard(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    const SizedBox(width: 18),
                    Expanded(
                      child: Text(
                        'Tháng ${_month.month}, ${_month.year}',
                        style: bold(14, context.ink),
                      ),
                    ),
                    for (final n in [-1, 1])
                      IconButton(
                        tooltip: n < 0 ? 'Tháng trước' : 'Tháng sau',
                        icon: Icon(
                          n < 0 ? Icons.chevron_left : Icons.chevron_right,
                          color: context.accent,
                          size: 17,
                        ),
                        onPressed: () => setState(
                          () => _month = DateUtils.addMonthsToMonthDate(
                            _month,
                            n,
                          ),
                        ),
                      ),
                  ],
                ),
                _DateGrid(
                  _month,
                  _start,
                  (d) => _change(
                    DateTime(
                      d.year,
                      d.month,
                      d.day,
                      _start.hour,
                      _start.minute,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        _section(
          'Thời gian',
          '${_timeFormat.format(_start)} · $_reminderText',
          _timeOpen,
          (v) => setState(() => _timeOpen = v),
          tap: _pickReminder,
        ),
        if (_timeOpen) ...[
          const SizedBox(height: 15),
          PaperCard(child: _ClockWheel(_start, _change)),
        ],
      ],
      const SizedBox(height: 18),
      ScheduleRow(
        icon: Icons.schedule,
        title: 'Lặp lại',
        subtitle: _repeat.label,
        onTap: _pickRepeat,
      ),
      const SizedBox(height: 8),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 6,
        children: [
          TextButton(
            onPressed: () async {
              final value = await _pickDateTime(
                end ?? _start.add(const Duration(hours: 1)),
              );
              if (mounted && value != null) {
                setState(() => _end = value);
              }
            },
            child: Column(
              children: [
                Text('Kết thúc', style: bold(11, context.ink)),
                Text(
                  end == null
                      ? 'Chọn giờ kết thúc'
                      : _dateTimeFormat.format(end),
                  style: TextStyle(fontSize: 11, color: context.accent),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _pickReminder,
            child: Column(
              children: [
                Text('Nhắc trước', style: bold(11, context.ink)),
                Text(
                  _reminder.label,
                  style: TextStyle(fontSize: 11, color: context.accent),
                ),
              ],
            ),
          ),
        ],
      ),
    ];
  }

  Future<void> _pickReminder() async {
    final value = await showModalBottomSheet<ScheduleReminder>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final r in ScheduleReminder.values)
                ListTile(
                  title: Text(r.label),
                  selected: r == _reminder,
                  trailing: r == _reminder ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(context, r),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted && value != null) {
      setState(() => _reminder = value);
    }
  }

  Future<void> _pickRepeat() async {
    final value = await Navigator.push<ScheduleRepeat>(
      context,
      MaterialPageRoute(builder: (_) => _RepeatPage(_repeat)),
    );
    if (mounted && value != null) {
      setState(() => _repeat = value);
    }
  }
}

class _RepeatPage extends StatelessWidget {
  const _RepeatPage(this.selected);
  final ScheduleRepeat selected;
  @override
  Widget build(BuildContext context) => SchedulePage(
    title: 'Lặp lại',
    content: Column(
      children: [
        const SizedBox(height: 21),
        for (final value in ScheduleRepeat.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              selected: value == selected,
              child: Material(
                color: value == selected ? context.sand : context.tile,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: context.line, width: .7),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.pop(context, value),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 17),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              value.label,
                              style: bold(12.5, context.ink),
                            ),
                          ),
                          if (value == selected)
                            Icon(Icons.check, color: context.accent, size: 19),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 37),
        Transform.rotate(
          angle: -.018,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: double.infinity,
                color: context.sand,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Text(
                  'Một lịch nhỏ.\nMột thói quen tốt.',
                  style: TextStyle(
                    color: context.night
                        ? context.ink
                        : const Color(0xff876c51),
                    height: 1.6,
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const Positioned(
                right: 22,
                top: -6,
                child: ColoredBox(
                  color: Color(0xffdfc8a7),
                  child: SizedBox(width: 42, height: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ClockWheel extends StatefulWidget {
  const _ClockWheel(this.value, this.change);
  final DateTime value;
  final ValueChanged<DateTime> change;
  @override
  State<_ClockWheel> createState() => _ClockWheelState();
}

class _ClockWheelState extends State<_ClockWheel> {
  late final hours = FixedExtentScrollController(
    initialItem: widget.value.hour,
  );
  late final minutes = FixedExtentScrollController(
    initialItem: widget.value.minute,
  );
  @override
  void dispose() {
    hours.dispose();
    minutes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = widget.value;
    final extent = MediaQuery.textScalerOf(context).scale(44);
    Widget wheel(bool h) => SizedBox(
      width: extent * 1.25,
      child: ListWheelScrollView.useDelegate(
        controller: h ? hours : minutes,
        itemExtent: extent,
        diameterRatio: 4,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: (i) => widget.change(
          DateTime(
            time.year,
            time.month,
            time.day,
            h ? i : hours.selectedItem,
            h ? minutes.selectedItem : i,
          ),
        ),
        childDelegate: ListWheelChildLoopingListDelegate(
          children: [
            for (int i = 0; i < (h ? 24 : 60); i++)
              Center(
                child: Text(
                  i.toString().padLeft(2, '0'),
                  style: i == (h ? time.hour : time.minute)
                      ? bold(23, context.accent)
                      : TextStyle(
                          fontSize: 18,
                          color: context.muted.withAlpha(165),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
    return SizedBox(
      height: extent * 3,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: extent,
            margin: const EdgeInsets.symmetric(horizontal: 28),
            decoration: BoxDecoration(
              border: Border.symmetric(
                horizontal: BorderSide(color: context.line),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              wheel(true),
              Text(':', style: bold(21, context.accent)),
              wheel(false),
            ],
          ),
        ],
      ),
    );
  }
}
