import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_entities.dart';
import '../controllers/community_controller.dart';

/// Màn hình 04.05 - Khám phá sự kiện trường + Quét QR Check-in bằng ML Kit.
class CampusEventsScreen extends ConsumerWidget {
  const CampusEventsScreen({super.key});

  void _openQrCheckInSheet(BuildContext context, WidgetRef ref) {
    final codeCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgMain,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Check-in Vé Sự Kiện (Google ML Kit QR)',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Quét mã QR trên vé điện tử bằng On-Device AI hoặc nhập mã vé thủ công.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      final res = await ref
                          .read(campusEventsControllerProvider.notifier)
                          .scanAndCheckIn(ImageSource.camera);
                      if (!context.mounted) return;
                      _showScanResult(context, res);
                    },
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Quét Camera'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      final res = await ref
                          .read(campusEventsControllerProvider.notifier)
                          .scanAndCheckIn(ImageSource.gallery);
                      if (!context.mounted) return;
                      _showScanResult(context, res);
                    },
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Ảnh QR'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(
                labelText: 'Hoặc nhập mã vé thủ công',
                hintText: 'CAPGO-EVT-...',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () async {
                final code = codeCtrl.text.trim();
                Navigator.of(ctx).pop();
                final res = await ref
                    .read(campusEventsControllerProvider.notifier)
                    .checkInByCode(code);
                if (!context.mounted) return;
                _showScanResult(
                  context,
                  (error: res.error, registration: res.registration, latencyMs: 0),
                );
              },
              child: const Text('Xác nhận Check-in mã vé'),
            ),
          ],
        ),
      ),
    ).whenComplete(codeCtrl.dispose);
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
    final state = ref.watch(campusEventsControllerProvider);
    final ctrl = ref.read(campusEventsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sự kiện trường & Vé QR'),
        actions: [
          IconButton(
            tooltip: 'Quét QR Check-in (ML Kit)',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => _openQrCheckInSheet(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm sự kiện, workshop, địa điểm...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => ctrl.load(query: v),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Dành cho bạn'),
                  selected: state.filter == 'for_you',
                  onSelected: (_) => ctrl.load(filter: 'for_you'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Sắp diễn ra'),
                  selected: state.filter == 'upcoming',
                  onSelected: (_) => ctrl.load(filter: 'upcoming'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Miễn phí'),
                  selected: state.filter == 'free',
                  onSelected: (_) => ctrl.load(filter: 'free'),
                ),
              ],
            ),
          ),
          if (state.lastScanLatencyMs != null) ...[
            const SizedBox(height: 10),
            Text(
              'Lần quét ML Kit gần nhất: ${state.lastScanLatencyMs} ms',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (state.isLoading)
            const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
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
                  onTap: () => context.push('/community/events/${ev.id}'),
                ),
              ),
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final CampusEventEntity event;
  final EventRegistrationEntity? registration;
  final VoidCallback onTap;

  const _EventCard({
    required this.event,
    this.registration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd/MM · HH:mm').format(event.eventDate);
    return PaperCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.bgWarm,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  event.category,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const Spacer(),
              if (registration != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.successSurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    registration!.checkedIn ? 'Đã Check-in' : 'Đã có vé QR',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                )
              else
                Text(
                  'Còn ${event.remainingSlots} chỗ',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            event.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            '$dateStr – ${event.endTime} · ${event.location}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final perk in event.perks)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.bgSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    perk,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Màn hình 04.06 (Chi tiết sự kiện) + 04.07 (Đăng ký) + 04.08 (Vé điện tử QR Code).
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

  @override
  Widget build(BuildContext context) {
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
      appBar: AppBar(title: const Text('Chi tiết sự kiện')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            backgroundColor: AppColors.bgWarm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.category,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  event.title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Thời gian: $dateStr – ${event.endTime}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Địa điểm: ${event.location}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Diễn giả: ${event.speaker}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Nội dung & Quyền lợi',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  event.description,
                  style: const TextStyle(fontSize: 13, height: 1.45),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final perk in event.perks)
                      Chip(
                        label: Text(perk),
                        backgroundColor: AppColors.bgSoft,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (registration != null)
            _QrTicketCard(
              event: event,
              registration: registration,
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
            PaperCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Đăng ký nhận Vé điện tử QR (04.07)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Họ và tên *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _mssvCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Mã sinh viên *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration:
                        const InputDecoration(labelText: 'Email nhận vé *'),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Loại vé',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Sinh viên (Miễn phí)'),
                        selected: _ticketType == 'student',
                        onSelected: (_) =>
                            setState(() => _ticketType = 'student'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Khách mời'),
                        selected: _ticketType == 'guest',
                        onSelected: (_) =>
                            setState(() => _ticketType = 'guest'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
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
                            content: Text('Đã xuất vé QR điện tử thành công!'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.qr_code_2),
                    label: const Text('Xác nhận đăng ký & Tạo vé QR'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 04.08 - Vé điện tử QR Code thật (`qr_flutter`)
class _QrTicketCard extends StatelessWidget {
  final CampusEventEntity event;
  final EventRegistrationEntity registration;
  final VoidCallback onQuickCheckIn;

  const _QrTicketCard({
    required this.event,
    required this.registration,
    required this.onQuickCheckIn,
  });

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Vé điện tử QR Code (04.08)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: registration.checkedIn
                      ? AppColors.successSurface
                      : AppColors.bgWarm,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  registration.checkedIn ? 'Đã Check-in' : 'Sẵn sàng Check-in',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: registration.checkedIn
                        ? AppColors.success
                        : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: QrImageView(
              data: registration.qrCode,
              version: QrVersions.auto,
              size: 190,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          SelectableText(
            registration.qrCode,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${registration.fullName} · ${registration.studentCode} · ${registration.ticketType == 'student' ? 'Vé Sinh viên' : 'Vé Khách mời'}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          if (!registration.checkedIn)
            OutlinedButton.icon(
              onPressed: onQuickCheckIn,
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Mô phỏng quét Check-in bằng vé này'),
            ),
        ],
      ),
    );
  }
}
