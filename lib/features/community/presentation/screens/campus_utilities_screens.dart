import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/community_entities.dart';
import '../controllers/community_controller.dart';

/// Bản đồ khuôn viên trường VKU tương tác bằng CustomPainter + InteractiveViewer.
class CampusMapScreen extends ConsumerWidget {
  const CampusMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final state = ref.watch(campusUtilitiesControllerProvider);
    final ctrl = ref.read(campusUtilitiesControllerProvider.notifier);
    final selected = state.selectedLocation;

    const zones = [
      ('all', 'Tất cả'),
      ('academic', 'Khu học tập'),
      ('service', 'Dịch vụ'),
      ('parking', 'Bãi xe'),
    ];

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Bản đồ khuôn viên VKU',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          // Pill Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: TextField(
              style: TextStyle(fontSize: 13.5, color: textPrimary),
              decoration: InputDecoration(
                hintText: 'Tìm tòa nhà, phòng học, bãi xe...',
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
              onChanged: (v) => ctrl.filterLocations(query: v),
            ),
          ),

          // Zone Pill Filter Bar
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: zones.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final entry = zones[i];
                final active = state.zone == entry.$1;
                return GestureDetector(
                  onTap: () => ctrl.filterLocations(zone: entry.$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: active ? primary : softFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: active ? primary : borderColor,
                        width: 0.9,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      entry.$2,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                        color: active ? primaryOnFill : secondaryText,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 14),

          // Interactive Campus Map
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 260,
                decoration: BoxDecoration(
                  color: softFill,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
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
                            painter: _VkuCampusMapPainter(isDark: isDark),
                          ),
                          for (final loc in state.locations)
                            Positioned(
                              left: (loc.mapX * w) - 42,
                              top: (loc.mapY * h) - 20,
                              child: GestureDetector(
                                onTap: () => ctrl.selectLocation(loc),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected?.id == loc.id
                                        ? primary
                                        : surface,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: selected?.id == loc.id
                                          ? primary
                                          : borderColor,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: isDark ? 0.35 : 0.12,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.location_on_rounded,
                                        size: 14,
                                        color: selected?.id == loc.id
                                            ? primaryOnFill
                                            : primary,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        loc.buildingCode,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: selected?.id == loc.id
                                              ? primaryOnFill
                                              : textPrimary,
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
          ),

          // Selected Location Detail Card
          if (selected != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: warmFill,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: borderColor),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.place_outlined,
                            size: 18,
                            color: primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            selected.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      selected.description,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Giờ mở cửa: ${selected.operatingHours} · ${selected.floorInfo}',
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/community/rooms'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textPrimary,
                          backgroundColor: surface,
                          side: BorderSide(color: borderColor),
                          minimumSize: const Size(double.infinity, 42),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.meeting_room_outlined, size: 18),
                        label: const Text(
                          'Đặt phòng tự học tại trường',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // All Locations List
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
            child: Text(
              'Tất cả địa điểm',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
          ),
          for (var i = 0; i < state.locations.length; i++) ...[
            InkWell(
              onTap: () => ctrl.selectLocation(state.locations[i]),
              child: Container(
                color: selected?.id == state.locations[i].id
                    ? primary.withValues(alpha: isDark ? 0.14 : 0.08)
                    : null,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: softFill,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: borderColor, width: 0.8),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        switch (state.locations[i].zone) {
                          'parking' => Icons.local_parking_rounded,
                          'service' => Icons.local_cafe_outlined,
                          _ => Icons.school_outlined,
                        },
                        size: 19,
                        color: primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.locations[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${state.locations[i].floorInfo} · ${state.locations[i].operatingHours}',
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
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: softFill,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        state.locations[i].buildingCode,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (i < state.locations.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                indent: 66,
                endIndent: 16,
                color: dividerColor,
              ),
          ],
        ],
      ),
    );
  }
}

class _VkuCampusMapPainter extends CustomPainter {
  final bool isDark;

  const _VkuCampusMapPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF211C17) : const Color(0xFFF6EFE5);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Đường nội bộ khuôn viên VKU
    final roadPaint = Paint()
      ..color = isDark ? const Color(0xFF342C24) : const Color(0xFFE7DAC8)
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
    final greenPaint = Paint()
      ..color = isDark
          ? AppColors.success.withValues(alpha: 0.22)
          : AppColors.successSurface;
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
      ..color = isDark
          ? AppColors.darkSurfaceElevated
          : AppColors.creamHighlight.withValues(alpha: 0.7)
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
  bool shouldRepaint(covariant _VkuCampusMapPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

/// Đặt phòng tự học & thảo luận nhóm.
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
    StudyRoomEntity room,
    String dateIso,
    String timeSlot,
  ) {
    showDialog<void>(
      context: context,
      builder: (_) => _ConfirmBookingDialog(
        room: room,
        dateIso: dateIso,
        timeSlot: timeSlot,
        onBooked: (err) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor:
                  err == null ? AppColors.success : AppColors.danger,
              content: Text(err ?? 'Đã đặt ${room.name} thành công!'),
            ),
          );
        },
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
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final state = ref.watch(campusUtilitiesControllerProvider);
    final ctrl = ref.read(campusUtilitiesControllerProvider.notifier);
    final nextDays = List.generate(
      5,
      (i) => DateTime.now().add(Duration(days: i)),
    );

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Đặt phòng tự học VKU',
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
          Text(
            'Chọn ngày sử dụng',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: nextDays.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final d = nextDays[i];
                final iso = DateFormat('yyyy-MM-dd').format(d);
                final active = state.selectedDateIso == iso;
                return GestureDetector(
                  onTap: () => ctrl.selectBookingDate(iso),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: active ? primary : softFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: active ? primary : borderColor,
                        width: 0.9,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      DateFormat('dd/MM (E)', 'vi').format(d),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                        color: active ? primaryOnFill : secondaryText,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),
          Text(
            'Khung giờ trống',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in _timeSlots)
                GestureDetector(
                  onTap: () => ctrl.selectTimeSlot(slot),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color:
                          state.selectedTimeSlot == slot ? primary : softFill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: state.selectedTimeSlot == slot
                            ? primary
                            : borderColor,
                        width: 0.9,
                      ),
                    ),
                    child: Text(
                      slot,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: state.selectedTimeSlot == slot
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: state.selectedTimeSlot == slot
                            ? primaryOnFill
                            : secondaryText,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 18),
          Text(
            'Danh sách phòng tự học',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          for (final room in state.studyRooms)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            room.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: primary.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            room.capacityRange,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      room.building,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final f in room.facilities)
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
                              f,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: textPrimary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => _openConfirmDialog(
                          context,
                          room,
                          state.selectedDateIso,
                          state.selectedTimeSlot,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: primaryOnFill,
                          minimumSize: const Size(double.infinity, 44),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Đặt phòng khung giờ này',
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

          if (state.bookings.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Lịch đặt phòng của bạn',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            for (final b in state.bookings)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: warmFill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.roomName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${b.bookingDate} · ${b.timeSlot} · ${b.purpose}',
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => ctrl.cancelBooking(b.id),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        child: const Text(
                          'Hủy',
                          style: TextStyle(fontWeight: FontWeight.w700),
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

class _ConfirmBookingDialog extends ConsumerStatefulWidget {
  final StudyRoomEntity room;
  final String dateIso;
  final String timeSlot;
  final ValueChanged<String?> onBooked;

  const _ConfirmBookingDialog({
    required this.room,
    required this.dateIso,
    required this.timeSlot,
    required this.onBooked,
  });

  @override
  ConsumerState<_ConfirmBookingDialog> createState() =>
      _ConfirmBookingDialogState();
}

class _ConfirmBookingDialogState extends ConsumerState<_ConfirmBookingDialog> {
  final _purposeCtrl = TextEditingController(text: 'Học nhóm dự án CapGo');

  @override
  void dispose() {
    _purposeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return AlertDialog(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor),
      ),
      title: Text(
        'Xác nhận đặt ${widget.room.name}',
        style: TextStyle(
          fontSize: 16.5,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.room.building} · Ngày ${widget.dateIso} · ${widget.timeSlot}',
              style: TextStyle(fontSize: 12.5, color: secondaryText),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _purposeCtrl,
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: const InputDecoration(labelText: 'Mục đích sử dụng'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: secondaryText),
          child: const Text(
            'Hủy',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        FilledButton(
          onPressed: () async {
            final user = ref.read(authControllerProvider).user;
            final err = await ref
                .read(campusUtilitiesControllerProvider.notifier)
                .bookRoom(
                  room: widget.room,
                  userId: user?.id ?? 'local-user',
                  purpose: _purposeCtrl.text,
                );
            if (!context.mounted) return;
            Navigator.of(context).pop();
            widget.onBooked(err);
          },
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: primaryOnFill,
            minimumSize: const Size(100, 40),
            shape: const StadiumBorder(),
          ),
          child: const Text(
            'Đặt chỗ',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Bảng tin Đồ thất lạc trong khuôn viên.
class LostFoundScreen extends ConsumerWidget {
  const LostFoundScreen({super.key});

  void _openCreateModal(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateLostFoundSheet(),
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
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final successBg = isDark
        ? AppColors.success.withValues(alpha: 0.22)
        : AppColors.successSurface;
    final successFg = isDark ? const Color(0xFFAEC493) : AppColors.success;

    final state = ref.watch(campusUtilitiesControllerProvider);
    final ctrl = ref.read(campusUtilitiesControllerProvider.notifier);

    const filterItems = [
      ('all', 'Tất cả'),
      ('lost', 'Đồ bị mất'),
      ('found', 'Đồ tìm thấy'),
    ];

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Đồ thất lạc VKU',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primary,
        foregroundColor: primaryOnFill,
        elevation: 2,
        shape: const StadiumBorder(),
        onPressed: () => _openCreateModal(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Đăng tin',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
        children: [
          // Pill Search Field
          TextField(
            style: TextStyle(fontSize: 13.5, color: textPrimary),
            decoration: InputDecoration(
              hintText: 'Tìm theo tên đồ vật hoặc khu vực...',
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
            onChanged: (v) => ctrl.filterLostFound(query: v),
          ),

          const SizedBox(height: 12),

          // Segmented Filter Bar
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: softFill,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderColor, width: 0.8),
            ),
            child: Row(
              children: filterItems.map((entry) {
                final active = state.lostFoundFilter == entry.$1;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => ctrl.filterLostFound(itemType: entry.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: active ? surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.28 : 0.07,
                                  ),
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
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w600,
                          color: active ? textPrimary : secondaryText,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 16),

          if (state.lostFoundItems.isEmpty)
            const EmptyStateView(
              icon: Icons.inventory_2_outlined,
              title: 'Chưa có tin đồ thất lạc',
              subtitle:
                  'Bấm nút Đăng tin bên dưới nếu bạn cần tìm hoặc trả đồ.',
            )
          else
            for (final item in state.lostFoundItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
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
                              color: item.isResolved || item.itemType == 'found'
                                  ? successBg
                                  : AppColors.danger.withValues(
                                      alpha: isDark ? 0.22 : 0.12,
                                    ),
                              borderRadius: BorderRadius.circular(999),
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
                                color:
                                    item.isResolved || item.itemType == 'found'
                                        ? successFg
                                        : AppColors.danger,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            DateFormat('dd/MM HH:mm').format(item.occurredAt),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.location} · ${item.authorName}',
                        style: TextStyle(
                          fontSize: 12,
                          color: secondaryText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.description,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: textPrimary,
                        ),
                      ),
                      if (item.imageUrl != null &&
                          item.imageUrl!.trim().isNotEmpty &&
                          capGoImageProvider(item.imageUrl) != null) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: capGoImage(
                            item.imageUrl!,
                            height: 148,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () =>
                                ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Đã mở kênh liên hệ với ${item.authorName}.',
                                ),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: textPrimary,
                              side: BorderSide(color: borderColor),
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'Liên hệ',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (!item.isResolved)
                            TextButton(
                              onPressed: () =>
                                  ctrl.markLostFoundResolved(item.id),
                              style: TextButton.styleFrom(
                                foregroundColor: primary,
                                minimumSize: const Size(0, 38),
                              ),
                              child: const Text(
                                'Đánh dấu đã nhận',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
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

class _CreateLostFoundSheet extends ConsumerStatefulWidget {
  const _CreateLostFoundSheet();

  @override
  ConsumerState<_CreateLostFoundSheet> createState() =>
      _CreateLostFoundSheetState();
}

class _CreateLostFoundSheetState extends ConsumerState<_CreateLostFoundSheet> {
  final _titleCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _itemType = 'lost';
  String? _imagePath;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    required Color fillColor,
    required Color borderColor,
    required Color primary,
    required Color secondaryText,
    String? hintText,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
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

    const types = [
      ('lost', 'Báo mất đồ'),
      ('found', 'Nhặt được đồ'),
    ];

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
                  'Đăng tin Đồ thất lạc',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor, width: 0.8),
                  ),
                  child: Row(
                    children: types.map((entry) {
                      final active = _itemType == entry.$1;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _itemType = entry.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? surface : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: active
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: isDark ? 0.28 : 0.07,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 1),
                                      ),
                                    ]
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              entry.$2,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight:
                                    active ? FontWeight.w700 : FontWeight.w600,
                                color: active ? textPrimary : secondaryText,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _titleCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Tên đồ vật *',
                    hintText: 'Ví dụ: Chìa khóa xe Vision, Thẻ SV...',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _locationCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Địa điểm *',
                    hintText: 'Ví dụ: Phòng K-102 hoặc Căn tin VKU',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descCtrl,
                  maxLines: 2,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Mô tả nhận dạng *',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final img = await ImagePicker()
                          .pickImage(source: ImageSource.gallery);
                      if (img != null) {
                        setState(() => _imagePath = img.path);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(color: borderColor),
                      minimumSize: const Size(double.infinity, 44),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(
                      _imagePath == null
                          ? 'Đính kèm ảnh đồ vật'
                          : 'Đã chọn 1 ảnh minh họa',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final user = ref.read(authControllerProvider).user;
                      final err = await ref
                          .read(campusUtilitiesControllerProvider.notifier)
                          .createLostFound(
                            userId: user?.id ?? 'local-user',
                            authorName: user?.fullName ?? 'Nguyễn An',
                            itemType: _itemType,
                            title: _titleCtrl.text,
                            location: _locationCtrl.text,
                            description: _descCtrl.text,
                            imageUrl: _imagePath,
                          );
                      if (!context.mounted) return;
                      if (err != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(err),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                        return;
                      }
                      Navigator.of(context).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: primaryOnFill,
                      minimumSize: const Size(double.infinity, 48),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Đăng tin ngay',
                      style: TextStyle(
                        fontSize: 14,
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