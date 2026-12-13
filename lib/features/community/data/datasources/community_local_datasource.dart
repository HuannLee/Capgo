import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/community_entities.dart';

abstract class CommunityLocalDataSource {
  Future<void> seedIfEmpty();
  Future<List<CommunityEntity>> getCommunities({String? category, String? query});
  Future<CommunityEntity?> getCommunityById(String id);
  Future<void> upsertCommunity(CommunityEntity community);
  Future<List<CommunityPostEntity>> getCommunityPosts(String communityId);
  Future<void> insertCommunityPost(CommunityPostEntity post);
  Future<void> hideCommunityPost(String postId);
  Future<void> insertReport(ContentReportEntity report);
  Future<List<CampusEventEntity>> getEvents({String? filter, String? query});
  Future<CampusEventEntity?> getEventById(String eventId);
  Future<void> updateEventSlots(String eventId, int remainingSlots);
  Future<List<EventRegistrationEntity>> getMyRegistrations();
  Future<void> insertRegistration(EventRegistrationEntity registration);
  Future<EventRegistrationEntity?> checkInByQrCode(String qrCode);
  Future<List<CampusLocationEntity>> getLocations({String? zone, String? query});
  Future<List<StudyRoomEntity>> getStudyRooms();
  Future<List<RoomBookingEntity>> getBookings({String? dateIso});
  Future<void> insertBooking(RoomBookingEntity booking);
  Future<void> cancelBooking(String bookingId);
  Future<List<LostFoundItemEntity>> getLostFound({String? itemType, String? query});
  Future<void> insertLostFound(LostFoundItemEntity item);
  Future<void> upsertLostFoundItems(List<LostFoundItemEntity> items);
  Future<LostFoundItemEntity?> markLostFoundResolved(String itemId);
}

class CommunityLocalDataSourceImpl implements CommunityLocalDataSource {
  final AppDatabase _db;
  CommunityLocalDataSourceImpl(this._db);

  bool _seeded = false;

  @override
  Future<void> seedIfEmpty() async {
    if (_seeded) return;
    try {
      final db = await _db.database;
      final count = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM communities_local'),
          ) ??
          0;
      if (count > 0) {
        _seeded = true;
        return;
      }

      final now = DateTime.now();
      final nowIso = now.toUtc().toIso8601String();

      final communities = [
        {
          'id': 'comm-uiux',
          'name': 'Cộng đồng Thiết kế sáng tạo',
          'category': 'recommended',
          'description':
              'Không gian sinh viên VKU cùng thực hành Figma, góp ý giao diện UX/UI và chia sẻ tài nguyên thiết kế Paper & Coffee.',
          'rules':
              '1. Tôn trọng sản phẩm thiết kế của bạn học.\n2. Góp ý mang tính xây dựng.\n3. Ghi nguồn khi chia sẻ UI Kit.',
          'members_count': 326,
          'weekly_posts_count': 18,
          'requires_approval': 1,
          'membership_status': 'approved',
          'membership_role': 'learner',
          'learning_goal': 'Thực hành đồ án giao diện CapGo',
          'updated_at': nowIso,
        },
        {
          'id': 'comm-flutter',
          'name': 'CLB Lập trình Mobile & Flutter VKU',
          'category': 'academic',
          'description':
              'Chia sẻ kinh nghiệm Clean Architecture, Riverpod, SQLite Offline-First và luyện thi Hackathon.',
          'rules':
              '1. Đính kèm log/code tối giản khi hỏi debug.\n2. Không spam tuyển dụng chưa xác minh.',
          'members_count': 412,
          'weekly_posts_count': 24,
          'requires_approval': 1,
          'membership_status': 'none',
          'membership_role': 'learner',
          'learning_goal': null,
          'updated_at': nowIso,
        },
        {
          'id': 'comm-ai',
          'name': 'Nhóm Nghiên cứu AI & Machine Learning',
          'category': 'academic',
          'description':
              'Thảo luận paper mới, Google ML Kit On-Device AI, OCR và bài toán thực tế tại Đà Nẵng.',
          'rules': '1. Thảo luận học thuật chuẩn mực.\n2. Chia sẻ dataset hợp lệ.',
          'members_count': 289,
          'weekly_posts_count': 12,
          'requires_approval': 1,
          'membership_status': 'none',
          'membership_role': 'learner',
          'learning_goal': null,
          'updated_at': nowIso,
        },
        {
          'id': 'comm-english',
          'name': 'English Speaking Coffee Club',
          'category': 'hobby',
          'description':
              'Giao lưu tiếng Anh IT hằng tuần tại Sảnh Thư viện và khu Café Sân vườn VKU.',
          'rules': '1. Tự tin nói, không chê lỗi phát âm.\n2. Đúng giờ họp nhóm.',
          'members_count': 195,
          'weekly_posts_count': 9,
          'requires_approval': 1,
          'membership_status': 'none',
          'membership_role': 'learner',
          'learning_goal': null,
          'updated_at': nowIso,
        },
        {
          'id': 'comm-photo',
          'name': 'CLB Nhiếp ảnh & Ký sự Campus',
          'category': 'hobby',
          'description':
              'Lưu giữ khoảnh khắc hoàng hôn Ngũ Hành Sơn, sân trường Khu K và các sự kiện sinh viên.',
          'rules': '1. Xin phép khi chụp cận cảnh bạn học.\n2. Ghi chú thông số ảnh.',
          'members_count': 148,
          'weekly_posts_count': 7,
          'requires_approval': 1,
          'membership_status': 'none',
          'membership_role': 'learner',
          'learning_goal': null,
          'updated_at': nowIso,
        },
      ];
      for (final c in communities) {
        await db.insert('communities_local', c, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      final posts = [
        {
          'id': 'cpost-1',
          'community_id': 'comm-uiux',
          'author_name': 'Ban Quản Trị · Minh Anh',
          'content':
              '[Ghim] Lịch Design Review tuần này: 14:00 Thứ 6 tại Phòng tự học TV-204. Các nhóm mang theo link Figma nhé!',
          'is_pinned': 1,
          'likes_count': 34,
          'comments_count': 8,
          'is_hidden': 0,
          'created_at': now.subtract(const Duration(hours: 6)).toUtc().toIso8601String(),
          'updated_at': nowIso,
        },
        {
          'id': 'cpost-2',
          'community_id': 'comm-uiux',
          'author_name': 'Gia Bảo · 24ITB',
          'content':
              'Mình vừa tổng hợp bộ bảng màu Paper & Coffee và spacing chuẩn 8px cho đồ án kỳ này, mọi người vào góp ý thêm giúp mình nha.',
          'is_pinned': 0,
          'likes_count': 19,
          'comments_count': 5,
          'is_hidden': 0,
          'created_at': now.subtract(const Duration(hours: 2)).toUtc().toIso8601String(),
          'updated_at': nowIso,
        },
        {
          'id': 'cpost-3',
          'community_id': 'comm-flutter',
          'author_name': 'Quốc Bảo · 24GITB',
          'content':
              '[Ghim] Tài liệu mẫu Clean Architecture 3 lớp + Riverpod Notifier cho đồ án môn Cross-Platform đã cập nhật!',
          'is_pinned': 1,
          'likes_count': 41,
          'comments_count': 11,
          'is_hidden': 0,
          'created_at': now.subtract(const Duration(hours: 5)).toUtc().toIso8601String(),
          'updated_at': nowIso,
        },
      ];
      for (final p in posts) {
        await db.insert('community_posts_local', p, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      final events = [
        {
          'id': 'evt-flutter',
          'title': 'Workshop Flutter & Offline-First Thực chiến',
          'category': 'WORKSHOP',
          'description':
              'Hướng dẫn xây dựng ứng dụng đa nền tảng mượt 60fps, tích hợp SQLite LWW và On-Device ML Kit.',
          'speaker': 'TS. Nguyễn Thành Tuấn & CLB Mobile VKU',
          'event_date': now.add(const Duration(days: 2)).toUtc().toIso8601String(),
          'end_time': '16:30',
          'location': 'Hội trường A · Khu V',
          'is_free': 1,
          'capacity': 120,
          'remaining_slots': 42,
          'perks_json': jsonEncode(['Vé QR Code', 'Tài liệu Slide', 'Điểm rèn luyện']),
          'updated_at': nowIso,
        },
        {
          'id': 'evt-designjam',
          'title': 'VKU Design Jam: Prototyping App Sinh viên',
          'category': 'THIẾT KẾ UI/UX',
          'description':
              'Thực hành Figma Prototype trong 3 giờ cùng mentor UX đến từ doanh nghiệp Đà Nẵng.',
          'speaker': 'Mentor Lan Phương (Senior Product Designer)',
          'event_date': now.add(const Duration(days: 4)).toUtc().toIso8601String(),
          'end_time': '17:00',
          'location': 'Phòng Studio K-205',
          'is_free': 1,
          'capacity': 80,
          'remaining_slots': 18,
          'perks_json': jsonEncode(['Chứng nhận', 'Teabreak', 'Quà lưu niệm']),
          'updated_at': nowIso,
        },
        {
          'id': 'evt-hackathon',
          'title': 'VKU AI & Campus Hackathon 2026',
          'category': 'CUỘC THI',
          'description':
              'Đấu trường 24 giờ phát triển giải pháp AI phục vụ học đường và thành phố thông minh.',
          'speaker': 'Ban Công nghệ VKU',
          'event_date': now.add(const Duration(days: 9)).toUtc().toIso8601String(),
          'end_time': '18:00',
          'location': 'Tòa nhà Công nghệ cao',
          'is_free': 1,
          'capacity': 200,
          'remaining_slots': 64,
          'perks_json': jsonEncode(['Giải thưởng 15tr', 'Mentor 1-1', 'Áo Hackathon']),
          'updated_at': nowIso,
        },
        {
          'id': 'evt-career',
          'title': 'Ngày hội Thực tập & Việc làm IT Đà Nẵng',
          'category': 'NGHỀ NGHIỆP',
          'description':
              'Phỏng vấn thử trực tiếp với 20 doanh nghiệp phần mềm, review CV 1-1 cho sinh viên năm 3–4.',
          'speaker': 'Trung tâm Hỗ trợ Sinh viên VKU',
          'event_date': now.add(const Duration(days: 14)).toUtc().toIso8601String(),
          'end_time': '16:00',
          'location': 'Sảnh lớn Khu A',
          'is_free': 1,
          'capacity': 300,
          'remaining_slots': 125,
          'perks_json': jsonEncode(['Review CV', 'Phỏng vấn thử', 'Cơ hội thực tập']),
          'updated_at': nowIso,
        },
      ];
      for (final e in events) {
        await db.insert('campus_events_local', e, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      final locations = [
        {
          'id': 'loc-a',
          'name': 'Tòa nhà Hiệu bộ & Giảng đường Khu A',
          'zone': 'academic',
          'building_code': 'Khu A',
          'description': 'Phòng đào tạo, hội trường lớn và các giảng đường lý thuyết tầng 1–5.',
          'operating_hours': '06:30 – 21:00',
          'floor_info': 'Tầng 1: Hỗ trợ SV · Tầng 2–5: Phòng học',
          'map_x': 0.30,
          'map_y': 0.28,
          'updated_at': nowIso,
        },
        {
          'id': 'loc-k',
          'name': 'Khu Thực hành & Lab Công nghệ (Khu K)',
          'zone': 'academic',
          'building_code': 'Khu K',
          'description': 'Hệ thống phòng máy Mobile, AI, IoT và phòng Studio thiết kế.',
          'operating_hours': '07:00 – 21:30',
          'floor_info': 'K-102 Lab Mở · K-205 Studio UX/UI',
          'map_x': 0.72,
          'map_y': 0.30,
          'updated_at': nowIso,
        },
        {
          'id': 'loc-lib',
          'name': 'Thư viện Trung tâm & Phòng tự học',
          'zone': 'academic',
          'building_code': 'Thư viện',
          'description': 'Không gian tự học yên tĩnh, phòng thảo luận nhóm đặt qua CapGo và kho giáo trình.',
          'operating_hours': '07:30 – 20:30',
          'floor_info': 'Tầng 2–3: Phòng tự học TV-201..TV-302',
          'map_x': 0.50,
          'map_y': 0.50,
          'updated_at': nowIso,
        },
        {
          'id': 'loc-canteen',
          'name': 'Căn tin & Café Sân vườn Sinh viên',
          'zone': 'service',
          'building_code': 'Căn tin',
          'description': 'Phục vụ ăn sáng, cơm trưa sinh viên và không gian cà phê học nhóm.',
          'operating_hours': '06:00 – 20:00',
          'floor_info': 'Khu sân trung tâm cạnh Thư viện',
          'map_x': 0.28,
          'map_y': 0.65,
          'updated_at': nowIso,
        },
        {
          'id': 'loc-y-te',
          'name': 'Phòng Y tế & Bảo vệ Khuôn viên',
          'zone': 'service',
          'building_code': 'Dịch vụ',
          'description': 'Hỗ trợ sơ cứu, tiếp nhận đồ thất lạc và hỗ trợ an ninh 24/7.',
          'operating_hours': '24/7',
          'floor_info': 'Cổng chính đường Trần Đại Nghĩa',
          'map_x': 0.74,
          'map_y': 0.62,
          'updated_at': nowIso,
        },
        {
          'id': 'loc-park-1',
          'name': 'Bãi giữ xe Sinh viên Cổng chính',
          'zone': 'parking',
          'building_code': 'Bãi xe A',
          'description': 'Bãi xe có mái che, quét thẻ sinh viên tự động, sức chứa 1.200 xe.',
          'operating_hours': '06:00 – 22:00',
          'floor_info': 'Phía Tây Nam Khu A',
          'map_x': 0.22,
          'map_y': 0.85,
          'updated_at': nowIso,
        },
        {
          'id': 'loc-park-2',
          'name': 'Bãi giữ xe Khu K & Ký túc xá',
          'zone': 'parking',
          'building_code': 'Bãi xe K',
          'description': 'Thuận tiện cho sinh viên học thực hành Khu K và khu KTX.',
          'operating_hours': '06:00 – 22:30',
          'floor_info': 'Phía Đông Khu K',
          'map_x': 0.78,
          'map_y': 0.84,
          'updated_at': nowIso,
        },
      ];
      for (final l in locations) {
        await db.insert('campus_locations_local', l, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      final rooms = [
        {
          'id': 'room-tv201',
          'name': 'Phòng Thảo luận TV-201',
          'building': 'Thư viện Tầng 2',
          'capacity_range': '4 – 6 người',
          'facilities_json': jsonEncode(['Bảng trắng', 'TV HDMI', 'Wi-Fi 6', 'Ổ điện']),
          'is_active': 1,
          'updated_at': nowIso,
        },
        {
          'id': 'room-tv204',
          'name': 'Phòng Dự án TV-204',
          'building': 'Thư viện Tầng 2',
          'capacity_range': '6 – 10 người',
          'facilities_json': jsonEncode(['Máy chiếu', 'Bảng kính', 'Điều hòa']),
          'is_active': 1,
          'updated_at': nowIso,
        },
        {
          'id': 'room-tv302',
          'name': 'Buồng Tự học Yên tĩnh TV-302',
          'building': 'Thư viện Tầng 3',
          'capacity_range': '2 – 4 người',
          'facilities_json': jsonEncode(['Cách âm', 'Đèn bàn', 'Ổ điện']),
          'is_active': 1,
          'updated_at': nowIso,
        },
        {
          'id': 'room-a305',
          'name': 'Phòng Seminar A-305',
          'building': 'Khu A Tầng 3',
          'capacity_range': '8 – 12 người',
          'facilities_json': jsonEncode(['Màn hình lớn', 'Micro', 'Điều hòa']),
          'is_active': 1,
          'updated_at': nowIso,
        },
        {
          'id': 'room-k102',
          'name': 'Lab Mở Innovation K-102',
          'building': 'Khu K Tầng 1',
          'capacity_range': '4 – 8 người',
          'facilities_json': jsonEncode(['Màn hình rời 27"', 'LAN tốc độ cao', 'Bảng nhóm']),
          'is_active': 1,
          'updated_at': nowIso,
        },
      ];
      for (final r in rooms) {
        await db.insert('study_rooms_local', r, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      final lostFound = [
        {
          'id': 'lf-1',
          'user_id': 'peer-minhanh',
          'author_name': 'Minh Anh · 24ITB',
          'item_type': 'found',
          'title': 'Nhặt được thẻ sinh viên VKU & móc khóa gấu',
          'location': 'Thư viện Tầng 2 (Bàn gần cửa sổ)',
          'occurred_at': now.subtract(const Duration(hours: 3)).toUtc().toIso8601String(),
          'description': 'Mình nhặt được lúc 10:30, bạn nào làm rơi nhắn mình hoặc nhận ở quầy Thư viện nhé.',
          'image_url': null,
          'is_resolved': 0,
          'updated_at': nowIso,
        },
        {
          'id': 'lf-2',
          'user_id': 'peer-giabao',
          'author_name': 'Gia Bảo · 24ITB',
          'item_type': 'lost',
          'title': 'Thất lạc bình giữ nhiệt màu nâu nhám',
          'location': 'Phòng K-205 Khu Thực hành',
          'occurred_at': now.subtract(const Duration(hours: 8)).toUtc().toIso8601String(),
          'description': 'Trên nắp bình có dán sticker CapGo màu kem, bạn nào thấy báo giúp mình nha.',
          'image_url': null,
          'is_resolved': 0,
          'updated_at': nowIso,
        },
        {
          'id': 'lf-3',
          'user_id': 'peer-khanhlinh',
          'author_name': 'Khánh Linh · 24ITB',
          'item_type': 'found',
          'title': 'Tìm chủ nhân bộ sạc Type-C 65W màu trắng',
          'location': 'Căn tin Khu trung tâm',
          'occurred_at': now.subtract(const Duration(days: 1)).toUtc().toIso8601String(),
          'description': 'Cắm quên ở dãy bàn gần quầy cà phê sáng qua.',
          'image_url': null,
          'is_resolved': 0,
          'updated_at': nowIso,
        },
      ];
      for (final item in lostFound) {
        await db.insert('lost_found_items_local', item, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      _seeded = true;
    } catch (e) {
      throw CacheException('Không thể khởi tạo dữ liệu cộng đồng: $e');
    }
  }

  CommunityEntity _communityFromRow(Map<String, dynamic> r) => CommunityEntity(
        id: r['id'] as String,
        name: r['name'] as String,
        category: r['category'] as String,
        description: r['description'] as String,
        rules: r['rules'] as String? ?? '',
        membersCount: r['members_count'] as int? ?? 0,
        weeklyPostsCount: r['weekly_posts_count'] as int? ?? 0,
        requiresApproval: (r['requires_approval'] as int? ?? 1) == 1,
        membershipStatus: r['membership_status'] as String? ?? 'none',
        membershipRole: r['membership_role'] as String? ?? 'learner',
        learningGoal: r['learning_goal'] as String?,
      );

  @override
  Future<List<CommunityEntity>> getCommunities({
    String? category,
    String? query,
  }) async {
    await seedIfEmpty();
    final db = await _db.database;
    final rows = await db.query('communities_local', orderBy: 'members_count DESC');
    var list = rows.map(_communityFromRow).toList();
    if (category != null && category.isNotEmpty && category != 'all') {
      if (category == 'recommended') {
        // Tab Dành cho bạn hiển thị nhóm gợi ý lên đầu + các nhóm nổi bật
        list.sort((a, b) {
          final aRec = a.category == 'recommended' || a.membershipStatus == 'approved';
          final bRec = b.category == 'recommended' || b.membershipStatus == 'approved';
          if (aRec != bRec) return aRec ? -1 : 1;
          return b.membersCount.compareTo(a.membersCount);
        });
      } else {
        list = list.where((c) => c.category == category).toList();
      }
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      list = list
          .where(
            (c) =>
                c.name.toLowerCase().contains(q) ||
                c.description.toLowerCase().contains(q),
          )
          .toList();
    }
    return list;
  }

  @override
  Future<CommunityEntity?> getCommunityById(String id) async {
    await seedIfEmpty();
    final db = await _db.database;
    final rows = await db.query(
      'communities_local',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _communityFromRow(rows.first);
  }

  @override
  Future<void> upsertCommunity(CommunityEntity c) async {
    final db = await _db.database;
    await db.update(
      'communities_local',
      {
        'members_count': c.membersCount,
        'weekly_posts_count': c.weeklyPostsCount,
        'membership_status': c.membershipStatus,
        'membership_role': c.membershipRole,
        'learning_goal': c.learningGoal,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [c.id],
    );
  }

  @override
  Future<List<CommunityPostEntity>> getCommunityPosts(String communityId) async {
    await seedIfEmpty();
    final db = await _db.database;
    final rows = await db.query(
      'community_posts_local',
      where: 'community_id = ? AND is_hidden = 0',
      whereArgs: [communityId],
      orderBy: 'is_pinned DESC, created_at DESC',
    );
    return rows
        .map(
          (r) => CommunityPostEntity(
            id: r['id'] as String,
            communityId: r['community_id'] as String,
            authorName: r['author_name'] as String,
            content: r['content'] as String,
            isPinned: (r['is_pinned'] as int? ?? 0) == 1,
            likesCount: r['likes_count'] as int? ?? 0,
            commentsCount: r['comments_count'] as int? ?? 0,
            isHidden: (r['is_hidden'] as int? ?? 0) == 1,
            createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
          ),
        )
        .toList();
  }

  @override
  Future<void> insertCommunityPost(CommunityPostEntity post) async {
    final db = await _db.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await db.insert(
      'community_posts_local',
      {
        'id': post.id,
        'community_id': post.communityId,
        'author_name': post.authorName,
        'content': post.content,
        'is_pinned': post.isPinned ? 1 : 0,
        'likes_count': post.likesCount,
        'comments_count': post.commentsCount,
        'is_hidden': post.isHidden ? 1 : 0,
        'created_at': post.createdAt.toUtc().toIso8601String(),
        'updated_at': nowIso,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await db.rawUpdate(
      'UPDATE communities_local SET weekly_posts_count = weekly_posts_count + 1 WHERE id = ?',
      [post.communityId],
    );
  }

  @override
  Future<void> hideCommunityPost(String postId) async {
    final db = await _db.database;
    await db.update(
      'community_posts_local',
      {'is_hidden': 1, 'updated_at': DateTime.now().toUtc().toIso8601String()},
      where: 'id = ?',
      whereArgs: [postId],
    );
  }

  @override
  Future<void> insertReport(ContentReportEntity report) async {
    final db = await _db.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await db.insert(
      'content_reports_local',
      {
        'id': report.id,
        'reporter_id': report.reporterId,
        'post_id': report.postId,
        'reason': report.reason,
        'description': report.description,
        'evidence_path': report.evidencePath,
        'hide_from_reporter': report.hideFromReporter ? 1 : 0,
        'status': report.status,
        'created_at': report.createdAt.toUtc().toIso8601String(),
        'updated_at': nowIso,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  CampusEventEntity _eventFromRow(Map<String, dynamic> r) {
    final rawPerks = r['perks_json'] as String? ?? '[]';
    final perks = (jsonDecode(rawPerks) as List<dynamic>).map((e) => '$e').toList();
    return CampusEventEntity(
      id: r['id'] as String,
      title: r['title'] as String,
      category: r['category'] as String,
      description: r['description'] as String,
      speaker: r['speaker'] as String,
      eventDate: DateTime.parse(r['event_date'] as String).toLocal(),
      endTime: r['end_time'] as String,
      location: r['location'] as String,
      isFree: (r['is_free'] as int? ?? 1) == 1,
      capacity: r['capacity'] as int? ?? 100,
      remainingSlots: r['remaining_slots'] as int? ?? 0,
      perks: perks,
    );
  }

  @override
  Future<List<CampusEventEntity>> getEvents({String? filter, String? query}) async {
    await seedIfEmpty();
    final db = await _db.database;
    final rows = await db.query('campus_events_local', orderBy: 'event_date ASC');
    var list = rows.map(_eventFromRow).toList();
    if (filter == 'upcoming') {
      final threshold = DateTime.now().add(const Duration(days: 7));
      list = list.where((e) => e.eventDate.isBefore(threshold)).toList();
    } else if (filter == 'free') {
      list = list.where((e) => e.isFree).toList();
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      list = list
          .where(
            (e) =>
                e.title.toLowerCase().contains(q) ||
                e.location.toLowerCase().contains(q) ||
                e.category.toLowerCase().contains(q),
          )
          .toList();
    }
    return list;
  }

  @override
  Future<CampusEventEntity?> getEventById(String eventId) async {
    await seedIfEmpty();
    final db = await _db.database;
    final rows = await db.query(
      'campus_events_local',
      where: 'id = ?',
      whereArgs: [eventId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _eventFromRow(rows.first);
  }

  @override
  Future<void> updateEventSlots(String eventId, int remainingSlots) async {
    final db = await _db.database;
    await db.update(
      'campus_events_local',
      {
        'remaining_slots': remainingSlots,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [eventId],
    );
  }

  EventRegistrationEntity _regFromRow(Map<String, dynamic> r) =>
      EventRegistrationEntity(
        id: r['id'] as String,
        eventId: r['event_id'] as String,
        userId: r['user_id'] as String,
        fullName: r['full_name'] as String,
        studentCode: r['student_code'] as String,
        email: r['email'] as String,
        ticketType: r['ticket_type'] as String,
        qrCode: r['qr_code'] as String,
        checkedIn: (r['checked_in'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
      );

  @override
  Future<List<EventRegistrationEntity>> getMyRegistrations() async {
    await seedIfEmpty();
    final db = await _db.database;
    final rows = await db.query('event_registrations_local', orderBy: 'created_at DESC');
    return rows.map(_regFromRow).toList();
  }

  @override
  Future<void> insertRegistration(EventRegistrationEntity reg) async {
    final db = await _db.database;
    await db.insert(
      'event_registrations_local',
      {
        'id': reg.id,
        'event_id': reg.eventId,
        'user_id': reg.userId,
        'full_name': reg.fullName,
        'student_code': reg.studentCode,
        'email': reg.email,
        'ticket_type': reg.ticketType,
        'qr_code': reg.qrCode,
        'checked_in': reg.checkedIn ? 1 : 0,
        'created_at': reg.createdAt.toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<EventRegistrationEntity?> checkInByQrCode(String qrCode) async {
    await seedIfEmpty();
    final db = await _db.database;
    final normalized = qrCode.trim().toUpperCase();
    final rows = await db.query(
      'event_registrations_local',
      where: 'UPPER(qr_code) = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    await db.update(
      'event_registrations_local',
      {
        'checked_in': 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [rows.first['id']],
    );
    return _regFromRow(rows.first).copyWith(checkedIn: true);
  }

  @override
  Future<List<CampusLocationEntity>> getLocations({
    String? zone,
    String? query,
  }) async {
    await seedIfEmpty();
    final db = await _db.database;
    final rows = await db.query('campus_locations_local', orderBy: 'building_code ASC');
    var list = rows
        .map(
          (r) => CampusLocationEntity(
            id: r['id'] as String,
            name: r['name'] as String,
            zone: r['zone'] as String,
            buildingCode: r['building_code'] as String,
            description: r['description'] as String,
            operatingHours: r['operating_hours'] as String,
            floorInfo: r['floor_info'] as String,
            mapX: (r['map_x'] as num).toDouble(),
            mapY: (r['map_y'] as num).toDouble(),
          ),
        )
        .toList();
    if (zone != null && zone.isNotEmpty && zone != 'all') {
      list = list.where((l) => l.zone == zone).toList();
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      list = list
          .where(
            (l) =>
                l.name.toLowerCase().contains(q) ||
                l.buildingCode.toLowerCase().contains(q) ||
                l.floorInfo.toLowerCase().contains(q),
          )
          .toList();
    }
    return list;
  }

  @override
  Future<List<StudyRoomEntity>> getStudyRooms() async {
    await seedIfEmpty();
    final db = await _db.database;
    final rows = await db.query('study_rooms_local', orderBy: 'name ASC');
    return rows
        .map(
          (r) => StudyRoomEntity(
            id: r['id'] as String,
            name: r['name'] as String,
            building: r['building'] as String,
            capacityRange: r['capacity_range'] as String,
            facilities: (jsonDecode(r['facilities_json'] as String? ?? '[]') as List<dynamic>)
                .map((e) => '$e')
                .toList(),
            isActive: (r['is_active'] as int? ?? 1) == 1,
          ),
        )
        .toList();
  }

  @override
  Future<List<RoomBookingEntity>> getBookings({String? dateIso}) async {
    await seedIfEmpty();
    final db = await _db.database;
    final rows = await db.query(
      'room_bookings_local',
      where: dateIso != null ? 'booking_date = ? AND status = ?' : 'status = ?',
      whereArgs: dateIso != null ? [dateIso, 'confirmed'] : ['confirmed'],
      orderBy: 'created_at DESC',
    );
    return rows
        .map(
          (r) => RoomBookingEntity(
            id: r['id'] as String,
            roomId: r['room_id'] as String,
            roomName: r['room_name'] as String,
            building: r['building'] as String,
            userId: r['user_id'] as String,
            bookingDate: r['booking_date'] as String,
            timeSlot: r['time_slot'] as String,
            purpose: r['purpose'] as String,
            status: r['status'] as String,
            createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
          ),
        )
        .toList();
  }

  @override
  Future<void> insertBooking(RoomBookingEntity b) async {
    final db = await _db.database;
    await db.insert(
      'room_bookings_local',
      {
        'id': b.id,
        'room_id': b.roomId,
        'room_name': b.roomName,
        'building': b.building,
        'user_id': b.userId,
        'booking_date': b.bookingDate,
        'time_slot': b.timeSlot,
        'purpose': b.purpose,
        'status': b.status,
        'created_at': b.createdAt.toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> cancelBooking(String bookingId) async {
    final db = await _db.database;
    await db.update(
      'room_bookings_local',
      {
        'status': 'cancelled',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [bookingId],
    );
  }

  LostFoundItemEntity _lfFromRow(Map<String, dynamic> r) => LostFoundItemEntity(
        id: r['id'] as String,
        userId: r['user_id'] as String,
        authorName: r['author_name'] as String,
        itemType: r['item_type'] as String,
        title: r['title'] as String,
        location: r['location'] as String,
        occurredAt: DateTime.parse(r['occurred_at'] as String).toLocal(),
        description: r['description'] as String,
        imageUrl: r['image_url'] as String?,
        isResolved: (r['is_resolved'] as int? ?? 0) == 1,
      );

  @override
  Future<List<LostFoundItemEntity>> getLostFound({
    String? itemType,
    String? query,
  }) async {
    await seedIfEmpty();
    final db = await _db.database;
    final rows = await db.query(
      'lost_found_items_local',
      orderBy: 'is_resolved ASC, occurred_at DESC',
    );
    var list = rows.map(_lfFromRow).toList();
    if (itemType != null && itemType.isNotEmpty && itemType != 'all') {
      list = list.where((i) => i.itemType == itemType).toList();
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      list = list
          .where(
            (i) =>
                i.title.toLowerCase().contains(q) ||
                i.location.toLowerCase().contains(q) ||
                i.description.toLowerCase().contains(q),
          )
          .toList();
    }
    return list;
  }

  @override
  Future<void> insertLostFound(LostFoundItemEntity item) async {
    final db = await _db.database;
    await db.insert(
      'lost_found_items_local',
      {
        'id': item.id,
        'user_id': item.userId,
        'author_name': item.authorName,
        'item_type': item.itemType,
        'title': item.title,
        'location': item.location,
        'occurred_at': item.occurredAt.toUtc().toIso8601String(),
        'description': item.description,
        'image_url': item.imageUrl,
        'is_resolved': item.isResolved ? 1 : 0,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> upsertLostFoundItems(List<LostFoundItemEntity> items) async {
    if (items.isEmpty) return;
    final db = await _db.database;
    final batch = db.batch();
    for (final item in items) {
      batch.insert(
        'lost_found_items_local',
        {
          'id': item.id,
          'user_id': item.userId,
          'author_name': item.authorName,
          'item_type': item.itemType,
          'title': item.title,
          'location': item.location,
          'occurred_at': item.occurredAt.toUtc().toIso8601String(),
          'description': item.description,
          'image_url': item.imageUrl,
          'is_resolved': item.isResolved ? 1 : 0,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<LostFoundItemEntity?> markLostFoundResolved(String itemId) async {
    final db = await _db.database;
    await db.update(
      'lost_found_items_local',
      {
        'is_resolved': 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [itemId],
    );
    final rows = await db.query(
      'lost_found_items_local',
      where: 'id = ?',
      whereArgs: [itemId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _lfFromRow(rows.first);
  }
}
