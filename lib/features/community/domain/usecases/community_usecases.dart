import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/community_entities.dart';
import '../repositories/community_repository.dart';

class ManageCommunitiesUseCase {
  final CommunityRepository _repository;
  const ManageCommunitiesUseCase(this._repository);

  static const _validRoles = {'learner', 'contributor'};
  static const _validReasons = {
    'spam',
    'harassment',
    'academic_dishonesty',
    'other',
  };

  Future<Either<Failure, List<CommunityEntity>>> getCommunities({
    String? category,
    String? query,
  }) =>
      _repository.getCommunities(category: category, query: query);

  Future<Either<Failure, List<CommunityPostEntity>>> getPosts(
    String communityId,
  ) =>
      _repository.getCommunityPosts(communityId);

  Future<Either<Failure, CommunityPostEntity>> createPost({
    required String communityId,
    required String authorName,
    required String content,
  }) async {
    if (content.trim().isEmpty) {
      return const Left(
        ValidationFailure('Nội dung thảo luận không được để trống.'),
      );
    }
    return _repository.createCommunityPost(
      communityId: communityId,
      authorName: authorName.trim().isEmpty ? 'Sinh viên CapGo' : authorName.trim(),
      content: content.trim(),
    );
  }

  Future<Either<Failure, CommunityEntity>> joinCommunity({
    required String communityId,
    required String userId,
    required String role,
    required String learningGoal,
    required String experience,
  }) async {
    if (learningGoal.trim().isEmpty) {
      return const Left(
        ValidationFailure('Vui lòng nhập mục tiêu học tập của bạn.'),
      );
    }
    if (!_validRoles.contains(role)) {
      return const Left(
        ValidationFailure('Vai trò tham gia không hợp lệ.'),
      );
    }
    return _repository.joinCommunity(
      communityId: communityId,
      userId: userId,
      role: role,
      learningGoal: learningGoal.trim(),
      experience: experience.trim(),
    );
  }

  Future<Either<Failure, ContentReportEntity>> reportContent({
    required String reporterId,
    required String postId,
    required String reason,
    required String description,
    String? evidencePath,
    required bool hideFromReporter,
  }) async {
    if (!_validReasons.contains(reason)) {
      return const Left(
        ValidationFailure('Vui lòng chọn lý do báo cáo hợp lệ.'),
      );
    }
    return _repository.reportContent(
      reporterId: reporterId,
      postId: postId,
      reason: reason,
      description: description.trim(),
      evidencePath: evidencePath,
      hideFromReporter: hideFromReporter,
    );
  }
}

class ManageEventsUseCase {
  final CommunityRepository _repository;
  const ManageEventsUseCase(this._repository);

  static const _validTicketTypes = {'student', 'guest'};

  Future<Either<Failure, List<CampusEventEntity>>> getEvents({
    String? filter,
    String? query,
  }) =>
      _repository.getEvents(filter: filter, query: query);

  Future<Either<Failure, List<EventRegistrationEntity>>> getMyRegistrations() =>
      _repository.getMyRegistrations();

  Future<Either<Failure, EventRegistrationEntity>> registerForEvent({
    required String eventId,
    required String userId,
    required String fullName,
    required String studentCode,
    required String email,
    required String ticketType,
  }) async {
    if (fullName.trim().isEmpty || studentCode.trim().isEmpty) {
      return const Left(
        ValidationFailure('Vui lòng nhập đầy đủ họ tên và mã sinh viên.'),
      );
    }
    if (!email.trim().contains('@')) {
      return const Left(
        ValidationFailure('Email nhận vé QR chưa hợp lệ.'),
      );
    }
    if (!_validTicketTypes.contains(ticketType)) {
      return const Left(
        ValidationFailure('Loại vé không hợp lệ.'),
      );
    }
    return _repository.registerForEvent(
      eventId: eventId,
      userId: userId,
      fullName: fullName.trim(),
      studentCode: studentCode.trim(),
      email: email.trim(),
      ticketType: ticketType,
    );
  }

  Future<Either<Failure, EventRegistrationEntity>> checkInByQrCode(
    String qrCode,
  ) async {
    final trimmed = qrCode.trim();
    if (trimmed.isEmpty) {
      return const Left(
        ValidationFailure('Mã vé QR không được để trống.'),
      );
    }
    return _repository.checkInByQrCode(trimmed);
  }
}

class ManageCampusUtilitiesUseCase {
  final CommunityRepository _repository;
  const ManageCampusUtilitiesUseCase(this._repository);

  static const _validItemTypes = {'lost', 'found'};

  Future<Either<Failure, List<CampusLocationEntity>>> getLocations({
    String? zone,
    String? query,
  }) =>
      _repository.getLocations(zone: zone, query: query);

  Future<Either<Failure, List<StudyRoomEntity>>> getStudyRooms() =>
      _repository.getStudyRooms();

  Future<Either<Failure, List<RoomBookingEntity>>> getBookings({
    String? dateIso,
  }) =>
      _repository.getBookings(dateIso: dateIso);

  Future<Either<Failure, RoomBookingEntity>> bookStudyRoom({
    required String roomId,
    required String roomName,
    required String building,
    required String userId,
    required String bookingDate,
    required String timeSlot,
    required String purpose,
  }) async {
    if (roomId.trim().isEmpty ||
        bookingDate.trim().isEmpty ||
        timeSlot.trim().isEmpty) {
      return const Left(
        ValidationFailure('Vui lòng chọn phòng, ngày và khung giờ hợp lệ.'),
      );
    }
    return _repository.bookStudyRoom(
      roomId: roomId,
      roomName: roomName,
      building: building,
      userId: userId,
      bookingDate: bookingDate,
      timeSlot: timeSlot,
      purpose: purpose.trim().isEmpty ? 'Học nhóm CapGo' : purpose.trim(),
    );
  }

  Future<Either<Failure, Unit>> cancelBooking(String bookingId) =>
      _repository.cancelBooking(bookingId);

  Future<Either<Failure, List<LostFoundItemEntity>>> getLostFound({
    String? itemType,
    String? query,
  }) =>
      _repository.getLostFound(itemType: itemType, query: query);

  Future<Either<Failure, LostFoundItemEntity>> createLostFound({
    required String userId,
    required String authorName,
    required String itemType,
    required String title,
    required String location,
    required String description,
    String? imageUrl,
  }) async {
    if (!_validItemTypes.contains(itemType)) {
      return const Left(
        ValidationFailure('Loại tin đồ thất lạc không hợp lệ.'),
      );
    }
    if (title.trim().isEmpty ||
        location.trim().isEmpty ||
        description.trim().isEmpty) {
      return const Left(
        ValidationFailure('Vui lòng điền tên đồ vật, địa điểm và mô tả.'),
      );
    }
    return _repository.createLostFound(
      userId: userId,
      authorName: authorName.trim().isEmpty ? 'Sinh viên CapGo' : authorName.trim(),
      itemType: itemType,
      title: title.trim(),
      location: location.trim(),
      description: description.trim(),
      imageUrl: imageUrl,
    );
  }

  Future<Either<Failure, LostFoundItemEntity>> markResolved(String itemId) =>
      _repository.markLostFoundResolved(itemId);
}
