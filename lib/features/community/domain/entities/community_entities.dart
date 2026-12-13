import 'package:equatable/equatable.dart';

class CommunityEntity extends Equatable {
  final String id;
  final String name;
  final String category; // academic | hobby | recommended
  final String description;
  final String rules;
  final int membersCount;
  final int weeklyPostsCount;
  final bool requiresApproval;
  final String membershipStatus; // none | pending | approved
  final String membershipRole; // learner | contributor | admin
  final String? learningGoal;

  const CommunityEntity({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.rules,
    required this.membersCount,
    required this.weeklyPostsCount,
    this.requiresApproval = true,
    this.membershipStatus = 'none',
    this.membershipRole = 'learner',
    this.learningGoal,
  });

  CommunityEntity copyWith({
    int? membersCount,
    int? weeklyPostsCount,
    String? membershipStatus,
    String? membershipRole,
    String? learningGoal,
  }) {
    return CommunityEntity(
      id: id,
      name: name,
      category: category,
      description: description,
      rules: rules,
      membersCount: membersCount ?? this.membersCount,
      weeklyPostsCount: weeklyPostsCount ?? this.weeklyPostsCount,
      requiresApproval: requiresApproval,
      membershipStatus: membershipStatus ?? this.membershipStatus,
      membershipRole: membershipRole ?? this.membershipRole,
      learningGoal: learningGoal ?? this.learningGoal,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        category,
        description,
        rules,
        membersCount,
        weeklyPostsCount,
        requiresApproval,
        membershipStatus,
        membershipRole,
        learningGoal,
      ];
}

class CommunityPostEntity extends Equatable {
  final String id;
  final String communityId;
  final String authorName;
  final String content;
  final bool isPinned;
  final int likesCount;
  final int commentsCount;
  final bool isHidden;
  final DateTime createdAt;

  const CommunityPostEntity({
    required this.id,
    required this.communityId,
    required this.authorName,
    required this.content,
    this.isPinned = false,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.isHidden = false,
    required this.createdAt,
  });

  CommunityPostEntity copyWith({
    bool? isPinned,
    int? likesCount,
    int? commentsCount,
    bool? isHidden,
  }) {
    return CommunityPostEntity(
      id: id,
      communityId: communityId,
      authorName: authorName,
      content: content,
      isPinned: isPinned ?? this.isPinned,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      isHidden: isHidden ?? this.isHidden,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        communityId,
        authorName,
        content,
        isPinned,
        likesCount,
        commentsCount,
        isHidden,
        createdAt,
      ];
}

class ContentReportEntity extends Equatable {
  final String id;
  final String reporterId;
  final String postId;
  final String reason; // spam | harassment | academic_dishonesty | other
  final String description;
  final String? evidencePath;
  final bool hideFromReporter;
  final String status; // pending | reviewed | resolved
  final DateTime createdAt;

  const ContentReportEntity({
    required this.id,
    required this.reporterId,
    required this.postId,
    required this.reason,
    required this.description,
    this.evidencePath,
    this.hideFromReporter = true,
    this.status = 'pending',
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        reporterId,
        postId,
        reason,
        description,
        evidencePath,
        hideFromReporter,
        status,
        createdAt,
      ];
}

class CampusEventEntity extends Equatable {
  final String id;
  final String title;
  final String category;
  final String description;
  final String speaker;
  final DateTime eventDate;
  final String endTime;
  final String location;
  final bool isFree;
  final int capacity;
  final int remainingSlots;
  final List<String> perks;

  const CampusEventEntity({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.speaker,
    required this.eventDate,
    required this.endTime,
    required this.location,
    this.isFree = true,
    required this.capacity,
    required this.remainingSlots,
    this.perks = const [],
  });

  CampusEventEntity copyWith({int? remainingSlots}) {
    return CampusEventEntity(
      id: id,
      title: title,
      category: category,
      description: description,
      speaker: speaker,
      eventDate: eventDate,
      endTime: endTime,
      location: location,
      isFree: isFree,
      capacity: capacity,
      remainingSlots: remainingSlots ?? this.remainingSlots,
      perks: perks,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        category,
        description,
        speaker,
        eventDate,
        endTime,
        location,
        isFree,
        capacity,
        remainingSlots,
        perks,
      ];
}

class EventRegistrationEntity extends Equatable {
  final String id;
  final String eventId;
  final String userId;
  final String fullName;
  final String studentCode;
  final String email;
  final String ticketType; // student | guest
  final String qrCode;
  final bool checkedIn;
  final DateTime createdAt;

  const EventRegistrationEntity({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.fullName,
    required this.studentCode,
    required this.email,
    this.ticketType = 'student',
    required this.qrCode,
    this.checkedIn = false,
    required this.createdAt,
  });

  EventRegistrationEntity copyWith({bool? checkedIn}) {
    return EventRegistrationEntity(
      id: id,
      eventId: eventId,
      userId: userId,
      fullName: fullName,
      studentCode: studentCode,
      email: email,
      ticketType: ticketType,
      qrCode: qrCode,
      checkedIn: checkedIn ?? this.checkedIn,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        eventId,
        userId,
        fullName,
        studentCode,
        email,
        ticketType,
        qrCode,
        checkedIn,
        createdAt,
      ];
}

class CampusLocationEntity extends Equatable {
  final String id;
  final String name;
  final String zone; // academic | service | parking
  final String buildingCode;
  final String description;
  final String operatingHours;
  final String floorInfo;
  final double mapX;
  final double mapY;

  const CampusLocationEntity({
    required this.id,
    required this.name,
    required this.zone,
    required this.buildingCode,
    required this.description,
    required this.operatingHours,
    required this.floorInfo,
    required this.mapX,
    required this.mapY,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        zone,
        buildingCode,
        description,
        operatingHours,
        floorInfo,
        mapX,
        mapY,
      ];
}

class StudyRoomEntity extends Equatable {
  final String id;
  final String name;
  final String building;
  final String capacityRange;
  final List<String> facilities;
  final bool isActive;

  const StudyRoomEntity({
    required this.id,
    required this.name,
    required this.building,
    required this.capacityRange,
    this.facilities = const [],
    this.isActive = true,
  });

  @override
  List<Object?> get props => [id, name, building, capacityRange, facilities, isActive];
}

class RoomBookingEntity extends Equatable {
  final String id;
  final String roomId;
  final String roomName;
  final String building;
  final String userId;
  final String bookingDate;
  final String timeSlot;
  final String purpose;
  final String status; // confirmed | cancelled
  final DateTime createdAt;

  const RoomBookingEntity({
    required this.id,
    required this.roomId,
    required this.roomName,
    required this.building,
    required this.userId,
    required this.bookingDate,
    required this.timeSlot,
    required this.purpose,
    this.status = 'confirmed',
    required this.createdAt,
  });

  RoomBookingEntity copyWith({String? status}) {
    return RoomBookingEntity(
      id: id,
      roomId: roomId,
      roomName: roomName,
      building: building,
      userId: userId,
      bookingDate: bookingDate,
      timeSlot: timeSlot,
      purpose: purpose,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        roomId,
        roomName,
        building,
        userId,
        bookingDate,
        timeSlot,
        purpose,
        status,
        createdAt,
      ];
}

class LostFoundItemEntity extends Equatable {
  final String id;
  final String userId;
  final String authorName;
  final String itemType; // lost | found
  final String title;
  final String location;
  final DateTime occurredAt;
  final String description;
  final String? imageUrl;
  final bool isResolved;

  const LostFoundItemEntity({
    required this.id,
    required this.userId,
    required this.authorName,
    required this.itemType,
    required this.title,
    required this.location,
    required this.occurredAt,
    required this.description,
    this.imageUrl,
    this.isResolved = false,
  });

  LostFoundItemEntity copyWith({bool? isResolved}) {
    return LostFoundItemEntity(
      id: id,
      userId: userId,
      authorName: authorName,
      itemType: itemType,
      title: title,
      location: location,
      occurredAt: occurredAt,
      description: description,
      imageUrl: imageUrl,
      isResolved: isResolved ?? this.isResolved,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        authorName,
        itemType,
        title,
        location,
        occurredAt,
        description,
        imageUrl,
        isResolved,
      ];
}
