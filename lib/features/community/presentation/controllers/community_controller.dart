import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/di/injection_container.dart';
import '../../data/datasources/qr_checkin_service.dart';
import '../../domain/entities/community_entities.dart';
import '../../domain/usecases/community_usecases.dart';

class CommunityState {
  final bool isLoading;
  final String category; // recommended | academic | hobby
  final String query;
  final List<CommunityEntity> communities;
  final Map<String, List<CommunityPostEntity>> postsByCommunity;

  const CommunityState({
    this.isLoading = false,
    this.category = 'recommended',
    this.query = '',
    this.communities = const [],
    this.postsByCommunity = const {},
  });

  CommunityState copyWith({
    bool? isLoading,
    String? category,
    String? query,
    List<CommunityEntity>? communities,
    Map<String, List<CommunityPostEntity>>? postsByCommunity,
  }) {
    return CommunityState(
      isLoading: isLoading ?? this.isLoading,
      category: category ?? this.category,
      query: query ?? this.query,
      communities: communities ?? this.communities,
      postsByCommunity: postsByCommunity ?? this.postsByCommunity,
    );
  }
}

class CommunityController extends Notifier<CommunityState> {
  @override
  CommunityState build() {
    Future.microtask(() => load(category: 'recommended'));
    return const CommunityState(isLoading: true);
  }

  Future<void> load({String? category, String? query}) async {
    final targetCategory = category ?? state.category;
    final targetQuery = query ?? state.query;
    if (!sl.isRegistered<ManageCommunitiesUseCase>()) {
      state = state.copyWith(
        isLoading: false,
        category: targetCategory,
        query: targetQuery,
      );
      return;
    }
    state = state.copyWith(
      isLoading: true,
      category: targetCategory,
      query: targetQuery,
    );
    final res = await sl<ManageCommunitiesUseCase>().getCommunities(
      category: targetCategory,
      query: targetQuery,
    );
    res.fold(
      (_) => state = state.copyWith(isLoading: false),
      (list) => state = state.copyWith(isLoading: false, communities: list),
    );
  }

  Future<void> loadPosts(String communityId) async {
    if (!sl.isRegistered<ManageCommunitiesUseCase>()) return;
    final res = await sl<ManageCommunitiesUseCase>().getPosts(communityId);
    res.fold((_) {}, (list) {
      state = state.copyWith(
        postsByCommunity: {...state.postsByCommunity, communityId: list},
      );
    });
  }

  Future<String?> createPost({
    required String communityId,
    required String authorName,
    required String content,
  }) async {
    final res = await sl<ManageCommunitiesUseCase>().createPost(
      communityId: communityId,
      authorName: authorName,
      content: content,
    );
    return res.fold(
      (f) => f.message,
      (created) async {
        final current = state.postsByCommunity[communityId] ?? const [];
        state = state.copyWith(
          postsByCommunity: {
            ...state.postsByCommunity,
            communityId: [created, ...current],
          },
        );
        await load();
        return null;
      },
    );
  }

  Future<String?> joinCommunity({
    required String communityId,
    required String userId,
    required String role,
    required String learningGoal,
    required String experience,
  }) async {
    final res = await sl<ManageCommunitiesUseCase>().joinCommunity(
      communityId: communityId,
      userId: userId,
      role: role,
      learningGoal: learningGoal,
      experience: experience,
    );
    return res.fold(
      (f) => f.message,
      (updated) {
        state = state.copyWith(
          communities: [
            for (final c in state.communities)
              c.id == communityId ? updated : c,
          ],
        );
        return null;
      },
    );
  }

  Future<String?> reportPost({
    required String reporterId,
    required String communityId,
    required String postId,
    required String reason,
    required String description,
    String? evidencePath,
    required bool hideFromReporter,
  }) async {
    final res = await sl<ManageCommunitiesUseCase>().reportContent(
      reporterId: reporterId,
      postId: postId,
      reason: reason,
      description: description,
      evidencePath: evidencePath,
      hideFromReporter: hideFromReporter,
    );
    return res.fold(
      (f) => f.message,
      (_) {
        if (hideFromReporter) {
          final current = state.postsByCommunity[communityId] ?? const [];
          state = state.copyWith(
            postsByCommunity: {
              ...state.postsByCommunity,
              communityId: current.where((p) => p.id != postId).toList(),
            },
          );
        }
        return null;
      },
    );
  }
}

final communityControllerProvider =
    NotifierProvider<CommunityController, CommunityState>(
  CommunityController.new,
);

class CampusEventsState {
  final bool isLoading;
  final String filter; // for_you | upcoming | free
  final String query;
  final List<CampusEventEntity> events;
  final List<EventRegistrationEntity> registrations;
  final int? lastScanLatencyMs;

  const CampusEventsState({
    this.isLoading = false,
    this.filter = 'for_you',
    this.query = '',
    this.events = const [],
    this.registrations = const [],
    this.lastScanLatencyMs,
  });

  EventRegistrationEntity? registrationFor(String eventId) {
    for (final r in registrations) {
      if (r.eventId == eventId) return r;
    }
    return null;
  }

  CampusEventsState copyWith({
    bool? isLoading,
    String? filter,
    String? query,
    List<CampusEventEntity>? events,
    List<EventRegistrationEntity>? registrations,
    int? lastScanLatencyMs,
  }) {
    return CampusEventsState(
      isLoading: isLoading ?? this.isLoading,
      filter: filter ?? this.filter,
      query: query ?? this.query,
      events: events ?? this.events,
      registrations: registrations ?? this.registrations,
      lastScanLatencyMs: lastScanLatencyMs ?? this.lastScanLatencyMs,
    );
  }
}

class CampusEventsController extends Notifier<CampusEventsState> {
  @override
  CampusEventsState build() {
    Future.microtask(() => load(filter: 'for_you'));
    return const CampusEventsState(isLoading: true);
  }

  Future<void> load({String? filter, String? query}) async {
    final targetFilter = filter ?? state.filter;
    final targetQuery = query ?? state.query;
    if (!sl.isRegistered<ManageEventsUseCase>()) {
      state = state.copyWith(
        isLoading: false,
        filter: targetFilter,
        query: targetQuery,
      );
      return;
    }
    state = state.copyWith(
      isLoading: true,
      filter: targetFilter,
      query: targetQuery,
    );
    final evRes = await sl<ManageEventsUseCase>().getEvents(
      filter: targetFilter,
      query: targetQuery,
    );
    final regRes = await sl<ManageEventsUseCase>().getMyRegistrations();
    state = state.copyWith(
      isLoading: false,
      events: evRes.fold((_) => const [], (e) => e),
      registrations: regRes.fold((_) => const [], (r) => r),
    );
  }

  Future<({String? error, EventRegistrationEntity? registration})> register({
    required String eventId,
    required String userId,
    required String fullName,
    required String studentCode,
    required String email,
    required String ticketType,
  }) async {
    final res = await sl<ManageEventsUseCase>().registerForEvent(
      eventId: eventId,
      userId: userId,
      fullName: fullName,
      studentCode: studentCode,
      email: email,
      ticketType: ticketType,
    );
    return res.fold(
      (f) => (error: f.message, registration: null),
      (reg) async {
        await load();
        return (error: null, registration: reg);
      },
    );
  }

  Future<({String? error, EventRegistrationEntity? registration})>
      checkInByCode(String qrCode) async {
    final res = await sl<ManageEventsUseCase>().checkInByQrCode(qrCode);
    return res.fold(
      (f) => (error: f.message, registration: null),
      (reg) async {
        await load();
        return (error: null, registration: reg);
      },
    );
  }

  Future<({String? error, EventRegistrationEntity? registration, int latencyMs})>
      scanAndCheckIn(ImageSource source) async {
    final service = sl<QrCheckInService>();
    final scan = await service.scanFromSource(source);
    state = state.copyWith(lastScanLatencyMs: scan.latencyMs);
    if (scan.code == null) {
      return (
        error: scan.error ?? 'Không đọc được mã QR.',
        registration: null,
        latencyMs: scan.latencyMs,
      );
    }
    final check = await checkInByCode(scan.code!);
    return (
      error: check.error,
      registration: check.registration,
      latencyMs: scan.latencyMs,
    );
  }
}

final campusEventsControllerProvider =
    NotifierProvider<CampusEventsController, CampusEventsState>(
  CampusEventsController.new,
);

class CampusUtilitiesState {
  final bool isLoading;
  final String zone; // all | academic | service | parking
  final String locationQuery;
  final List<CampusLocationEntity> locations;
  final CampusLocationEntity? selectedLocation;
  final List<StudyRoomEntity> studyRooms;
  final List<RoomBookingEntity> bookings;
  final String selectedDateIso;
  final String selectedTimeSlot;
  final String lostFoundFilter; // all | lost | found
  final String lostFoundQuery;
  final List<LostFoundItemEntity> lostFoundItems;

  const CampusUtilitiesState({
    this.isLoading = false,
    this.zone = 'all',
    this.locationQuery = '',
    this.locations = const [],
    this.selectedLocation,
    this.studyRooms = const [],
    this.bookings = const [],
    this.selectedDateIso = '',
    this.selectedTimeSlot = '09:00 – 11:00',
    this.lostFoundFilter = 'all',
    this.lostFoundQuery = '',
    this.lostFoundItems = const [],
  });

  CampusUtilitiesState copyWith({
    bool? isLoading,
    String? zone,
    String? locationQuery,
    List<CampusLocationEntity>? locations,
    CampusLocationEntity? selectedLocation,
    List<StudyRoomEntity>? studyRooms,
    List<RoomBookingEntity>? bookings,
    String? selectedDateIso,
    String? selectedTimeSlot,
    String? lostFoundFilter,
    String? lostFoundQuery,
    List<LostFoundItemEntity>? lostFoundItems,
  }) {
    return CampusUtilitiesState(
      isLoading: isLoading ?? this.isLoading,
      zone: zone ?? this.zone,
      locationQuery: locationQuery ?? this.locationQuery,
      locations: locations ?? this.locations,
      selectedLocation: selectedLocation ?? this.selectedLocation,
      studyRooms: studyRooms ?? this.studyRooms,
      bookings: bookings ?? this.bookings,
      selectedDateIso: selectedDateIso ?? this.selectedDateIso,
      selectedTimeSlot: selectedTimeSlot ?? this.selectedTimeSlot,
      lostFoundFilter: lostFoundFilter ?? this.lostFoundFilter,
      lostFoundQuery: lostFoundQuery ?? this.lostFoundQuery,
      lostFoundItems: lostFoundItems ?? this.lostFoundItems,
    );
  }
}

class CampusUtilitiesController extends Notifier<CampusUtilitiesState> {
  static String _todayIso() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  CampusUtilitiesState build() {
    final today = _todayIso();
    Future.microtask(loadAll);
    return CampusUtilitiesState(isLoading: true, selectedDateIso: today);
  }

  Future<void> loadAll() async {
    if (!sl.isRegistered<ManageCampusUtilitiesUseCase>()) {
      state = state.copyWith(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true);
    final uc = sl<ManageCampusUtilitiesUseCase>();
    final locRes = await uc.getLocations(
      zone: state.zone,
      query: state.locationQuery,
    );
    final roomRes = await uc.getStudyRooms();
    final bookRes = await uc.getBookings();
    final lfRes = await uc.getLostFound(
      itemType: state.lostFoundFilter,
      query: state.lostFoundQuery,
    );

    final locs = locRes.fold((_) => <CampusLocationEntity>[], (l) => l);
    state = state.copyWith(
      isLoading: false,
      locations: locs,
      selectedLocation: locs.isNotEmpty ? (state.selectedLocation ?? locs.first) : null,
      studyRooms: roomRes.fold((_) => const [], (r) => r),
      bookings: bookRes.fold((_) => const [], (b) => b),
      lostFoundItems: lfRes.fold((_) => const [], (i) => i),
    );
  }

  Future<void> filterLocations({String? zone, String? query}) async {
    final targetZone = zone ?? state.zone;
    final targetQuery = query ?? state.locationQuery;
    state = state.copyWith(zone: targetZone, locationQuery: targetQuery);
    if (!sl.isRegistered<ManageCampusUtilitiesUseCase>()) return;
    final res = await sl<ManageCampusUtilitiesUseCase>().getLocations(
      zone: targetZone,
      query: targetQuery,
    );
    res.fold((_) {}, (list) {
      state = state.copyWith(
        locations: list,
        selectedLocation: list.isNotEmpty ? list.first : null,
      );
    });
  }

  void selectLocation(CampusLocationEntity location) {
    state = state.copyWith(selectedLocation: location);
  }

  void selectBookingDate(String dateIso) {
    state = state.copyWith(selectedDateIso: dateIso);
  }

  void selectTimeSlot(String slot) {
    state = state.copyWith(selectedTimeSlot: slot);
  }

  Future<String?> bookRoom({
    required StudyRoomEntity room,
    required String userId,
    required String purpose,
  }) async {
    final res = await sl<ManageCampusUtilitiesUseCase>().bookStudyRoom(
      roomId: room.id,
      roomName: room.name,
      building: room.building,
      userId: userId,
      bookingDate: state.selectedDateIso,
      timeSlot: state.selectedTimeSlot,
      purpose: purpose,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadAll();
        return null;
      },
    );
  }

  Future<void> cancelBooking(String bookingId) async {
    await sl<ManageCampusUtilitiesUseCase>().cancelBooking(bookingId);
    await loadAll();
  }

  Future<void> filterLostFound({String? itemType, String? query}) async {
    final targetType = itemType ?? state.lostFoundFilter;
    final targetQuery = query ?? state.lostFoundQuery;
    state = state.copyWith(
      lostFoundFilter: targetType,
      lostFoundQuery: targetQuery,
    );
    if (!sl.isRegistered<ManageCampusUtilitiesUseCase>()) return;
    final res = await sl<ManageCampusUtilitiesUseCase>().getLostFound(
      itemType: targetType,
      query: targetQuery,
    );
    res.fold((_) {}, (list) => state = state.copyWith(lostFoundItems: list));
  }

  Future<String?> createLostFound({
    required String userId,
    required String authorName,
    required String itemType,
    required String title,
    required String location,
    required String description,
    String? imageUrl,
  }) async {
    final res = await sl<ManageCampusUtilitiesUseCase>().createLostFound(
      userId: userId,
      authorName: authorName,
      itemType: itemType,
      title: title,
      location: location,
      description: description,
      imageUrl: imageUrl,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await filterLostFound();
        return null;
      },
    );
  }

  Future<void> markLostFoundResolved(String itemId) async {
    await sl<ManageCampusUtilitiesUseCase>().markResolved(itemId);
    await filterLostFound();
  }
}

final campusUtilitiesControllerProvider =
    NotifierProvider<CampusUtilitiesController, CampusUtilitiesState>(
  CampusUtilitiesController.new,
);
