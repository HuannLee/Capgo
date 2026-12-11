import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/services/media_storage_service.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../domain/entities/community_entities.dart';
import '../../domain/repositories/community_repository.dart';
import '../datasources/community_local_datasource.dart';
import '../datasources/community_remote_datasource.dart';

class CommunityRepositoryImpl implements CommunityRepository {
  final CommunityLocalDataSource _local;
  final SyncEngine _syncEngine;
  final CommunityRemoteDataSource? _remote;
  final NetworkInfo? _networkInfo;
  final MediaStorageService? _mediaStorage;
  final Uuid _uuid = const Uuid();

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  CommunityRepositoryImpl({
    required CommunityLocalDataSource local,
    required SyncEngine syncEngine,
    CommunityRemoteDataSource? remote,
    NetworkInfo? networkInfo,
    MediaStorageService? mediaStorage,
  })  : _local = local,
        _syncEngine = syncEngine,
        _remote = remote,
        _networkInfo = networkInfo,
        _mediaStorage = mediaStorage;

  Future<void> _enqueueIfUuidValid({
    required String tableName,
    required String recordId,
    required Map<String, dynamic> payload,
    List<String> requiredUuids = const [],
  }) async {
    if (requiredUuids.every((id) => _uuidRegex.hasMatch(id))) {
      await _syncEngine.enqueue(
        tableName: tableName,
        recordId: recordId,
        operation: SyncOperation.upsert,
        payload: payload,
      );
    }
  }

  @override
  Future<Either<Failure, List<CommunityEntity>>> getCommunities({
    String? category,
    String? query,
  }) async {
    try {
      final list = await _local.getCommunities(category: category, query: query);
      return Right(list);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Không thể tải danh sách cộng đồng: $e'));
    }
  }

  @override
  Future<Either<Failure, List<CommunityPostEntity>>> getCommunityPosts(
    String communityId,
  ) async {
    try {
      final list = await _local.getCommunityPosts(communityId);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải bảng tin cộng đồng: $e'));
    }
  }

  @override
  Future<Either<Failure, CommunityPostEntity>> createCommunityPost({
    required String communityId,
    required String authorName,
    required String content,
  }) async {
    try {
      final post = CommunityPostEntity(
        id: _uuid.v4(),
        communityId: communityId,
        authorName: authorName,
        content: content,
        createdAt: DateTime.now(),
      );
      await _local.insertCommunityPost(post);
      return Right(post);
    } catch (e) {
      return Left(CacheFailure('Không thể đăng thảo luận: $e'));
    }
  }

  @override
  Future<Either<Failure, CommunityEntity>> joinCommunity({
    required String communityId,
    required String userId,
    required String role,
    required String learningGoal,
    required String experience,
  }) async {
    try {
      final existing = await _local.getCommunityById(communityId);
      if (existing == null) {
        return const Left(CacheFailure('Không tìm thấy cộng đồng này.'));
      }
      final updated = existing.copyWith(
        membershipStatus: 'pending',
        membershipRole: role,
        learningGoal: learningGoal,
        membersCount: existing.membersCount + 1,
      );
      await _local.upsertCommunity(updated);
      final reqId = _uuid.v4();
      await _enqueueIfUuidValid(
        tableName: 'community_members',
        recordId: reqId,
        requiredUuids: [communityId, userId],
        payload: {
          'id': reqId,
          'community_id': communityId,
          'user_id': userId,
          'role': role,
          'status': 'pending',
          'learning_goal': learningGoal,
          'experience': experience,
        },
      );
      return Right(updated);
    } catch (e) {
      return Left(CacheFailure('Không thể gửi yêu cầu tham gia: $e'));
    }
  }

  @override
  Future<Either<Failure, ContentReportEntity>> reportContent({
    required String reporterId,
    required String postId,
    required String reason,
    required String description,
    String? evidencePath,
    required bool hideFromReporter,
  }) async {
    try {
      final report = ContentReportEntity(
        id: _uuid.v4(),
        reporterId: reporterId,
        postId: postId,
        reason: reason,
        description: description,
        evidencePath: evidencePath,
        hideFromReporter: hideFromReporter,
        createdAt: DateTime.now(),
      );
      await _local.insertReport(report);
      if (hideFromReporter) {
        await _local.hideCommunityPost(postId);
      }
      await _enqueueIfUuidValid(
        tableName: 'content_reports',
        recordId: report.id,
        requiredUuids: [reporterId],
        payload: {
          'id': report.id,
          'reporter_id': reporterId,
          'post_id': _uuidRegex.hasMatch(postId) ? postId : null,
          'reason': reason,
          'description': description,
          'hide_from_reporter': hideFromReporter,
          'status': 'pending',
        },
      );
      return Right(report);
    } catch (e) {
      return Left(CacheFailure('Không thể gửi báo cáo vi phạm: $e'));
    }
  }

  @override
  Future<Either<Failure, List<CampusEventEntity>>> getEvents({
    String? filter,
    String? query,
  }) async {
    try {
      final list = await _local.getEvents(filter: filter, query: query);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải sự kiện trường: $e'));
    }
  }

  @override
  Future<Either<Failure, List<EventRegistrationEntity>>> getMyRegistrations() async {
    try {
      final list = await _local.getMyRegistrations();
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải vé sự kiện của bạn: $e'));
    }
  }

  @override
  Future<Either<Failure, EventRegistrationEntity>> registerForEvent({
    required String eventId,
    required String userId,
    required String fullName,
    required String studentCode,
    required String email,
    required String ticketType,
  }) async {
    try {
      final ev = await _local.getEventById(eventId);
      if (ev == null) {
        return const Left(CacheFailure('Không tìm thấy thông tin sự kiện.'));
      }
      final existingRegs = await _local.getMyRegistrations();
      for (final r in existingRegs) {
        if (r.eventId == eventId) {
          return Right(r);
        }
      }

      final id = _uuid.v4();
      final shortEvent =
          eventId.replaceAll('evt-', '').toUpperCase().padRight(4, 'X');
      final cleanStudent = studentCode
          .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
          .toUpperCase();
      final suffix = id.substring(0, 4).toUpperCase();
      final qrCode = 'CAPGO-EVT-$shortEvent-$cleanStudent-$suffix';

      final reg = EventRegistrationEntity(
        id: id,
        eventId: eventId,
        userId: userId,
        fullName: fullName,
        studentCode: studentCode,
        email: email,
        ticketType: ticketType,
        qrCode: qrCode,
        checkedIn: false,
        createdAt: DateTime.now(),
      );
      await _local.insertRegistration(reg);
      if (ev.remainingSlots > 0) {
        await _local.updateEventSlots(eventId, ev.remainingSlots - 1);
      }
      await _enqueueIfUuidValid(
        tableName: 'event_registrations',
        recordId: reg.id,
        requiredUuids: [eventId, userId],
        payload: {
          'id': reg.id,
          'event_id': eventId,
          'user_id': userId,
          'full_name': fullName,
          'student_code': studentCode,
          'email': email,
          'ticket_type': ticketType,
          'qr_code': qrCode,
          'checked_in': false,
        },
      );
      return Right(reg);
    } catch (e) {
      return Left(CacheFailure('Không thể đăng ký sự kiện: $e'));
    }
  }

  @override
  Future<Either<Failure, EventRegistrationEntity>> checkInByQrCode(
    String qrCode,
  ) async {
    try {
      final reg = await _local.checkInByQrCode(qrCode);
      if (reg == null) {
        return const Left(
          ValidationFailure(
            'Mã vé QR không khớp sự kiện nào trên thiết bị này.',
          ),
        );
      }
      await _enqueueIfUuidValid(
        tableName: 'event_registrations',
        recordId: reg.id,
        requiredUuids: [reg.eventId, reg.userId],
        payload: {
          'id': reg.id,
          'event_id': reg.eventId,
          'user_id': reg.userId,
          'full_name': reg.fullName,
          'student_code': reg.studentCode,
          'email': reg.email,
          'ticket_type': reg.ticketType,
          'qr_code': reg.qrCode,
          'checked_in': true,
        },
      );
      return Right(reg);
    } catch (e) {
      return Left(CacheFailure('Lỗi check-in vé QR: $e'));
    }
  }

  @override
  Future<Either<Failure, List<CampusLocationEntity>>> getLocations({
    String? zone,
    String? query,
  }) async {
    try {
      final list = await _local.getLocations(zone: zone, query: query);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải bản đồ khuôn viên: $e'));
    }
  }

  @override
  Future<Either<Failure, List<StudyRoomEntity>>> getStudyRooms() async {
    try {
      final list = await _local.getStudyRooms();
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải danh sách phòng tự học: $e'));
    }
  }

  @override
  Future<Either<Failure, List<RoomBookingEntity>>> getBookings({
    String? dateIso,
  }) async {
    try {
      final list = await _local.getBookings(dateIso: dateIso);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải lịch đặt phòng: $e'));
    }
  }

  @override
  Future<Either<Failure, RoomBookingEntity>> bookStudyRoom({
    required String roomId,
    required String roomName,
    required String building,
    required String userId,
    required String bookingDate,
    required String timeSlot,
    required String purpose,
  }) async {
    try {
      final existing = await _local.getBookings(dateIso: bookingDate);
      final conflict = existing.any(
        (b) => b.roomId == roomId && b.timeSlot == timeSlot && b.status == 'confirmed',
      );
      if (conflict) {
        return const Left(
          ValidationFailure('Bạn đã đặt phòng này vào khung giờ trên rồi.'),
        );
      }
      final booking = RoomBookingEntity(
        id: _uuid.v4(),
        roomId: roomId,
        roomName: roomName,
        building: building,
        userId: userId,
        bookingDate: bookingDate,
        timeSlot: timeSlot,
        purpose: purpose,
        status: 'confirmed',
        createdAt: DateTime.now(),
      );
      await _local.insertBooking(booking);
      await _enqueueIfUuidValid(
        tableName: 'room_bookings',
        recordId: booking.id,
        requiredUuids: [roomId, userId],
        payload: {
          'id': booking.id,
          'room_id': roomId,
          'user_id': userId,
          'booking_date': bookingDate,
          'time_slot': timeSlot,
          'purpose': purpose,
          'status': 'confirmed',
        },
      );
      return Right(booking);
    } catch (e) {
      return Left(CacheFailure('Không thể đặt phòng tự học: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> cancelBooking(String bookingId) async {
    try {
      await _local.cancelBooking(bookingId);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Không thể hủy đặt phòng: $e'));
    }
  }

  @override
  Future<Either<Failure, List<LostFoundItemEntity>>> getLostFound({
    String? itemType,
    String? query,
  }) async {
    try {
      if (_remote != null &&
          _networkInfo != null &&
          await _networkInfo.isConnected) {
        try {
          final remoteItems = await _remote.fetchLostFound();
          if (remoteItems.isNotEmpty) {
            await _local.upsertLostFoundItems(remoteItems);
          }
        } catch (_) {}
      }
      final list = await _local.getLostFound(itemType: itemType, query: query);
      return Right(list);
    } catch (e) {
      return Left(CacheFailure('Không thể tải bảng tin đồ thất lạc: $e'));
    }
  }

  @override
  Future<Either<Failure, LostFoundItemEntity>> createLostFound({
    required String userId,
    required String authorName,
    required String itemType,
    required String title,
    required String location,
    required String description,
    String? imageUrl,
  }) async {
    try {
      String? resolvedImage = imageUrl;
      if (imageUrl != null &&
          imageUrl.trim().isNotEmpty &&
          _mediaStorage != null) {
        resolvedImage = await _mediaStorage.uploadImage(
          localPath: imageUrl,
          bucket: 'lost-found',
          userId: userId,
          filePrefix: 'lf',
          fallbackBase64DataUri: true,
          maxFallbackBytes: 250000,
        );
      }
      final item = LostFoundItemEntity(
        id: _uuid.v4(),
        userId: userId,
        authorName: authorName,
        itemType: itemType,
        title: title,
        location: location,
        occurredAt: DateTime.now(),
        description: description,
        imageUrl: resolvedImage,
        isResolved: false,
      );
      await _local.insertLostFound(item);
      var syncedDirectly = false;
      if (_remote != null &&
          _networkInfo != null &&
          await _networkInfo.isConnected) {
        try {
          await _remote.upsertLostFound(item);
          syncedDirectly = true;
        } catch (_) {}
      }
      if (!syncedDirectly) {
        await _enqueueIfUuidValid(
          tableName: 'lost_found_items',
          recordId: item.id,
          requiredUuids: [userId],
          payload: {
            'id': item.id,
            'user_id': userId,
            'item_type': itemType,
            'title': title,
            'location': location,
            'occurred_at': item.occurredAt.toUtc().toIso8601String(),
            'description': description,
            'is_resolved': false,
          },
        );
      }
      return Right(item);
    } catch (e) {
      return Left(CacheFailure('Không thể đăng tin đồ thất lạc: $e'));
    }
  }

  @override
  Future<Either<Failure, LostFoundItemEntity>> markLostFoundResolved(
    String itemId,
  ) async {
    try {
      final updated = await _local.markLostFoundResolved(itemId);
      if (updated == null) {
        return const Left(CacheFailure('Không tìm thấy tin đăng này.'));
      }
      if (_remote != null &&
          _networkInfo != null &&
          await _networkInfo.isConnected) {
        try {
          await _remote.markLostFoundResolved(itemId);
        } catch (_) {}
      }
      return Right(updated);
    } catch (e) {
      return Left(CacheFailure('Không thể cập nhật trạng thái đồ thất lạc: $e'));
    }
  }
}
