import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/community_entities.dart';

abstract class CommunityRepository {
  Future<Either<Failure, List<CommunityEntity>>> getCommunities({
    String? category,
    String? query,
  });

  Future<Either<Failure, List<CommunityPostEntity>>> getCommunityPosts(
    String communityId,
  );

  Future<Either<Failure, CommunityPostEntity>> createCommunityPost({
    required String communityId,
    required String authorName,
    required String content,
  });

  Future<Either<Failure, CommunityEntity>> joinCommunity({
    required String communityId,
    required String userId,
    required String role,
    required String learningGoal,
    required String experience,
  });

  Future<Either<Failure, ContentReportEntity>> reportContent({
    required String reporterId,
    required String postId,
    required String reason,
    required String description,
    String? evidencePath,
    required bool hideFromReporter,
  });

  Future<Either<Failure, List<CampusEventEntity>>> getEvents({
    String? filter,
    String? query,
  });

  Future<Either<Failure, List<EventRegistrationEntity>>> getMyRegistrations();

  Future<Either<Failure, EventRegistrationEntity>> registerForEvent({
    required String eventId,
    required String userId,
    required String fullName,
    required String studentCode,
    required String email,
    required String ticketType,
  });

  Future<Either<Failure, EventRegistrationEntity>> checkInByQrCode(
    String qrCode,
  );

  Future<Either<Failure, List<CampusLocationEntity>>> getLocations({
    String? zone,
    String? query,
  });

  Future<Either<Failure, List<StudyRoomEntity>>> getStudyRooms();

  Future<Either<Failure, List<RoomBookingEntity>>> getBookings({
    String? dateIso,
  });

  Future<Either<Failure, RoomBookingEntity>> bookStudyRoom({
    required String roomId,
    required String roomName,
    required String building,
    required String userId,
    required String bookingDate,
    required String timeSlot,
    required String purpose,
  });

  Future<Either<Failure, Unit>> cancelBooking(String bookingId);

  Future<Either<Failure, List<LostFoundItemEntity>>> getLostFound({
    String? itemType,
    String? query,
  });

  Future<Either<Failure, LostFoundItemEntity>> createLostFound({
    required String userId,
    required String authorName,
    required String itemType,
    required String title,
    required String location,
    required String description,
    String? imageUrl,
  });

  Future<Either<Failure, LostFoundItemEntity>> markLostFoundResolved(
    String itemId,
  );
}
