import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/profile_entities.dart';

abstract class ProfileLocalDataSource {
  Future<ProfileBundle> loadBundle({
    required String userId,
    String? userEmail,
    String? fallbackFullName,
    String? fallbackUsername,
    String? fallbackStudentId,
    String? fallbackClassName,
    String? fallbackMajor,
    String? fallbackUniversity,
    String? fallbackBio,
  });

  Future<ExtendedUserProfile> getOrCreateProfile({
    required String userId,
    String? userEmail,
    String? fallbackFullName,
    String? fallbackUsername,
    String? fallbackStudentId,
    String? fallbackClassName,
    String? fallbackMajor,
    String? fallbackUniversity,
    String? fallbackBio,
  });

  Future<ExtendedUserProfile> updateProfileRow(ExtendedUserProfile profile);

  Future<void> updateLocalPassword({
    required String userId,
    required String newPassword,
  });

  Future<SavedItem> addSavedItem(SavedItem item);

  Future<void> removeSavedItem({
    required String userId,
    required String itemId,
  });

  Future<BlockedUserItem> blockUser(BlockedUserItem item);

  Future<void> unblockUser({
    required String userId,
    required String blockId,
  });
}

class ProfileLocalDataSourceImpl implements ProfileLocalDataSource {
  final AppDatabase _appDatabase;
  final Uuid _uuid = const Uuid();

  ProfileLocalDataSourceImpl(this._appDatabase);

  bool _isDemoUser(String userId, String? email) {
    return userId == 'demo-user-01' ||
        userId == '00000000-0000-4000-8000-000000000001' ||
        email?.trim().toLowerCase() == 'demo@vku.udn.vn';
  }

  Future<void> _seedDemoExtrasIfNeeded({
    required Database db,
    required String userId,
    String? userEmail,
  }) async {
    if (!_isDemoUser(userId, userEmail)) return;

    final savedCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM saved_items_local WHERE user_id = ?',
            [userId],
          ),
        ) ??
        0;
    if (savedCount == 0) {
      final now = DateTime.now().toUtc().toIso8601String();
      await db.insert('saved_items_local', {
        'id': _uuid.v4(),
        'user_id': userId,
        'item_type': 'document',
        'reference_id': null,
        'title': 'Slide Tuần 9: Clean Architecture & Offline Sync',
        'subtitle': 'Môn Lập trình Đa nền tảng · VKU',
        'url': null,
        'created_at': now,
        'updated_at': now,
      });
      await db.insert('saved_items_local', {
        'id': _uuid.v4(),
        'user_id': userId,
        'item_type': 'link',
        'reference_id': null,
        'title': 'Flutter Official Docs — Adaptive Design & Material 3',
        'subtitle': 'docs.flutter.dev',
        'url': 'https://docs.flutter.dev',
        'created_at': now,
        'updated_at': now,
      });
    }
  }

  @override
  Future<ExtendedUserProfile> getOrCreateProfile({
    required String userId,
    String? userEmail,
    String? fallbackFullName,
    String? fallbackUsername,
    String? fallbackStudentId,
    String? fallbackClassName,
    String? fallbackMajor,
    String? fallbackUniversity,
    String? fallbackBio,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'profiles_local',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      return _mapProfile(rows.first);
    }

    final email = userEmail ?? 'student@vku.udn.vn';
    final initial = ExtendedUserProfile(
      id: userId,
      fullName: fallbackFullName ?? 'Sinh viên CapGo',
      username: fallbackUsername ?? email.split('@').first,
      email: email,
      studentId: fallbackStudentId ?? 'SV240001',
      className: fallbackClassName ?? 'CNTT 24A',
      major: (fallbackMajor?.trim().isNotEmpty ?? false)
          ? fallbackMajor!.trim()
          : 'Công nghệ thông tin',
      university:
          fallbackUniversity ?? 'Đại học CNTT & TT Việt - Hàn (VKU)',
      bio: fallbackBio ?? 'Học cùng nhau, tiến bộ mỗi ngày.',
    );

    await db.insert(
      'profiles_local',
      {
        'id': initial.id,
        'full_name': initial.fullName,
        'username': initial.username,
        'email': initial.email,
        'student_id': initial.studentId,
        'class_name': initial.className,
        'university': initial.university,
        'bio': initial.bio,
        'major': initial.major,
        'cohort': initial.cohort,
        'avatar_url': initial.avatarUrl,
        'theme_mode': initial.themeMode,
        'font_scale': initial.fontScale,
        'reduce_motion': initial.reduceMotion ? 1 : 0,
        'language': initial.language,
        'privacy_settings_json': jsonEncode(initial.privacySettings.toJson()),
        'notification_settings_json':
            jsonEncode(initial.notificationSettings.toJson()),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return initial;
  }

  @override
  Future<ProfileBundle> loadBundle({
    required String userId,
    String? userEmail,
    String? fallbackFullName,
    String? fallbackUsername,
    String? fallbackStudentId,
    String? fallbackClassName,
    String? fallbackMajor,
    String? fallbackUniversity,
    String? fallbackBio,
  }) async {
    final db = await _appDatabase.database;
    final profile = await getOrCreateProfile(
      userId: userId,
      userEmail: userEmail,
      fallbackFullName: fallbackFullName,
      fallbackUsername: fallbackUsername,
      fallbackStudentId: fallbackStudentId,
      fallbackClassName: fallbackClassName,
      fallbackMajor: fallbackMajor,
      fallbackUniversity: fallbackUniversity,
      fallbackBio: fallbackBio,
    );

    await _seedDemoExtrasIfNeeded(
      db: db,
      userId: userId,
      userEmail: userEmail ?? profile.email,
    );

    final postRows = await db.query(
      'posts_local',
      where: 'author_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
      limit: 20,
    );
    final savedPostRows = await db.query(
      'posts_local',
      where: 'is_saved = 1',
      orderBy: 'created_at DESC',
      limit: 20,
    );
    final friendsCount = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM friendships_local WHERE status = 'accepted'",
          ),
        ) ??
        0;
    final approvedCommunitiesCount = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM communities_local WHERE membership_status = 'approved'",
          ),
        ) ??
        0;
    final groupConvsCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM conversations_local WHERE is_group = 1',
          ),
        ) ??
        0;

    final recentPosts = <ProfilePostPreview>[];
    final galleryImages = <String>[];
    for (final row in postRows) {
      final rawImgs = row['image_urls_json'] as String? ?? '[]';
      final decodedImgs = (jsonDecode(rawImgs) as List<dynamic>)
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList();
      galleryImages.addAll(decodedImgs);
      recentPosts.add(
        ProfilePostPreview(
          id: row['id'] as String,
          content: row['content'] as String,
          topic: row['topic'] as String? ?? 'Chia sẻ học tập',
          imageUrls: decodedImgs,
          likesCount: (row['likes_count'] as num? ?? 0).toInt(),
          commentsCount: (row['comments_count'] as num? ?? 0).toInt(),
          createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        ),
      );
    }

    final savedRows = await db.query(
      'saved_items_local',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    final savedItems = savedRows.map(_mapSavedItem).toList();

    for (final p in savedPostRows) {
      final pid = p['id'] as String;
      final alreadyIncluded = savedItems.any((s) => s.referenceId == pid);
      if (alreadyIncluded) continue;
      final content = p['content'] as String? ?? '';
      savedItems.add(
        SavedItem(
          id: 'saved-post-$pid',
          userId: userId,
          itemType: 'post',
          referenceId: pid,
          title: content.length > 64 ? '${content.substring(0, 64)}...' : content,
          subtitle: 'Bài viết đã lưu · ${p['author_name'] ?? ''}',
          createdAt: DateTime.parse(p['created_at'] as String).toLocal(),
        ),
      );
    }

    final blockedRows = await db.query(
      'blocked_users_local',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );

    return ProfileBundle(
      profile: profile,
      stats: ProfileStats(
        postsCount: postRows.length,
        friendsCount: friendsCount,
        groupsCount: approvedCommunitiesCount + groupConvsCount,
      ),
      recentPosts: recentPosts,
      galleryImages: galleryImages,
      savedItems: savedItems,
      blockedUsers: blockedRows.map(_mapBlocked).toList(),
    );
  }

  @override
  Future<ExtendedUserProfile> updateProfileRow(
    ExtendedUserProfile profile,
  ) async {
    final db = await _appDatabase.database;
    await db.update(
      'profiles_local',
      {
        'full_name': profile.fullName,
        'username': profile.username,
        'student_id': profile.studentId,
        'class_name': profile.className,
        'major': profile.major,
        'cohort': profile.cohort,
        'university': profile.university,
        'bio': profile.bio,
        'avatar_url': profile.avatarUrl,
        'theme_mode': profile.themeMode,
        'font_scale': profile.fontScale,
        'reduce_motion': profile.reduceMotion ? 1 : 0,
        'language': profile.language,
        'privacy_settings_json': jsonEncode(profile.privacySettings.toJson()),
        'notification_settings_json':
            jsonEncode(profile.notificationSettings.toJson()),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [profile.id],
    );
    return profile;
  }

  @override
  Future<void> updateLocalPassword({
    required String userId,
    required String newPassword,
  }) async {
    final db = await _appDatabase.database;
    await db.update(
      'profiles_local',
      {
        'password_hash': newPassword,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  @override
  Future<SavedItem> addSavedItem(SavedItem item) async {
    final db = await _appDatabase.database;
    final nowIso = item.createdAt.toUtc().toIso8601String();
    await db.insert(
      'saved_items_local',
      {
        'id': item.id,
        'user_id': item.userId,
        'item_type': item.itemType,
        'reference_id': item.referenceId,
        'title': item.title,
        'subtitle': item.subtitle.isEmpty ? null : item.subtitle,
        'url': item.url,
        'created_at': nowIso,
        'updated_at': nowIso,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return item;
  }

  @override
  Future<void> removeSavedItem({
    required String userId,
    required String itemId,
  }) async {
    final db = await _appDatabase.database;
    if (itemId.startsWith('saved-post-')) {
      final postId = itemId.replaceFirst('saved-post-', '');
      await db.update(
        'posts_local',
        {'is_saved': 0},
        where: 'id = ?',
        whereArgs: [postId],
      );
      return;
    }
    await db.delete(
      'saved_items_local',
      where: 'id = ? AND user_id = ?',
      whereArgs: [itemId, userId],
    );
  }

  @override
  Future<BlockedUserItem> blockUser(BlockedUserItem item) async {
    final db = await _appDatabase.database;
    final nowIso = item.createdAt.toUtc().toIso8601String();
    await db.insert(
      'blocked_users_local',
      {
        'id': item.id,
        'user_id': item.userId,
        'blocked_user_id': item.blockedUserId,
        'blocked_name': item.blockedName,
        'blocked_username': item.blockedUsername,
        'created_at': nowIso,
        'updated_at': nowIso,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return item;
  }

  @override
  Future<void> unblockUser({
    required String userId,
    required String blockId,
  }) async {
    final db = await _appDatabase.database;
    await db.delete(
      'blocked_users_local',
      where: 'id = ? AND user_id = ?',
      whereArgs: [blockId, userId],
    );
  }

  ExtendedUserProfile _mapProfile(Map<String, Object?> row) {
    final privacyRaw = row['privacy_settings_json'] as String?;
    final notifRaw = row['notification_settings_json'] as String?;

    PrivacySettings privacy = const PrivacySettings();
    if (privacyRaw != null && privacyRaw.isNotEmpty) {
      try {
        privacy = PrivacySettings.fromJson(
          jsonDecode(privacyRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    NotificationSettings notifs = const NotificationSettings();
    if (notifRaw != null && notifRaw.isNotEmpty) {
      try {
        notifs = NotificationSettings.fromJson(
          jsonDecode(notifRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    return ExtendedUserProfile(
      id: row['id'] as String,
      fullName: row['full_name'] as String? ?? 'Sinh viên CapGo',
      username: row['username'] as String? ?? 'capgo_user',
      email: row['email'] as String? ?? 'student@vku.udn.vn',
      studentId: row['student_id'] as String? ?? 'SV240001',
      className: row['class_name'] as String? ?? 'CNTT 24A',
      major: row['major'] as String? ?? 'Công nghệ thông tin',
      cohort: row['cohort'] as String? ?? '2024 – 2028',
      university: row['university'] as String? ??
          'Đại học CNTT & TT Việt - Hàn (VKU)',
      bio: row['bio'] as String? ?? 'Học cùng nhau, tiến bộ mỗi ngày.',
      avatarUrl: row['avatar_url'] as String?,
      themeMode: row['theme_mode'] as String? ?? 'light',
      fontScale: row['font_scale'] as String? ?? 'medium',
      reduceMotion: (row['reduce_motion'] as num? ?? 0) == 1,
      language: row['language'] as String? ?? 'vi',
      privacySettings: privacy,
      notificationSettings: notifs,
    );
  }

  SavedItem _mapSavedItem(Map<String, Object?> row) {
    return SavedItem(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      itemType: row['item_type'] as String? ?? 'post',
      referenceId: row['reference_id'] as String?,
      title: row['title'] as String? ?? '',
      subtitle: row['subtitle'] as String? ?? '',
      url: row['url'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );
  }

  BlockedUserItem _mapBlocked(Map<String, Object?> row) {
    return BlockedUserItem(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      blockedUserId: row['blocked_user_id'] as String,
      blockedName: row['blocked_name'] as String,
      blockedUsername: row['blocked_username'] as String? ?? '',
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );
  }
}
