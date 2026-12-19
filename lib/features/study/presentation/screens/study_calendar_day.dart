part of 'study_calendar_screen.dart';

const _brown = Color(0xffa77751);
const _ink = Color(0xff302a25);
const _muted = Color(0xff83776b);

class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader(
    this.day,
    this.onDay,
    this.onMode,
    this.onAdd,
    this.view,
  );
  final _CalendarView view;
  final DateTime day;
  final ValueChanged<DateTime> onDay;
  final ValueChanged<_CalendarView> onMode;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final monday = DateUtils.addDaysToDate(day, 1 - day.weekday);
    return Column(
      children: [
        SizedBox(
          height:
              MediaQuery.textScalerOf(context).scale(24).clamp(24, 100) * 1.5 +
              8,
          child: Row(
            children: [
              const Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Lịch của bạn',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Thêm sự kiện',
                onPressed: onAdd,
                padding: EdgeInsets.zero,
                alignment: Alignment.centerRight,
                icon: const SizedBox.square(
                  dimension: 28,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 17,
                        height: 1.5,
                        child: ColoredBox(color: _brown),
                      ),
                      SizedBox(
                        width: 1.5,
                        height: 17,
                        child: ColoredBox(color: _brown),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Tháng ${day.month}, ${day.year}',
            style: TextStyle(fontSize: 11, color: context.muted, height: 1.5),
          ),
        ),
        const SizedBox(height: 17),
        Row(
          spacing: 13,
          children: [
            for (final mode in _CalendarView.values)
              Expanded(
                child: Material(
                  color: mode == view ? _brown : const Color(0xfffffcf9),
                  shape: StadiumBorder(
                    side: mode == view
                        ? BorderSide.none
                        : const BorderSide(color: Color(0xffebdece)),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onMode(mode),
                    child: Center(
                      heightFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Text(
                          mode.label,
                          style: TextStyle(
                            height: 1.35,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: mode == view ? Colors.white : _muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (view == _CalendarView.day) ...[
          const SizedBox(height: 21),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (d) {
              final speed = d.primaryVelocity ?? 0;
              if (speed != 0) {
                onDay(DateUtils.addDaysToDate(day, speed < 0 ? 7 : -7));
              }
            },
            child: Row(
              children: [
                for (int i = 0; i < 7; i++)
                  Expanded(
                    child: _date(context, DateUtils.addDaysToDate(monday, i)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
        ],
      ],
    );
  }

  Widget _date(BuildContext context, DateTime date) {
    final active = date == day;
    return Semantics(
      selected: active,
      label: _dateFormat.format(date),
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onDay(date),
        child: Center(
          child: Container(
            width: 40,
            height: MediaQuery.textScalerOf(
              context,
            ).scale(46).clamp(62.0, double.infinity),
            decoration: active
                ? BoxDecoration(
                    color: _brown,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(color: Color(0x55a77751), blurRadius: 6),
                    ],
                  )
                : null,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _shortWeekdays[date.weekday - 1],
                    style: TextStyle(
                      fontSize: 10.5,
                      color: active ? Colors.white : context.muted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                      color: active ? Colors.white : context.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Slot {
  _Slot(this.item, this.top, this.height);
  final ScheduleOccurrence item;
  final double top, height;
  int lane = 0, columns = 1;
}

class _Timeline extends StatefulWidget {
  const _Timeline(this.now, this.day, this.items, this.open, {super.key});
  final DateTime Function() now;
  final DateTime day;
  final List<ScheduleOccurrence> items;
  final ValueChanged<ScheduleOccurrence> open;
  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  static const hour = 49.0;
  late Timer timer;
  late final ScrollController scroll;
  double _y(DateTime date) => date.isBefore(widget.day)
      ? 0
      : DateUtils.isSameDay(date, widget.day)
      ? (date.hour + date.minute / 60) * hour
      : 24 * hour;

  @override
  void initState() {
    super.initState();
    final first = widget.items.firstOrNull;
    scroll = ScrollController(
      initialScrollOffset: first == null
          ? 7 * hour
          : _y(first.start).clamp(0, 7 * hour).toDouble(),
    );
    _tick();
  }

  void _tick() {
    final now = widget.now();
    timer = Timer(
      Duration(milliseconds: 60000 - now.second * 1000 - now.millisecond),
      () {
        setState(() {});
        _tick();
      },
    );
  }

  @override
  void dispose() {
    timer.cancel();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final now = widget.now();
    final today = DateUtils.isSameDay(day, now);
    final slots = _layout(widget.items, hour, _y);
    const red = Color(0xffbc7e67);
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                '${_weekdays[day.weekday - 1]}, ${day.day} tháng ${day.month}',
                semanticsLabel: _dateFormat.format(day),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(
              '${slots.length} lịch hẹn',
              style: const TextStyle(fontSize: 11, color: _brown),
            ),
          ],
        ),
        const SizedBox(height: 13),
        Expanded(
          child: SingleChildScrollView(
            controller: scroll,
            child: LayoutBuilder(
              builder: (context, box) {
                final width = box.maxWidth - 57;
                return SizedBox(
                  height: 24 * hour + 70,
                  child: Stack(
                    children: [
                      for (int i = 0; i < 24; i++) ...[
                        Positioned(
                          top: 12 + i * hour,
                          left: 50,
                          right: 0,
                          child: const ColoredBox(
                            color: Color(0xffebdfd0),
                            child: SizedBox(height: 0.7),
                          ),
                        ),
                        if (!today || (_y(now) - i * hour).abs() > 12)
                          Positioned(
                            top: 5 + i * hour,
                            left: 0,
                            child: Text(
                              '${i.toString().padLeft(2, '0')}:00',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: context.muted,
                              ),
                            ),
                          ),
                      ],
                      if (slots.isEmpty)
                        const Positioned(
                          top: hour * 8 + 25,
                          left: 57,
                          right: 0,
                          child: Text(
                            'Không có sự kiện trong ngày này.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: _muted),
                          ),
                        ),
                      for (final group in _groups(slots))
                        Positioned(
                          left: 57,
                          right: 0,
                          top: 12 + group.first.top,
                          height:
                              group
                                  .map((s) => s.top + s.height)
                                  .reduce((a, b) => a > b ? a : b) -
                              group.first.top,
                          child: _groupCards(group, width),
                        ),
                      if (today)
                        Positioned(
                          key: const ValueKey('day-now'),
                          top: 4 + _y(now),
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: SizedBox(
                              height: 16,
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 45,
                                    child: Text(
                                      _timeFormat.format(now),
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        color: red,
                                      ),
                                    ),
                                  ),
                                  const CircleAvatar(
                                    radius: 3,
                                    backgroundColor: red,
                                  ),
                                  const Expanded(
                                    child: Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // Only scroll a crowded group, leaving the time axis fixed.
  Iterable<List<_Slot>> _groups(List<_Slot> slots) sync* {
    int start = 0;
    double bottom = 0;
    for (int i = 0; i < slots.length; i++) {
      if (i > 0 && slots[i].top >= bottom) {
        yield slots.sublist(start, i);
        start = i;
      }
      final end = slots[i].top + slots[i].height;
      if (end > bottom) bottom = end;
    }
    if (slots.isNotEmpty) yield slots.sublist(start);
  }

  Widget _groupCards(List<_Slot> group, double width) {
    final columns = group.first.columns;
    final lane = (width / columns).clamp(116.0, double.infinity).toDouble();
    final cards = SizedBox(
      width: lane * columns,
      child: Stack(
        children: [
          for (final slot in group)
            Positioned(
              top: slot.top - group.first.top,
              left: slot.lane * lane,
              width: lane - (slot.lane + 1 < columns ? 3 : 0),
              height: slot.height - 1,
              child: _card(slot),
            ),
        ],
      ),
    );
    if (width / columns >= 116) return cards;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: cards,
    );
  }

  Widget _card(_Slot slot) {
    final item = slot.item;
    final event = item.event;
    final accent = scheduleEventColor(event.metadata.colorHex) ?? _brown;
    final fill = switch (event.metadata.colorHex) {
      '#367451' => const Color(0xffe3e9d9),
      '#AD4C53' => const Color(0xfff0dfd3),
      '#A77751' => const Color(0xffebddca),
      _ => Color.alphaBlend(accent.withAlpha(42), const Color(0xfffffaf4)),
    };
    final time = [
      _timeFormat.format(item.start),
      if (item.end != null) _timeFormat.format(item.end!),
    ].join(' – ');
    final compact = slot.height < 46;
    final inset = slot.columns > 1 || compact ? 6.0 : 17.0;
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(compact ? 7 : 13),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => widget.open(item),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: slot.height * .15,
              bottom: slot.height * .15,
              width: 3,
              child: ColoredBox(color: accent),
            ),
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.only(
                  left: inset,
                  right: 6,
                  top: compact
                      ? 1
                      : slot.height >= 65
                      ? 12
                      : 4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Text(
                        event.title,
                        maxLines: slot.height >= 70 ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _ink,
                          fontSize: compact ? 11 : 13.5,
                          height: 1.3,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: compact
                          ? 0
                          : slot.height >= 65
                          ? 7
                          : 3,
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        time,
                        style: const TextStyle(
                          fontSize: 10,
                          height: 1.3,
                          color: _muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<_Slot> _layout(
  List<ScheduleOccurrence> items,
  double hour,
  double Function(DateTime) position,
) {
  final slots = <_Slot>[];
  final ends = <double>[];
  int group = 0;
  for (final item in items) {
    final top = position(item.start);
    final end = item.end;
    final slot = _Slot(
      item,
      top,
      end == null
          ? hour
          : (position(end) - top).clamp(32, 24 * hour).toDouble(),
    );
    if (ends.every((e) => e <= top)) {
      ends.clear();
      group = slots.length;
    }
    final free = ends.indexWhere((e) => e <= top);
    if (free < 0) {
      slot.lane = ends.length;
      ends.add(top + slot.height);
      for (int i = group; i < slots.length; i++) {
        slots[i].columns = ends.length;
      }
    } else {
      slot.lane = free;
      ends[free] = top + slot.height;
    }
    slot.columns = ends.length;
    slots.add(slot);
  }
  return slots;
}
