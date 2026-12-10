import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/features/community/domain/entities/community_entities.dart';
import 'package:capgo/features/community/domain/repositories/community_repository.dart';
import 'package:capgo/features/community/domain/usecases/community_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockCommunityRepository extends Mock implements CommunityRepository {}

void main() {
  late MockCommunityRepository mockRepo;
  late ManageCommunitiesUseCase communitiesUc;
  late ManageEventsUseCase eventsUc;
  late ManageCampusUtilitiesUseCase utilitiesUc;

  setUp(() {
    mockRepo = MockCommunityRepository();
    communitiesUc = ManageCommunitiesUseCase(mockRepo);
    eventsUc = ManageEventsUseCase(mockRepo);
    utilitiesUc = ManageCampusUtilitiesUseCase(mockRepo);
  });

  final tReg = EventRegistrationEntity(
    id: 'reg-1',
    eventId: 'evt-flutter',
    userId: 'u-1',
    fullName: 'Nguyễn An',
    studentCode: 'SV240001',
    email: 'an@vku.udn.vn',
    qrCode: 'CAPGO-EVT-FLUT-SV240001-1234',
    createdAt: DateTime(2026, 12, 10),
  );

  final tBooking = RoomBookingEntity(
    id: 'bk-1',
    roomId: 'room-tv201',
    roomName: 'Phòng Thảo luận TV-201',
    building: 'Thư viện Tầng 2',
    userId: 'u-1',
    bookingDate: '2026-12-11',
    timeSlot: '09:00 – 11:00',
    purpose: 'Học nhóm CapGo',
    createdAt: DateTime(2026, 12, 10),
  );

  test('1. joinCommunity từ chối khi learningGoal rỗng', () async {
    final res = await communitiesUc.joinCommunity(
      communityId: 'comm-uiux',
      userId: 'u-1',
      role: 'learner',
      learningGoal: '   ',
      experience: '',
    );

    expect(res, isA<Left<Failure, CommunityEntity>>());
    verifyZeroInteractions(mockRepo);
  });

  test('2. reportContent từ chối reason không hợp lệ', () async {
    final res = await communitiesUc.reportContent(
      reporterId: 'u-1',
      postId: 'p-1',
      reason: 'unknown_reason',
      description: 'Spam',
      hideFromReporter: true,
    );

    expect(res, isA<Left<Failure, ContentReportEntity>>());
    verifyZeroInteractions(mockRepo);
  });

  test('3. registerForEvent từ chối email thiếu @', () async {
    final res = await eventsUc.registerForEvent(
      eventId: 'evt-flutter',
      userId: 'u-1',
      fullName: 'Nguyễn An',
      studentCode: 'SV240001',
      email: 'invalid-email',
      ticketType: 'student',
    );

    expect(res, isA<Left<Failure, EventRegistrationEntity>>());
    verifyZeroInteractions(mockRepo);
  });

  test('4. registerForEvent trả về EventRegistrationEntity kèm mã QR hợp lệ',
      () async {
    when(
      () => mockRepo.registerForEvent(
        eventId: 'evt-flutter',
        userId: 'u-1',
        fullName: 'Nguyễn An',
        studentCode: 'SV240001',
        email: 'an@vku.udn.vn',
        ticketType: 'student',
      ),
    ).thenAnswer((_) async => Right(tReg));

    final res = await eventsUc.registerForEvent(
      eventId: 'evt-flutter',
      userId: 'u-1',
      fullName: ' Nguyễn An ',
      studentCode: ' SV240001 ',
      email: ' an@vku.udn.vn ',
      ticketType: 'student',
    );

    expect(res, Right<Failure, EventRegistrationEntity>(tReg));
  });

  test('5. bookStudyRoom từ chối khung giờ rỗng và đặt hợp lệ qua repo',
      () async {
    final invalid = await utilitiesUc.bookStudyRoom(
      roomId: 'room-tv201',
      roomName: 'Phòng TV-201',
      building: 'Thư viện',
      userId: 'u-1',
      bookingDate: '2026-12-11',
      timeSlot: '  ',
      purpose: 'Ôn thi',
    );
    expect(invalid, isA<Left<Failure, RoomBookingEntity>>());

    when(
      () => mockRepo.bookStudyRoom(
        roomId: 'room-tv201',
        roomName: 'Phòng Thảo luận TV-201',
        building: 'Thư viện Tầng 2',
        userId: 'u-1',
        bookingDate: '2026-12-11',
        timeSlot: '09:00 – 11:00',
        purpose: 'Học nhóm CapGo',
      ),
    ).thenAnswer((_) async => Right(tBooking));

    final valid = await utilitiesUc.bookStudyRoom(
      roomId: 'room-tv201',
      roomName: 'Phòng Thảo luận TV-201',
      building: 'Thư viện Tầng 2',
      userId: 'u-1',
      bookingDate: '2026-12-11',
      timeSlot: '09:00 – 11:00',
      purpose: '',
    );
    expect(valid, Right<Failure, RoomBookingEntity>(tBooking));
  });

  test('6. createLostFound từ chối khi thiếu tên đồ vật hoặc địa điểm',
      () async {
    final res = await utilitiesUc.createLostFound(
      userId: 'u-1',
      authorName: 'Nguyễn An',
      itemType: 'lost',
      title: '',
      location: 'Khu K',
      description: 'Bình nước',
    );

    expect(res, isA<Left<Failure, LostFoundItemEntity>>());
    verifyZeroInteractions(mockRepo);
  });
}
