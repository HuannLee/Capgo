import 'package:flutter/material.dart';
import 'package:fpdart/fpdart.dart' show Either, Unit;
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final isSeries = _event.repeat != ScheduleRepeat.none;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        title: Text(
          isSeries ? 'Xóa cả chuỗi sự kiện?' : 'Xóa sự kiện?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        content: Text(
          isSeries
              ? 'Thao tác này sẽ xóa cả chuỗi “${_event.title}”.'
              : 'Bạn có muốn xóa sự kiện “${_event.title}”?',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: secondaryText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: secondaryText),
            child: const Text(
              'Hủy',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: AppColors.danger.withValues(
                alpha: isDark ? 0.22 : 0.12,
              ),
              foregroundColor: AppColors.danger,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: const StadiumBorder(),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              isSeries ? 'Xóa cả chuỗi' : 'Xóa',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final occurrence = _event.occurrenceAt(_occurrenceDayOffset);
    final start = occurrence.start;
    final end = occurrence.end;
    final onEdit = widget.onEdit;
    final onDelete = widget.onDelete;
    final metadata = _event.metadata;
    final accent = scheduleEventColor(metadata.colorHex) ?? primary;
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
        backgroundColor: canvas,
        appBar: AppBar(
          backgroundColor: canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Chi tiết sự kiện',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: textPrimary,
            ),
          ),
          actions: [
            if (onEdit != null)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: primary),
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
                child: const Text(
                  'Sửa',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            if (onDelete != null)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  onPressed: _deleting ? null : () => _confirmDelete(onDelete),
                  child: Text(
                    _deleting ? 'Đang xóa…' : 'Xóa',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            28 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            // Hero Event Title Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: warmFill,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.22 : 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.35),
                        width: 0.9,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      scheduleEventIcon(metadata.iconName),
                      size: 22,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _event.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.25,
                        height: 1.3,
                        color: textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (metadata.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: softFill,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.notes_rounded,
                            size: 17,
                            color: primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Ghi chú',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      metadata.notes,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Schedule Info Card
            Material(
              color: surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: borderColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _EventInfoTile(
                    icon: Icons.calendar_today_outlined,
                    title: 'Ngày',
                    value: dateFormat.format(start),
                    iconBg: softFill,
                    iconColor: primary,
                    titleColor: secondaryText,
                    valueColor: textPrimary,
                  ),
                  _InfoDivider(color: dividerColor),
                  _EventInfoTile(
                    icon: Icons.access_time_rounded,
                    title: 'Giờ bắt đầu',
                    value: timeFormat.format(start),
                    iconBg: softFill,
                    iconColor: primary,
                    titleColor: secondaryText,
                    valueColor: textPrimary,
                  ),
                  _InfoDivider(color: dividerColor),
                  _EventInfoTile(
                    icon: Icons.access_time_filled_rounded,
                    title: 'Giờ kết thúc',
                    value: endLabel,
                    iconBg: softFill,
                    iconColor: primary,
                    titleColor: secondaryText,
                    valueColor: textPrimary,
                  ),
                  if (_event.repeat != ScheduleRepeat.none) ...[
                    _InfoDivider(color: dividerColor),
                    _EventInfoTile(
                      icon: Icons.repeat_rounded,
                      title: 'Lặp lại',
                      value: _event.repeat.label,
                      iconBg: softFill,
                      iconColor: primary,
                      titleColor: secondaryText,
                      valueColor: textPrimary,
                    ),
                  ],
                  _InfoDivider(color: dividerColor),
                  _EventInfoTile(
                    icon: Icons.notifications_outlined,
                    title: 'Nhắc trước',
                    value: _event.reminder.label,
                    iconBg: softFill,
                    iconColor: primary,
                    titleColor: secondaryText,
                    valueColor: textPrimary,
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

class _EventInfoTile extends StatelessWidget {
  const _EventInfoTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.iconBg,
    required this.iconColor,
    required this.titleColor,
    required this.valueColor,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color iconBg;
  final Color iconColor;
  final Color titleColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: iconColor),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: titleColor,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          value,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ),
    );
  }
}

class _InfoDivider extends StatelessWidget {
  const _InfoDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 64,
      endIndent: 14,
      color: color,
    );
  }
}