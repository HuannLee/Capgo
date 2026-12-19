part of 'study_calendar_screen.dart';

typedef _ForDay = List<ScheduleOccurrence> Function(DateTime);

class _PeriodBar extends StatelessWidget {
  const _PeriodBar(this.title, this.mode, this.move, {this.label});
  final String title, mode;
  final String? label;
  final ValueChanged<int> move;
  @override
  Widget build(BuildContext context) {
    Widget arrow(int n) => IconButton(
      tooltip: '$mode ${n < 0 ? 'trước' : 'sau'}',
      onPressed: () => move(n),
      icon: Icon(
        n < 0 ? Icons.chevron_left : Icons.chevron_right,
        size: 20,
        color: context.accent,
      ),
    );
    return Row(
      children: [
        arrow(-1),
        Expanded(
          child: Text(
            title,
            semanticsLabel: label,
            textAlign: TextAlign.center,
            style: bold(mode == 'Tuần' ? 15 : 16, context.ink),
          ),
        ),
        arrow(1),
      ],
    );
  }
}

class _Week extends StatefulWidget {
  const _Week(
    this.monday,
    this.day,
    this.items,
    this.select,
    this.move,
    this.open,
  );
  final DateTime monday, day;
  final _ForDay items;
  final ValueChanged<DateTime> select;
  final ValueChanged<int> move;
  final ValueChanged<ScheduleOccurrence> open;
  @override
  State<_Week> createState() => _WeekState();
}

class _WeekState extends State<_Week> {
  static const hour = 46.0;
  final scroll = ScrollController(initialScrollOffset: 7 * hour);
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = List.generate(
      7,
      (i) => DateUtils.addDaysToDate(widget.monday, i),
    );
    final a = days.first, b = days.last;
    final title = a.month == b.month
        ? '${a.day} – ${b.day} Tháng ${b.month}'
        : '${a.day}/${a.month} – ${b.day}/${b.month}';
    final slots = [
      for (final day in days)
        _layout(
          widget.items(day),
          hour,
          (date) => date.isBefore(day)
              ? 0
              : DateUtils.isSameDay(day, date)
              ? hour * (date.hour + date.minute / 60)
              : 24 * hour,
        ),
    ];
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final widths = [
      for (final group in slots)
        group.fold(1, (n, s) => n > s.columns ? n : s.columns),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final legend = Wrap(
          spacing: 58,
          runSpacing: 5,
          children: [
            for (final e in const [
              (coffee, 'Lịch học'),
              (sage, 'Tự học'),
              (clay, 'Học nhóm'),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(radius: 4, backgroundColor: e.$1),
                  const SizedBox(width: 8),
                  Text(
                    e.$2,
                    style: TextStyle(fontSize: 10.5, color: context.muted),
                  ),
                ],
              ),
          ],
        );
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PeriodBar(
                title,
                'Tuần',
                widget.move,
                label: '${_dateFormat.format(a)} – ${_dateFormat.format(b)}',
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: (box.maxHeight - 134).clamp(305.0, 620.0),
                child: PaperCard(
                  padding: const EdgeInsets.fromLTRB(8, 9, 6, 18),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final col = ((c.maxWidth - 35 * scale) / 7).clamp(
                        40.0 * scale,
                        double.infinity,
                      );
                      final w = [for (final n in widths) n * col];
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: 35 * scale + w.reduce((a, b) => a + b),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  SizedBox(width: 35 * scale),
                                  for (int i = 0; i < 7; i++)
                                    SizedBox(
                                      width: w[i],
                                      child: _heading(context, days[i]),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Expanded(
                                child: SingleChildScrollView(
                                  controller: scroll,
                                  child: SizedBox(
                                    height: 24 * hour + 42,
                                    child: Stack(
                                      children: [
                                        for (int i = 0; i < 24; i++)
                                          Positioned(
                                            top: i * hour,
                                            left: 0,
                                            right: 0,
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  width: 35 * scale,
                                                  child: Text(
                                                    '${i.toString().padLeft(2, '0')}:00',
                                                    style: TextStyle(
                                                      fontSize: 8,
                                                      height: 1.6,
                                                      color: context.muted,
                                                    ),
                                                  ),
                                                ),
                                                Expanded(
                                                  child: Divider(
                                                    height: 1,
                                                    thickness: .6,
                                                    color: context.line,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        Positioned.fill(
                                          left: 35 * scale,
                                          child: Row(
                                            children: [
                                              for (int i = 0; i < 7; i++)
                                                Container(
                                                  width: w[i],
                                                  decoration: BoxDecoration(
                                                    border: Border(
                                                      left: BorderSide(
                                                        width: .6,
                                                        color: context.line,
                                                      ),
                                                    ),
                                                  ),
                                                  child: Stack(
                                                    children: [
                                                      for (final s in slots[i])
                                                        Positioned(
                                                          left:
                                                              col * s.lane + 1,
                                                          top: 6 + s.top,
                                                          width: col - 3,
                                                          height: s.height - 1,
                                                          child: _event(
                                                            context,
                                                            s,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(5, 23, 0, 12),
                child: legend,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _heading(BuildContext context, DateTime day) {
    final active = widget.day == day;
    return Semantics(
      button: true,
      selected: active,
      label: '${_weekdays[day.weekday - 1]}, ${_dateFormat.format(day)}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.select(day),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: active ? context.sand : null,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Column(
            children: [
              Text(
                _shortWeekdays[day.weekday - 1],
                style: TextStyle(fontSize: 8, color: context.muted),
              ),
              const SizedBox(height: 4),
              Text(
                '${day.day}',
                style: bold(12.5, active ? context.accent : context.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _event(BuildContext context, _Slot s) {
    final e = s.item.event;
    final fill = switch (e.metadata.colorHex) {
      '#A77751' => const Color(0xffebddca),
      '#367451' => const Color(0xffe3e9d9),
      '#AD4C53' => const Color(0xffefddd0),
      _ => Color.alphaBlend(
        (scheduleEventColor(e.metadata.colorHex) ?? coffee).withAlpha(45),
        Colors.white,
      ),
    };
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: () => widget.open(s.item),
        child: Padding(
          padding: EdgeInsets.fromLTRB(2, s.height < 42 ? 2 : 8, 2, 0),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _timeFormat.format(s.item.start),
                  style: bold(7, coffee),
                ),
              ),
              const SizedBox(height: 5),
              Flexible(
                child: Text(
                  e.title,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  maxLines: s.height > 55 ? 3 : 1,
                  style: bold(7, _ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Month extends StatelessWidget {
  const _Month(
    this.day,
    this.items,
    this.select,
    this.move,
    this.open,
    this.showDay,
  );
  final DateTime day;
  final _ForDay items;
  final ValueChanged<DateTime> select;
  final ValueChanged<int> move;
  final ValueChanged<ScheduleOccurrence> open;
  final VoidCallback showDay;
  @override
  Widget build(BuildContext context) {
    final list = items(day);
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PaperCard(
            child: Column(
              children: [
                _PeriodBar(
                  'Tháng ${day.month}, ${day.year}',
                  'Tháng',
                  move,
                  label: DateFormat('MM/yyyy').format(day),
                ),
                _DateGrid(
                  day,
                  day,
                  select,
                  marked: (date) => items(date).isNotEmpty,
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
          const SizedBox(height: 23),
          InkWell(
            onTap: showDay,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_weekdays[day.weekday - 1]}, ${day.day} tháng ${day.month}',
                    style: bold(16, context.ink),
                    semanticsLabel: _dateFormat.format(day),
                  ),
                ),
                Text(
                  '${list.length} lịch hẹn',
                  style: TextStyle(fontSize: 11, color: context.accent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          for (final item in list.take(2))
            Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: ScheduleRow(
                icon: scheduleEventIcon(item.event.metadata.iconName),
                title: item.event.title,
                subtitle: [
                  _timeFormat.format(item.start),
                  if (item.end != null) _timeFormat.format(item.end!),
                ].join(' – '),
                onTap: () => open(item),
              ),
            ),
          if (list.length > 2)
            TextButton(
              onPressed: showDay,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                foregroundColor: context.accent,
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                '+ ${list.length - 2} lịch hẹn khác trong ngày',
                style: const TextStyle(fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }
}

class _DateGrid extends StatelessWidget {
  const _DateGrid(this.month, this.day, this.choose, {this.marked});
  final DateTime month, day;
  final ValueChanged<DateTime> choose;
  final bool Function(DateTime)? marked;
  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final offset = first.weekday - 1;
    final count = DateUtils.getDaysInMonth(month.year, month.month);
    final compact = marked == null;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    return Column(
      children: [
        SizedBox(
          height: (compact ? 28 : 33) * scale,
          child: Row(
            children: [
              for (final name in _shortWeekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      name,
                      style: TextStyle(
                        fontSize: compact ? 8 : 10.5,
                        fontWeight: compact
                            ? FontWeight.normal
                            : FontWeight.bold,
                        color: context.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (int start = 1 - offset; start <= count; start += 7)
          SizedBox(
            height: (compact ? 27 : 49) * scale,
            child: Row(
              children: [
                for (int i = start; i < start + 7; i++)
                  Expanded(
                    child: i < 1 || i > count
                        ? const SizedBox.shrink()
                        : _cell(
                            context,
                            DateTime(month.year, month.month, i),
                            scale,
                          ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, DateTime date, double scale) {
    final active = DateUtils.isSameDay(date, day);
    final dot = marked?.call(date) ?? false;
    final compact = marked == null;
    return Semantics(
      label: 'Ngày ${_dateFormat.format(date)}${dot ? ', có sự kiện' : ''}',
      button: true,
      selected: active,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => choose(date),
        child: SizedBox.expand(
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (active)
                SizedBox.square(
                  dimension: (compact ? 22 : 42) * scale,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: coffee,
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(bottom: compact ? 0 : 7),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: compact ? 11.5 : 12.5,
                      fontWeight: active || compact
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: active ? Colors.white : context.ink,
                    ),
                  ),
                ),
              ),
              if (dot)
                Positioned(
                  bottom: 9,
                  child: CircleAvatar(
                    radius: 2.2,
                    backgroundColor: active ? Colors.white : sage,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
