import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/ai/chat_ai_summarizer.dart';
import '../../../../core/ai/ocr_service.dart';
import '../../../../core/constants/app_colors.dart';

/// Bottom Sheet hiển thị kết quả Tóm tắt AI Offline (TextRank trên Background Isolate)
/// với các thành phần Human-in-the-Loop, Latency Benchmark (ms) và trích xuất lịch học.
class ChatAiSummarySheet extends StatefulWidget {
  final String conversationTitle;
  final List<ChatMessageInput> allMessages;
  final int initialUnreadCount;
  final bool preferUnread;
  final Future<void> Function(String summaryText) onPinSummary;
  final Future<bool> Function(ExtractedChatSchedule schedule, String editedTitle, DateTime start)
      onSaveSchedule;

  const ChatAiSummarySheet({
    super.key,
    required this.conversationTitle,
    required this.allMessages,
    required this.initialUnreadCount,
    required this.preferUnread,
    required this.onPinSummary,
    required this.onSaveSchedule,
  });

  @override
  State<ChatAiSummarySheet> createState() => _ChatAiSummarySheetState();
}

class _ChatAiSummarySheetState extends State<ChatAiSummarySheet> {
  late bool _unreadOnly;
  bool _isRunning = true;
  bool _isPinning = false;
  ChatAiSummaryResult? _result;
  final TextEditingController _editController = TextEditingController();
  final Set<String> _savedScheduleKeys = {};

  @override
  void initState() {
    super.initState();
    _unreadOnly = widget.preferUnread && widget.initialUnreadCount > 0;
    _runSummarize();
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  List<ChatMessageInput> _selectMessages() {
    final total = widget.allMessages;
    if (total.isEmpty) return const [];
    if (_unreadOnly && widget.initialUnreadCount > 0) {
      final count = widget.initialUnreadCount.clamp(1, total.length);
      return total.sublist(total.length - count);
    }
    const maxRecent = 30;
    if (total.length <= maxRecent) return total;
    return total.sublist(total.length - maxRecent);
  }

  Future<void> _runSummarize() async {
    setState(() => _isRunning = true);
    final selected = _selectMessages();
    final unread = _unreadOnly ? selected.length : widget.initialUnreadCount;
    final res = await ChatAiSummarizer.summarizeAsync(
      conversationTitle: widget.conversationTitle,
      messages: selected,
      unreadCount: unread,
    );
    if (!mounted) return;
    setState(() {
      _result = res;
      _editController.text = res.toFormattedSummaryText();
      _isRunning = false;
    });
  }

  Future<void> _handleSaveSchedule(ExtractedChatSchedule s) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBg = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final titleCtrl = TextEditingController(text: s.title);
    var pickedDateTime = s.suggestedStart;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final hh = pickedDateTime.hour.toString().padLeft(2, '0');
          final mm = pickedDateTime.minute.toString().padLeft(2, '0');
          final dd = pickedDateTime.day.toString().padLeft(2, '0');
          final mo = pickedDateTime.month.toString().padLeft(2, '0');
          return AlertDialog(
            backgroundColor: dialogBg,
            title: const Text(
              'Xác nhận lưu vào Lịch học',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kiểm tra lại thông tin AI trích xuất trước khi lưu offline:',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề sự kiện',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: ctx,
                            initialDate: pickedDateTime,
                            firstDate: DateTime.now()
                                .subtract(const Duration(days: 30)),
                            lastDate: DateTime.now()
                                .add(const Duration(days: 365)),
                          );
                          if (d != null) {
                            setDialogState(() {
                              pickedDateTime = DateTime(
                                d.year,
                                d.month,
                                d.day,
                                pickedDateTime.hour,
                                pickedDateTime.minute,
                              );
                            });
                          }
                        },
                        icon: Icon(Icons.calendar_today_outlined,
                            size: 15, color: primary),
                        label: Text('$dd/$mo/${pickedDateTime.year}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final t = await showTimePicker(
                            context: ctx,
                            initialTime: TimeOfDay.fromDateTime(pickedDateTime),
                          );
                          if (t != null) {
                            setDialogState(() {
                              pickedDateTime = DateTime(
                                pickedDateTime.year,
                                pickedDateTime.month,
                                pickedDateTime.day,
                                t.hour,
                                t.minute,
                              );
                            });
                          }
                        },
                        icon: Icon(Icons.schedule_rounded,
                            size: 15, color: primary),
                        label: Text('$hh:$mm'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: FilledButton.styleFrom(backgroundColor: primary),
                child: const Text('Lưu offline'),
              ),
            ],
          );
        },
      ),
    );

    final finalTitle = titleCtrl.text.trim();
    titleCtrl.dispose();

    if (confirmed == true && finalTitle.isNotEmpty) {
      final ok = await widget.onSaveSchedule(s, finalTitle, pickedDateTime);
      if (ok && mounted) {
        setState(() => _savedScheduleKeys.add('${s.title}:${s.timeLabel}'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final successColor =
        isDark ? const Color(0xFF8FB57E) : const Color(0xFF4F7A44);

    final res = _result;

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: textPrimary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: 19,
                        color: primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tóm tắt hội thoại (AI Offline)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            widget.conversationTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: softFill,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => Navigator.of(context).pop(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Text(
                            'Đóng',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                if (widget.initialUnreadCount > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: softFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: borderColor, width: 0.8),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ScopePill(
                            label: 'Tin chưa đọc (${widget.initialUnreadCount})',
                            active: _unreadOnly,
                            surface: surface,
                            textPrimary: textPrimary,
                            secondaryText: secondaryText,
                            onTap: () {
                              if (_unreadOnly) return;
                              setState(() => _unreadOnly = true);
                              _runSummarize();
                            },
                          ),
                        ),
                        Expanded(
                          child: _ScopePill(
                            label: 'Gần nhất (30 tin)',
                            active: !_unreadOnly,
                            surface: surface,
                            textPrimary: textPrimary,
                            secondaryText: secondaryText,
                            onTap: () {
                              if (!_unreadOnly) return;
                              setState(() => _unreadOnly = false);
                              _runSummarize();
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                if (_isRunning || res == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(color: primary),
                          const SizedBox(height: 10),
                          Text(
                            'Đang phân tích hội thoại trên Background Isolate...',
                            style: TextStyle(fontSize: 12, color: secondaryText),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  // Technical Rubric Badges
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _MetaBadge(
                        icon: Icons.offline_bolt_rounded,
                        label: '100% Offline · Isolate',
                        bg: primary.withValues(alpha: 0.14),
                        fg: primary,
                      ),
                      _MetaBadge(
                        icon: Icons.speed_rounded,
                        label: '${res.latencyMs} ms',
                        bg: softFill,
                        fg: textPrimary,
                      ),
                      _MetaBadge(
                        icon: Icons.verified_outlined,
                        label: 'Độ tin cậy ${(res.confidence * 100).round()}%',
                        bg: successColor.withValues(alpha: 0.14),
                        fg: successColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Key Points
                  Text(
                    'Ý CHÍNH NỔI BẬT (${res.analyzedCount} tin)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: secondaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: res.keyPoints.isEmpty
                        ? Text(
                            'Chưa có nội dung nổi bật trong phạm vi tin nhắn này.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: secondaryText,
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < res.keyPoints.length; i++) ...[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '• ',
                                      style: TextStyle(
                                        color: primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        res.keyPoints[i],
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          height: 1.4,
                                          color: textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (i < res.keyPoints.length - 1)
                                  const SizedBox(height: 6),
                              ],
                            ],
                          ),
                  ),

                  // Action Items
                  if (res.actionItems.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'QUYẾT ĐỊNH & VIỆC CẦN LÀM',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final act in res.actionItems)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 15,
                                    color: successColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      act,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  // Extracted Schedules
                  if (res.schedules.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'LỊCH HẸN & DEADLINE PHÁT HIỆN ĐƯỢC',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final s in res.schedules)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.event_available_rounded,
                                size: 18,
                                color: primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${s.timeLabel} · ${s.sourceSender}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (_savedScheduleKeys
                                .contains('${s.title}:${s.timeLabel}'))
                              Text(
                                'Đã lưu',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: successColor,
                                ),
                              )
                            else
                              TextButton(
                                onPressed: () => _handleSaveSchedule(s),
                                style: TextButton.styleFrom(
                                  foregroundColor: primary,
                                  backgroundColor:
                                      primary.withValues(alpha: 0.12),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  shape: const StadiumBorder(),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text(
                                  'Lưu vào Lịch',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],

                  // Shared files & images summary
                  if (res.sharedFiles.isNotEmpty ||
                      res.sharedImagesCount > 0) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final f in res.sharedFiles)
                          _MetaBadge(
                            icon: Icons.description_outlined,
                            label: f,
                            bg: softFill,
                            fg: textPrimary,
                          ),
                        if (res.sharedImagesCount > 0)
                          _MetaBadge(
                            icon: Icons.image_outlined,
                            label: '${res.sharedImagesCount} ảnh đã gửi',
                            bg: softFill,
                            fg: textPrimary,
                          ),
                      ],
                    ),
                  ],

                  // Human-in-the-Loop Editable Summary
                  const SizedBox(height: 14),
                  Text(
                    'CHỈNH SỬA TRƯỚC KHI GHIM (HUMAN-IN-THE-LOOP)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: secondaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _editController,
                    maxLines: 5,
                    minLines: 3,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: textPrimary,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: surface,
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: borderColor),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final txt = _editController.text.trim();
                            if (txt.isEmpty) return;
                            await Clipboard.setData(ClipboardData(text: txt));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Đã sao chép bản tóm tắt'),
                                ),
                              );
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: textPrimary,
                            side: BorderSide(color: borderColor),
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: const Text(
                            'Sao chép',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _isPinning
                              ? null
                              : () async {
                                  final txt = _editController.text.trim();
                                  if (txt.isEmpty) return;
                                  setState(() => _isPinning = true);
                                  await widget.onPinSummary(txt);
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: primaryOnFill,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(Icons.push_pin_rounded, size: 17),
                          label: Text(
                            _isPinning ? 'Đang ghim...' : 'Ghim vào nhóm',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom Sheet kết quả quét chữ Google ML Kit OCR v2 từ ảnh trong Chat.
class ChatOcrResultSheet extends StatefulWidget {
  final OcrResult ocrResult;
  final Future<void> Function(String text) onSendToChat;

  const ChatOcrResultSheet({
    super.key,
    required this.ocrResult,
    required this.onSendToChat,
  });

  @override
  State<ChatOcrResultSheet> createState() => _ChatOcrResultSheetState();
}

class _ChatOcrResultSheetState extends State<ChatOcrResultSheet> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(
      text: widget.ocrResult.fullText.trim(),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: textPrimary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      Icons.document_scanner_outlined,
                      size: 22,
                      color: primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Chữ quét từ ảnh (ML Kit Offline)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                    ),
                    Material(
                      color: softFill,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => Navigator.of(context).pop(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Text(
                            'Đóng',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MetaBadge(
                      icon: Icons.offline_bolt_rounded,
                      label: 'Google ML Kit OCR v2 · 100% Offline',
                      bg: primary.withValues(alpha: 0.14),
                      fg: primary,
                    ),
                    _MetaBadge(
                      icon: Icons.speed_rounded,
                      label: '${widget.ocrResult.latencyMs} ms',
                      bg: softFill,
                      fg: textPrimary,
                    ),
                    _MetaBadge(
                      icon: Icons.view_agenda_outlined,
                      label: '${widget.ocrResult.blockCount} khối chữ',
                      bg: softFill,
                      fg: secondaryText,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _textController,
                  maxLines: 6,
                  minLines: 4,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Không nhận diện được chữ trong ảnh.',
                    filled: true,
                    fillColor: surface,
                    contentPadding: const EdgeInsets.all(12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final txt = _textController.text.trim();
                          if (txt.isEmpty) return;
                          await Clipboard.setData(ClipboardData(text: txt));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Đã sao chép văn bản OCR'),
                              ),
                            );
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textPrimary,
                          side: BorderSide(color: borderColor),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: const Text(
                          'Sao chép',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          final txt = _textController.text.trim();
                          if (txt.isEmpty) return;
                          await widget.onSendToChat(txt);
                          if (context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: primaryOnFill,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.send_rounded, size: 17),
                        label: const Text(
                          'Gửi vào chat',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScopePill extends StatelessWidget {
  final String label;
  final bool active;
  final Color surface;
  final Color textPrimary;
  final Color secondaryText;
  final VoidCallback onTap;

  const _ScopePill({
    required this.label,
    required this.active,
    required this.surface,
    required this.textPrimary,
    required this.secondaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: active ? surface : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            color: active ? textPrimary : secondaryText,
          ),
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  const _MetaBadge({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
