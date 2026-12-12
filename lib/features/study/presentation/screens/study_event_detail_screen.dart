import 'package:flutter/material.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;
import 'package:intl/intl.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isSeries ? 'Xóa cả chuỗi sự kiện?' : 'Xóa sự kiện?'),
        content: Text(
          isSeries
              ? 'Thao tác này sẽ xóa cả chuỗi “${_event.title}”.'
              : 'Bạn có muốn xóa sự kiện “${_event.title}”?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(isSeries ? 'Xóa cả chuỗi' : 'Xóa'),
          ),
        ],
      ),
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
    final dateFormat = DateFormat('dd/MM/yyyy');
    final timeFormat = DateFormat('HH:mm');
    final endLabel = end == null
        ? 'Chưa có'
        : DateUtils.isSameDay(start, end)
        ? timeFormat.format(end)
        : DateFormat('dd/MM/yyyy HH:mm').format(end);

    return PopScope(
      canPop: !_deleting,
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBgMain
            : AppColors.bgSoft,
        appBar: AppBar(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkBgMain
              : AppColors.bgSoft,
          title: const Text('Chi tiết sự kiện'),
          actions: [
            if (onEdit != null)
              TextButton(
                onPressed: _deleting
                    ? null
                    : () async {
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
                      },
                child: const Text('Sửa'),
              ),
            if (onDelete != null)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: _deleting ? null : () => _confirmDelete(onDelete),
                child: Text(_deleting ? 'Đang xóa…' : 'Xóa'),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PaperCard(
              child: Row(
                children: [
                  Icon(
                    scheduleEventIcon(metadata.iconName),
                    color: scheduleEventColor(metadata.colorHex),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _event.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (metadata.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Ghi chú',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(metadata.notes),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            PaperCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('Ngày'),
                    subtitle: Text(dateFormat.format(start)),
                  ),
                  ListTile(
                    leading: const Icon(Icons.access_time),
                    title: const Text('Giờ bắt đầu'),
                    subtitle: Text(timeFormat.format(start)),
                  ),
                  ListTile(
                    leading: const Icon(Icons.access_time),
                    title: const Text('Giờ kết thúc'),
                    subtitle: Text(endLabel),
                  ),
                  if (_event.repeat != ScheduleRepeat.none)
                    ListTile(
                      leading: const Icon(Icons.repeat),
                      title: const Text('Lặp lại'),
                      subtitle: Text(_event.repeat.label),
                    ),
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: const Text('Nhắc trước'),
                    subtitle: Text(_event.reminder.label),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
