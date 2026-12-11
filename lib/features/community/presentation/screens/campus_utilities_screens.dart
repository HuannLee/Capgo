import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_entities.dart';
import '../controllers/community_controller.dart';

/// Màn hình 04.09 - Bản đồ khuôn viên trường VKU tương tác bằng CustomPainter + InteractiveViewer.
class CampusMapScreen extends ConsumerWidget {
  const CampusMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(campusUtilitiesControllerProvider);
    final ctrl = ref.read(campusUtilitiesControllerProvider.notifier);
    final selected = state.selectedLocation;

    return Scaffold(
      appBar: AppBar(title: const Text('Bản đồ khuôn viên VKU')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm tòa nhà, phòng học, bãi xe...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => ctrl.filterLocations(query: v),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Tất cả'),
                  selected: state.zone == 'all',
                  onSelected: (_) => ctrl.filterLocations(zone: 'all'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Khu học tập'),
                  selected: state.zone == 'academic',
                  onSelected: (_) => ctrl.filterLocations(zone: 'academic'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Dịch vụ'),
                  selected: state.zone == 'service',
                  onSelected: (_) => ctrl.filterLocations(zone: 'service'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Bãi xe'),
                  selected: state.zone == 'parking',
                  onSelected: (_) => ctrl.filterLocations(zone: 'parking'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Bản đồ tương tác phóng to/thu nhỏ
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 260,
              decoration: BoxDecoration(
                color: AppColors.bgSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: InteractiveViewer(
                minScale: 0.9,
                maxScale: 2.5,
                child: LayoutBuilder(
                  builder: (_, constraints) {
                    final w = constraints.maxWidth;
                    final h = constraints.maxHeight;
                    return Stack(
                      children: [
                        CustomPaint(
                          size: Size(w, h),
                          painter: _VkuCampusMapPainter(),
                        ),
                        for (final loc in state.locations)
                          Positioned(
                            left: (loc.mapX * w) - 42,
                            top: (loc.mapY * h) - 20,
                            child: GestureDetector(
                              onTap: () => ctrl.selectLocation(loc),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: selected?.id == loc.id
                                      ? AppColors.primary
                                      : AppColors.bgWhite,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected?.id == loc.id
                                        ? AppColors.primaryPressed
                                        : AppColors.border,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black12,
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.location_on,
                                      size: 14,
                                      color: selected?.id == loc.id
                                          ? Colors.white
                                          : AppColors.primary,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      loc.buildingCode,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: selected?.id == loc.id
                                            ? Colors.white
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (selected != null)
            PaperCard(
              backgroundColor: AppColors.bgWarm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          selected.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    selected.description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Giờ mở cửa: ${selected.operatingHours} · ${selected.floorInfo}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/community/rooms'),
                    icon: const Icon(Icons.meeting_room_outlined, size: 18),
                    label: const Text('Đặt phòng tự học tại trường'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          const Text(
            'Tất cả địa điểm',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final loc in state.locations)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PaperCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onTap: () => ctrl.selectLocation(loc),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.bgWarm,
                      child: Icon(
                        switch (loc.zone) {
                          'parking' => Icons.local_parking,
                          'service' => Icons.local_cafe_outlined,
                          _ => Icons.school_outlined,
                        },
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '${loc.floorInfo} · ${loc.operatingHours}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _VkuCampusMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFF6EFE5);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Đường nội bộ khuôn viên VKU
    final roadPaint = Paint()
      ..color = const Color(0xFFE7DAC8)
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(0, size.height * 0.44),
      Offset(size.width, size.height * 0.44),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.50, 0),
      Offset(size.width * 0.50, size.height),
      roadPaint,
    );

    // Thảm xanh sân trường trung tâm
    final greenPaint = Paint()..color = AppColors.successSurface;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width * 0.50, size.height * 0.50),
          width: size.width * 0.36,
          height: size.height * 0.24,
        ),
        const Radius.circular(18),
      ),
      greenPaint,
    );

    // Khối tòa nhà minh họa
    final blockPaint = Paint()
      ..color = AppColors.creamHighlight.withValues(alpha: 0.7)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.14, size.height * 0.14, 78, 44),
        const Radius.circular(8),
      ),
      blockPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.62, size.height * 0.16, 84, 44),
        const Radius.circular(8),
      ),
      blockPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Màn hình 04.10 / 04.10a - Đặt phòng tự học & thảo luận nhóm.
class StudyRoomBookingScreen extends ConsumerWidget {
  const StudyRoomBookingScreen({super.key});

  static const _timeSlots = [
    '07:30 – 09:00',
    '09:00 – 11:00',
    '13:30 – 15:30',
    '15:30 – 17:30',
    '18:00 – 20:00',
  ];

  void _openConfirmDialog(
    BuildContext context,
    WidgetRef ref,
    StudyRoomEntity room,
    String dateIso,
    String timeSlot,
  ) {
    final purposeCtrl = TextEditingController(text: 'Học nhóm dự án CapGo');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgMain,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Xác nhận đặt ${room.name}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${room.building} · Ngày $dateIso · $timeSlot',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: purposeCtrl,
              decoration: const InputDecoration(labelText: 'Mục đích sử dụng'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final user = ref.read(authControllerProvider).user;
              final err = await ref
                  .read(campusUtilitiesControllerProvider.notifier)
                  .bookRoom(
                    room: room,
                    userId: user?.id ?? 'local-user',
                    purpose: purposeCtrl.text,
                  );
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor:
                      err == null ? AppColors.success : AppColors.danger,
                  content: Text(
                    err ?? 'Đã đặt ${room.name} thành công!',
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
            child: const Text('Đặt chỗ'),
          ),
        ],
      ),
    ).whenComplete(purposeCtrl.dispose);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(campusUtilitiesControllerProvider);
    final ctrl = ref.read(campusUtilitiesControllerProvider.notifier);
    final nextDays = List.generate(
      5,
      (i) => DateTime.now().add(Duration(days: i)),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Đặt phòng tự học VKU')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Chọn ngày sử dụng',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final d in nextDays)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(DateFormat('dd/MM (E)', 'vi').format(d)),
                      selected: state.selectedDateIso ==
                          DateFormat('yyyy-MM-dd').format(d),
                      onSelected: (_) => ctrl.selectBookingDate(
                        DateFormat('yyyy-MM-dd').format(d),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Khung giờ trống',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final slot in _timeSlots)
                ChoiceChip(
                  label: Text(slot),
                  selected: state.selectedTimeSlot == slot,
                  onSelected: (_) => ctrl.selectTimeSlot(slot),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Danh sách phòng tự học',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final room in state.studyRooms)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            room.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          room.capacityRange,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      room.building,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final f in room.facilities)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.bgSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              f,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: () => _openConfirmDialog(
                        context,
                        ref,
                        room,
                        state.selectedDateIso,
                        state.selectedTimeSlot,
                      ),
                      child: const Text('Đặt phòng khung giờ này'),
                    ),
                  ],
                ),
              ),
            ),
          if (state.bookings.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Lịch đặt phòng của bạn',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final b in state.bookings)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PaperCard(
                  backgroundColor: AppColors.bgWarm,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.roomName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${b.bookingDate} · ${b.timeSlot} · ${b.purpose}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => ctrl.cancelBooking(b.id),
                        child: const Text(
                          'Hủy',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Màn hình 04.11 / 04.12 - Bảng tin Đồ thất lạc trong khuôn viên.
class LostFoundScreen extends ConsumerWidget {
  const LostFoundScreen({super.key});

  void _openCreateModal(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var itemType = 'lost';
    String? imagePath;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgMain,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Đăng tin Đồ thất lạc',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Báo mất đồ'),
                      selected: itemType == 'lost',
                      onSelected: (_) => setModalState(() => itemType = 'lost'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Nhặt được đồ'),
                      selected: itemType == 'found',
                      onSelected: (_) =>
                          setModalState(() => itemType = 'found'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên đồ vật *',
                    hintText: 'Ví dụ: Chìa khóa xe Vision, Thẻ SV...',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: locationCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Địa điểm *',
                    hintText: 'Ví dụ: Phòng K-102 hoặc Căn tin VKU',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả nhận dạng *',
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final img = await ImagePicker()
                        .pickImage(source: ImageSource.gallery);
                    if (img != null) {
                      setModalState(() => imagePath = img.path);
                    }
                  },
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: Text(
                    imagePath == null
                        ? 'Đính kèm ảnh đồ vật'
                        : 'Đã chọn 1 ảnh minh họa',
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final user = ref.read(authControllerProvider).user;
                    final err = await ref
                        .read(campusUtilitiesControllerProvider.notifier)
                        .createLostFound(
                          userId: user?.id ?? 'local-user',
                          authorName: user?.fullName ?? 'Nguyễn An',
                          itemType: itemType,
                          title: titleCtrl.text,
                          location: locationCtrl.text,
                          description: descCtrl.text,
                          imageUrl: imagePath,
                        );
                    if (!ctx.mounted) return;
                    if (err != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(err),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                      return;
                    }
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Đăng tin ngay'),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      titleCtrl.dispose();
      locationCtrl.dispose();
      descCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(campusUtilitiesControllerProvider);
    final ctrl = ref.read(campusUtilitiesControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Đồ thất lạc VKU')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openCreateModal(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Đăng tin'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm theo tên đồ vật hoặc khu vực...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => ctrl.filterLostFound(query: v),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ChoiceChip(
                label: const Text('Tất cả'),
                selected: state.lostFoundFilter == 'all',
                onSelected: (_) => ctrl.filterLostFound(itemType: 'all'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Đồ bị mất'),
                selected: state.lostFoundFilter == 'lost',
                onSelected: (_) => ctrl.filterLostFound(itemType: 'lost'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Đồ tìm thấy'),
                selected: state.lostFoundFilter == 'found',
                onSelected: (_) => ctrl.filterLostFound(itemType: 'found'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (state.lostFoundItems.isEmpty)
            const EmptyStateView(
              icon: Icons.inventory_2_outlined,
              title: 'Chưa có tin đồ thất lạc',
              subtitle: 'Bấm nút Đăng tin bên dưới nếu bạn cần tìm hoặc trả đồ.',
            )
          else
            for (final item in state.lostFoundItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PaperCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: item.isResolved
                                  ? AppColors.successSurface
                                  : (item.itemType == 'lost'
                                      ? AppColors.bgWarm
                                      : AppColors.successSurface),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.isResolved
                                  ? 'Đã giải quyết'
                                  : (item.itemType == 'lost'
                                      ? 'Báo mất'
                                      : 'Nhặt được'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: item.isResolved ||
                                        item.itemType == 'found'
                                    ? AppColors.success
                                    : AppColors.danger,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            DateFormat('dd/MM HH:mm').format(item.occurredAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.location} · ${item.authorName}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(item.description, style: const TextStyle(fontSize: 13)),
                      if (item.imageUrl != null &&
                          item.imageUrl!.trim().isNotEmpty &&
                          capGoImageProvider(item.imageUrl) != null) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: capGoImage(
                            item.imageUrl!,
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => ScaffoldMessenger.of(context)
                                .showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Đã mở kênh liên hệ với ${item.authorName}.',
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.chat_bubble_outline, size: 16),
                            label: const Text('Liên hệ'),
                          ),
                          const SizedBox(width: 8),
                          if (!item.isResolved)
                            TextButton(
                              onPressed: () =>
                                  ctrl.markLostFoundResolved(item.id),
                              child: const Text('Đánh dấu đã nhận'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
