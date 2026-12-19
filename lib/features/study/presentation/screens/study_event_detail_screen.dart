import 'package:flutter/material.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;
import 'package:intl/intl.dart';

import 'schedule_ui.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/schedule_event.dart';
import '../widgets/schedule_event_appearance.dart';

class StudyEventDetailScreen extends StatefulWidget {
  const StudyEventDetailScreen({
    super.key,
    required this.event,
    this.occurrenceDayOffset = 0,
    this.onEdit,
    this.onDelete,
  });

  final ScheduleEvent event;
  final int occurrenceDayOffset;
  final Future<ScheduleEvent?> Function(ScheduleEvent event)? onEdit;
  final Future<Either<Failure, Unit>> Function(String eventId)? onDelete;

  @override
  State<StudyEventDetailScreen> createState() => _StudyEventDetailScreenState();
}

class _StudyEventDetailScreenState extends State<StudyEventDetailScreen> {
  late ScheduleEvent _event = widget.event;
  late int _occurrenceDayOffset = widget.occurrenceDayOffset;
  bool _deleting = false;

  Future<void> _confirmDelete(
    Future<Either<Failure, Unit>> Function(String) delete,
  ) async {
    final isSeries = _event.repeat != ScheduleRepeat.none;
    final confirmed = await scheduleDialog(
      context,
      deleting: true,
      title: isSeries ? 'Xóa cả chuỗi sự kiện?' : 'Xóa sự kiện?',
      message: isSeries
          ? 'Thao tác này sẽ xóa cả chuỗi “${_event.title}”.\nBạn có chắc muốn tiếp tục?'
          : 'Sự kiện ${_event.title} sẽ bị xóa.\nBạn có chắc muốn tiếp tục?',
      confirm: isSeries ? 'Xóa cả chuỗi' : 'Xóa',
    );
    if (!mounted || confirmed != true) return;

    setState(() => _deleting = true);
    final result = await delete(_event.id);
    if (!mounted) return;
    result.match((failure) {
      setState(() => _deleting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    }, (_) => Navigator.of(context).pop());
  }

  @override
  Widget build(BuildContext context) {
    final occurrence = _event.occurrenceAt(_occurrenceDayOffset);
    final start = occurrence.start;
    final end = occurrence.end;
    final onEdit = widget.onEdit;
    final onDelete = widget.onDelete;
    final metadata = _event.metadata;
    final accent = scheduleEventColor(metadata.colorHex) ?? coffee;
    final dateFormat = DateFormat('dd/MM/yyyy');
    final timeFormat = DateFormat('HH:mm');
    final endLabel = end == null
        ? 'Chưa có'
        : DateUtils.isSameDay(start, end)
        ? timeFormat.format(end)
        : DateFormat('dd/MM/yyyy HH:mm').format(end);

    Future<void> edit() async {
      if (onEdit == null || _deleting) return;
      final saved = await onEdit(_event);
      if (mounted && saved != null) {
        setState(() {
          if (_event.repeat != saved.repeat ||
              !DateUtils.isSameDay(
                _event.start.toLocal(),
                saved.start.toLocal(),
              )) {
            _occurrenceDayOffset = 0;
          }
          _event = saved;
        });
      }
    }

    final change = onEdit == null || _deleting ? null : edit;
    return PopScope(
      canPop: !_deleting,
      child: SchedulePage(
        title: 'Chi tiết sự kiện',
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  const SizedBox(
                    height: 124,
                    width: double.infinity,
                    child: CustomPaint(painter: _Bookshelf()),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 7,
                        ),
                        child: Text(
                          scheduleEventIcons[metadata.iconName]?.label ??
                              'Lịch',
                          style: bold(10.5, Colors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(_event.title, style: bold(24, context.ink)),
            const SizedBox(height: 21),
            if (metadata.notes.isNotEmpty) ...[
              Text('Ghi chú', style: bold(16)),
              const SizedBox(height: 11),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 86),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: context.tile,
                  border: Border.all(color: context.line),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  metadata.notes,
                  style: const TextStyle(fontSize: 12.5, height: 1.7),
                ),
              ),
              const SizedBox(height: 21),
            ],
            ScheduleRow(
              icon: Icons.calendar_month_outlined,
              title: 'Ngày diễn ra',
              subtitle: dateFormat.format(start),
              onTap: change,
            ),
            const SizedBox(height: 10),
            ScheduleRow(
              icon: Icons.schedule,
              title: 'Thời gian',
              subtitle: timeFormat.format(start),
              onTap: change,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
              child: Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  Text('Giờ kết thúc', style: bold(11)),
                  Text(
                    endLabel,
                    style: TextStyle(color: context.muted, fontSize: 11),
                  ),
                  Text('Nhắc trước', style: bold(11)),
                  Text(
                    _event.reminder.label,
                    style: TextStyle(color: context.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            ScheduleRow(
              icon: Icons.history,
              title: 'Lặp lại',
              subtitle: _event.repeat.label,
              onTap: change,
            ),
          ],
        ),
        footer: onEdit == null && onDelete == null
            ? null
            : Row(
                spacing: 12,
                children: [
                  if (onEdit != null)
                    Expanded(child: ScheduleButton('Chỉnh sửa', change)),
                  if (onDelete != null)
                    Expanded(
                      child: ScheduleButton(
                        'Xóa sự kiện',
                        _deleting ? null : () => _confirmDelete(onDelete),
                        secondary: true,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _Bookshelf extends CustomPainter {
  const _Bookshelf();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 350, size.height / 124);
    final paint = Paint();
    void panel(double x, double y, double w, double h, int c) {
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint..color = Color(c));
    }

    panel(0, 0, 350, 124, 0xff583a28);
    const colors = [
      0xffb68152,
      0xffcbad7e,
      0xff8c4b37,
      0xff736744,
      0xffc5a679,
      0xff6e8073,
      0xffede0ba,
    ];
    for (int j = 0; j < 3; j++) {
      final y = 38.0 + j * 42;
      for (int i = 0; i < 45; i++) {
        final x = 8.0 * i;
        final h = 22.0 + (i * 17 + j * 5) % 15;
        panel(x, y - h, 7, h, colors[(i * 4 + i ~/ 4 + j * 3) % 7]);
        panel(x + 1, y - h + 4, 5, 1, 0x88fff2cb);
        panel(x, y - 5, 7, 1, 0x66000000);
      }
      panel(0, y, 350, 5, 0xff99633a);
      panel(0, y, 350, 1, 0xffd7ab7a);
    }
    for (int i = 0; i < 4; i++) {
      panel(88.0 * i, 0, 6, 124, 0xff794c2c);
    }
    panel(0, 0, 165, 104, 0xffa57c51);
    for (int i = 0; i < 3; i++) {
      panel(i * 54.0, 0, 50, 55, 0xffffedc3);
      panel(i * 54.0, 60, 50, 41, 0xfff6d7a4);
    }
    final glow = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x99fff7cf), Color(0x00ffdb82)],
      ).createShader(const Rect.fromLTWH(-100, -130, 380, 360));
    canvas.drawRect(const Rect.fromLTWH(0, 0, 350, 124), glow);
    panel(0, 95, 209, 29, 0xffaa6e40);
    panel(0, 95, 210, 5, 0xffe3b277);
    for (int i = 0; i < 3; i++) {
      panel(103 + i * 4.0, 87 - i * 8.0, 67, 8, colors[2 * i + 1]);
      panel(106 + i * 4.0, 88 - i * 8.0, 64, 5, 0xffffebc5);
    }
    panel(77, 47, 3, 48, 0xff765132);
    canvas.drawArc(
      const Rect.fromLTWH(54, 29, 49, 44),
      3.14159,
      3.14159,
      true,
      paint..color = const Color(0xff819168),
    );
  }

  @override
  bool shouldRepaint(_Bookshelf oldDelegate) => false;
}
