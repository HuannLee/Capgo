import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_entities.dart';
import '../controllers/community_controller.dart';

/// Khám phá sự kiện trường + Quét QR Check-in bằng ML Kit.
class CampusEventsScreen extends ConsumerWidget {
  const CampusEventsScreen({super.key});

  void _openQrCheckInSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QrCheckInSheet(
        onResult: (res) {
          if (!context.mounted) return;
          _showScanResult(context, res);
        },
      ),
    );
  }

  void _showScanResult(
    BuildContext context,
    ({String? error, EventRegistrationEntity? registration, int latencyMs}) res,
  ) {
    final ok = res.registration != null;
    final latencySuffix =
        res.latencyMs > 0 ? ' (ML Kit: ${res.latencyMs} ms)' : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? AppColors.success : AppColors.danger,
        content: Text(
          ok
              ? 'Check-in thành công cho ${res.registration!.fullName} (${res.registration!.studentCode})$latencySuffix'
              : '${res.error ?? 'Check-in thất bại.'}$latencySuffix',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;

    final state = ref.watch(campusEventsControllerProvider);
    final ctrl = ref.read(campusEventsControllerProvider.notifier);

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Sự kiện trường & Vé QR',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
        actions: [
          _HeaderCircleButton(
            tooltip: 'Quét QR Check-in (ML Kit)',
            icon: Icons.qr_code_scanner_rounded,
            surface: surface,
            borderColor: borderColor,
            iconColor: textPrimary,
            onTap: () => _openQrCheckInSheet(context),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Pill Search Bar
          TextField(
            style: TextStyle(fontSize: 13.5, color: textPrimary),
            decoration: InputDecoration(
              hintText: 'Tìm sự kiện, workshop, địa điểm...',
              hintStyle: TextStyle(color: hintText, fontSize: 13),
              filled: true,
              fillColor: softFill,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 19,
                color: hintText,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(
                  color: primary.withValues(alpha: 0.5),
                  width: 1.2,
                ),
              ),
            ),
            onChanged: (v) => ctrl.load(query: v),
          ),

          const SizedBox(height: 12),

          // Segmented Filter Bar
          _PillSegmentedBar<String>(
            currentValue: state.filter,
            items: const [
              ('for_you', 'Dành cho bạn'),
              ('upcoming', 'Sắp diễn ra'),
              ('free', 'Miễn phí'),
            ],
            trackColor: softFill,
            activeColor: surface,
            borderColor: borderColor,
            activeText: textPrimary,
            inactiveText: secondaryText,
            isDark: isDark,
            onSelect: (val) => ctrl.load(filter: val),
          ),

          if (state.lastScanLatencyMs != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.speed_rounded, size: 14, color: secondaryText),
                const SizedBox(width: 5),
                Text(
                  'Lần quét ML Kit gần nhất: ${state.lastScanLatencyMs} ms',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: secondaryText,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),

          if (state.isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: CircularProgressIndicator(color: primary),
              ),
            )
          else if (state.events.isEmpty)
            const EmptyStateView(
              icon: Icons.event_busy_outlined,
              title: 'Chưa có sự kiện phù hợp',
              subtitle: 'Thử bỏ bộ lọc hoặc tìm từ khóa khác nhé.',
            )
          else
            for (final ev in state.events)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _EventCard(
                  event: ev,
                  registration: state.registrationFor(ev.id),
                  isDark: isDark,
                  surface: surface,
                  softFill: softFill,
                  borderColor: borderColor,
                  primary: primary,
                  textPrimary: textPrimary,
                  secondaryText: secondaryText,
                  onTap: () => context.push('/community/events/${ev.id}'),
                ),
              ),
        ],
      ),
    );
  }
}

class _QrCheckInSheet extends ConsumerStatefulWidget {
  final void Function(
    ({String? error, EventRegistrationEntity? registration, int latencyMs}),
  ) onResult;

  const _QrCheckInSheet({required this.onResult});

  @override
  ConsumerState<_QrCheckInSheet> createState() => _QrCheckInSheetState();
}

class _QrCheckInSheetState extends ConsumerState<_QrCheckInSheet> {
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Check-in Vé Sự Kiện (Google ML Kit QR)',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Quét mã QR trên vé điện tử bằng On-Device AI hoặc nhập mã vé thủ công.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: secondaryText,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          final notifier = ref
                              .read(campusEventsControllerProvider.notifier);
                          Navigator.of(context).pop();
                          final res =
                              await notifier.scanAndCheckIn(ImageSource.camera);
                          widget.onResult(res);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: primaryOnFill,
                          minimumSize: const Size(0, 44),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.qr_code_scanner_rounded,
                            size: 18),
                        label: const Text(
                          'Quét Camera',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final notifier = ref
                              .read(campusEventsControllerProvider.notifier);
                          Navigator.of(context).pop();
                          final res = await notifier
                              .scanAndCheckIn(ImageSource.gallery);
                          widget.onResult(res);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textPrimary,
                          side: BorderSide(color: borderColor),
                          minimumSize: const Size(0, 44),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.photo_library_outlined,
                            size: 18),
                        label: const Text(
                          'Ảnh QR',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _codeCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Hoặc nhập mã vé thủ công',
                    hintText: 'CAPGO-EVT-...',
                    labelStyle: TextStyle(fontSize: 13, color: secondaryText),
                    filled: true,
                    fillColor: softFill,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () async {
                      final code = _codeCtrl.text.trim();
                      final notifier =
                          ref.read(campusEventsControllerProvider.notifier);
                      Navigator.of(context).pop();
                      final res = await notifier.checkInByCode(code);
                      widget.onResult(
                        (
                          error: res.error,
                          registration: res.registration,
                          latencyMs: 0,
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: primary,
                      side: BorderSide(color: primary.withValues(alpha: 0.5)),
                      minimumSize: const Size(double.infinity, 44),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Xác nhận Check-in mã vé',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final CampusEventEntity event;
  final EventRegistrationEntity? registration;
  final bool isDark;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color textPrimary;
  final Color secondaryText;
  final VoidCallback onTap;

  const _EventCard({
    required this.event,
    this.registration,
    required this.isDark,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.textPrimary,
    required this.secondaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd/MM · HH:mm').format(event.eventDate);
    final successBg = isDark
        ? AppColors.success.withValues(alpha: 0.22)
        : AppColors.successSurface;
    final successFg = isDark ? const Color(0xFFAEC493) : AppColors.success;

    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      event.category,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (registration != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: successBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        registration!.checkedIn ? 'Đã Check-in' : 'Đã có vé QR',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: successFg,
                        ),
                      ),
                    )
                  else
                    Text(
                      'Còn ${event.remainingSlots} chỗ',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: secondaryText,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                event.title,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: secondaryText,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '$dateStr – ${event.endTime} · ${event.location}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: secondaryText),
                    ),
                  ),
                ],
              ),
              if (event.perks.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final perk in event.perks)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: softFill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          perk,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: textPrimary,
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
    );
  }
}

/// Chi tiết sự kiện + Đăng ký + Vé điện tử QR Code.
class EventDetailScreen extends ConsumerStatefulWidget {
  final String eventId;
  const EventDetailScreen({super.key, required this.eventId});

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  final _nameCtrl = TextEditingController();
  final _mssvCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  String _ticketType = 'student';
  bool _prefilled = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mssvCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    required Color fillColor,
    required Color borderColor,
    required Color primary,
    required Color secondaryText,
  }) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: TextStyle(fontSize: 13, color: secondaryText),
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    );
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

    final user = ref.watch(authControllerProvider).user;
    if (!_prefilled && user != null) {
      _nameCtrl.text = user.fullName;
      _mssvCtrl.text = user.studentId;
      _emailCtrl.text = user.email;
      _prefilled = true;
    }

    final eventsState = ref.watch(campusEventsControllerProvider);
    final events = eventsState.events;
    final event = events.firstWhere(
      (e) => e.id == widget.eventId,
      orElse: () => CampusEventEntity(
        id: widget.eventId,
        title: 'Sự kiện VKU CapGo',
        category: 'WORKSHOP',
        description: 'Sự kiện dành cho sinh viên VKU.',
        speaker: 'Giảng viên & CLB',
        eventDate: DateTime.now().add(const Duration(days: 2)),
        endTime: '17:00',
        location: 'Hội trường A',
        capacity: 100,
        remainingSlots: 30,
      ),
    );
    final registration = eventsState.registrationFor(event.id);
    final dateStr = DateFormat('EEEE, dd/MM/yyyy · HH:mm', 'vi').format(
      event.eventDate,
    );

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Chi tiết sự kiện',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Event Hero Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: warmFill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: isDark ? 0.2 : 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    event.category,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  event.title,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _MetaInfoRow(
                  icon: Icons.calendar_today_outlined,
                  text: 'Thời gian: $dateStr – ${event.endTime}',
                  iconColor: primary,
                  textColor: textPrimary,
                ),
                const SizedBox(height: 6),
                _MetaInfoRow(
                  icon: Icons.location_on_outlined,
                  text: 'Địa điểm: ${event.location}',
                  iconColor: primary,
                  textColor: secondaryText,
                ),
                const SizedBox(height: 6),
                _MetaInfoRow(
                  icon: Icons.record_voice_over_outlined,
                  text: 'Diễn giả: ${event.speaker}',
                  iconColor: primary,
                  textColor: secondaryText,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Content & Perks Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nội dung & Quyền lợi',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  event.description,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.48,
                    color: secondaryText,
                  ),
                ),
                if (event.perks.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final perk in event.perks)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: softFill,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: borderColor),
                          ),
                          child: Text(
                            perk,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          // QR Ticket or Registration Form
          if (registration != null)
            _QrTicketCard(
              event: event,
              registration: registration,
              isDark: isDark,
              surface: surface,
              borderColor: borderColor,
              primary: primary,
              textPrimary: textPrimary,
              secondaryText: secondaryText,
              onQuickCheckIn: () async {
                final res = await ref
                    .read(campusEventsControllerProvider.notifier)
                    .checkInByCode(registration.qrCode);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: res.registration != null
                        ? AppColors.success
                        : AppColors.danger,
                    content: Text(
                      res.registration != null
                          ? 'Đã check-in thành công vé ${registration.qrCode}!'
                          : (res.error ?? 'Check-in thất bại'),
                    ),
                  ),
                );
              },
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Đăng ký nhận Vé điện tử QR',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nameCtrl,
                    style: TextStyle(fontSize: 14, color: textPrimary),
                    decoration: _fieldDecoration(
                      labelText: 'Họ và tên *',
                      fillColor: softFill,
                      borderColor: borderColor,
                      primary: primary,
                      secondaryText: secondaryText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _mssvCtrl,
                    style: TextStyle(fontSize: 14, color: textPrimary),
                    decoration: _fieldDecoration(
                      labelText: 'Mã sinh viên *',
                      fillColor: softFill,
                      borderColor: borderColor,
                      primary: primary,
                      secondaryText: secondaryText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    style: TextStyle(fontSize: 14, color: textPrimary),
                    decoration: _fieldDecoration(
                      labelText: 'Email nhận vé *',
                      fillColor: softFill,
                      borderColor: borderColor,
                      primary: primary,
                      secondaryText: secondaryText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Loại vé',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _PillSegmentedBar<String>(
                    currentValue: _ticketType,
                    items: const [
                      ('student', 'Sinh viên (Miễn phí)'),
                      ('guest', 'Khách mời'),
                    ],
                    trackColor: softFill,
                    activeColor: surface,
                    borderColor: borderColor,
                    activeText: textPrimary,
                    inactiveText: secondaryText,
                    isDark: isDark,
                    onSelect: (val) => setState(() => _ticketType = val),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final res = await ref
                            .read(campusEventsControllerProvider.notifier)
                            .register(
                              eventId: event.id,
                              userId: user?.id ?? 'local-user',
                              fullName: _nameCtrl.text,
                              studentCode: _mssvCtrl.text,
                              email: _emailCtrl.text,
                              ticketType: _ticketType,
                            );
                        if (!context.mounted) return;
                        if (res.error != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(res.error!),
                              backgroundColor: AppColors.danger,
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: AppColors.success,
                              content:
                                  Text('Đã xuất vé QR điện tử thành công!'),
                            ),
                          );
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: primaryOnFill,
                        minimumSize: const Size(double.infinity, 48),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 20),
                      label: const Text(
                        'Xác nhận đăng ký & Tạo vé QR',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Vé điện tử QR Code thật (`qr_flutter`).
class _QrTicketCard extends StatelessWidget {
  final CampusEventEntity event;
  final EventRegistrationEntity registration;
  final bool isDark;
  final Color surface;
  final Color borderColor;
  final Color primary;
  final Color textPrimary;
  final Color secondaryText;
  final VoidCallback onQuickCheckIn;

  const _QrTicketCard({
    required this.event,
    required this.registration,
    required this.isDark,
    required this.surface,
    required this.borderColor,
    required this.primary,
    required this.textPrimary,
    required this.secondaryText,
    required this.onQuickCheckIn,
  });

  @override
  Widget build(BuildContext context) {
    final successBg = isDark
        ? AppColors.success.withValues(alpha: 0.22)
        : AppColors.successSurface;
    final successFg = isDark ? const Color(0xFFAEC493) : AppColors.success;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Vé điện tử QR Code',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: registration.checkedIn
                      ? successBg
                      : primary.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  registration.checkedIn ? 'Đã Check-in' : 'Sẵn sàng Check-in',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: registration.checkedIn ? successFg : primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Giữ nền trắng cho QR để máy quét đọc ổn định trên cả Light & Dark Mode
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: QrImageView(
              data: registration.qrCode,
              version: QrVersions.auto,
              size: 190,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          SelectableText(
            registration.qrCode,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${registration.fullName} · ${registration.studentCode} · ${registration.ticketType == 'student' ? 'Vé Sinh viên' : 'Vé Khách mời'}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: secondaryText),
          ),
          if (!registration.checkedIn) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onQuickCheckIn,
                style: OutlinedButton.styleFrom(
                  foregroundColor: primary,
                  side: BorderSide(color: primary.withValues(alpha: 0.5)),
                  minimumSize: const Size(double.infinity, 44),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.verified_outlined, size: 18),
                label: const Text(
                  'Mô phỏng quét Check-in bằng vé này',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color surface;
  final Color borderColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _HeaderCircleButton({
    required this.tooltip,
    required this.icon,
    required this.surface,
    required this.borderColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: surface,
        shape: CircleBorder(
          side: BorderSide(color: borderColor, width: 1),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _PillSegmentedBar<T> extends StatelessWidget {
  final T currentValue;
  final List<(T, String)> items;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<T> onSelect;

  const _PillSegmentedBar({
    required this.currentValue,
    required this.items,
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
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        children: items.map((entry) {
          final active = currentValue == entry.$1;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(entry.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 8,
                ),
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
                  entry.$2,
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
    );
  }
}

class _MetaInfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color iconColor;
  final Color textColor;

  const _MetaInfoRow({
    required this.icon,
    required this.text,
    required this.iconColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: iconColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, height: 1.35, color: textColor),
          ),
        ),
      ],
    );
  }
}