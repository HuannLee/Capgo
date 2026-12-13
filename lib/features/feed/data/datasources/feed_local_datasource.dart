import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/feed_entities.dart';
import '../models/feed_models.dart';

abstract class FeedLocalDataSource {
  Future<void> seedInitialFeedIfEmpty(String currentUserId);
  Future<Set<String>> getLocalAcceptedFriendIds();
  Future<List<FeedPostModel>> getPosts({
    String filter = 'all',
    Set<String>? acceptedFriendIds,
    String? currentUserId,
    bool isDemo = false,
  });
  Future<void> upsertPost(FeedPostModel post);
  Future<void> upsertPosts(List<FeedPostModel> posts);
  Future<FeedPostModel?> getPostById(String postId);
  Future<void> deletePost(String postId);

  Future<List<PostCommentModel>> getComments(String postId);
  Future<void> upsertComments(String postId, List<PostCommentModel> comments);
  Future<void> insertComment(PostCommentModel comment);
  Future<PostCommentModel?> getCommentById(String commentId);
  Future<void> updateComment(PostCommentModel comment);

  Future<List<AppNotificationModel>> getNotifications({String? userId});
  Future<void> upsertNotifications(
      List<AppNotificationModel> items, String userId);
  Future<void> markNotificationRead(String id);
  Future<void> markAllNotificationsRead({String? userId});

  Future<List<String>> getSearchHistory();
  Future<void> addSearchQuery(String query, String userId);
  Future<void> removeSearchQuery(String query);
  Future<void> clearSearchHistory();
  Future<List<SearchResultItem>> searchLocal({
    required String? documentOwner,
    required String query,
    required SearchFilter filter,
  });
}

class FeedLocalDataSourceImpl implements FeedLocalDataSource {
  final AppDatabase _db;
  final Uuid _uuid = const Uuid();

  FeedLocalDataSourceImpl(this._db);

  @override
  Future<void> seedInitialFeedIfEmpty(String currentUserId) async {
    final db = await _db.database;
    final now = DateTime.now();

    final postCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM posts_local'),
        ) ??
        0;
    if (postCount == 0) {
      final posts = [
        FeedPostModel(
          id: '10000000-0000-4000-8000-000000000001',
          authorId: currentUserId,
          authorName: 'Minh Anh',
          authorSubtitle: 'Nhóm UI/UX',
          content:
              'Một góc học tập, một chút bình yên.\nMình vừa hoàn thành prototype đầu tiên.\nCảm giác thật thích khi mọi thứ dần rõ hơn!',
          topic: 'Nhóm UI/UX',
          hashtags: const ['UIUX', 'CapGo'],
          imageUrls: const [],
          visibility: 'group',
          likesCount: 24,
          commentsCount: 4,
          isLiked: false,
          isSaved: true,
          createdAt: now.subtract(const Duration(minutes: 20)),
        ),
        FeedPostModel(
          id: '10000000-0000-4000-8000-000000000002',
          authorId: 'peer-tuan-001',
          authorName: 'Tuấn Nguyễn',
          authorSubtitle: 'Lớp CNTT 24A',
          content:
              'Mình vừa tổng hợp bộ câu hỏi ôn tập SQL JOIN và chuẩn hóa 3NF cho môn Cơ sở dữ liệu. Chiều nay 14:00 gặp ở Thư viện tầng 2 nhé!',
          topic: 'Tài liệu môn học',
          hashtags: const ['CSDL', 'CNTT24A'],
          imageUrls: const [],
          visibility: 'class',
          likesCount: 18,
          commentsCount: 2,
          isLiked: true,
          isSaved: false,
          createdAt: now.subtract(const Duration(hours: 1)),
        ),
        FeedPostModel(
          id: '10000000-0000-4000-8000-000000000003',
          authorId: 'peer-linh-002',
          authorName: 'Linh Trần',
          authorSubtitle: 'Bạn bè',
          content:
              'Mẹo nhỏ khi làm đồ án Cross-Platform: chia 3 lớp Clean Architecture ngay từ đầu để cả 3 người code không bị conflict Git.',
          topic: 'Chia sẻ học tập',
          hashtags: const ['Flutter', 'HocCungNhau'],
          imageUrls: const [],
          visibility: 'friends',
          likesCount: 31,
          commentsCount: 1,
          isLiked: false,
          isSaved: true,
          createdAt: now.subtract(const Duration(hours: 3)),
        ),
      ];
      for (final p in posts) {
        await db.insert('posts_local', p.toLocalMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }

    final commentCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM post_comments_local'),
        ) ??
        0;
    if (commentCount == 0) {
      final comments = [
        PostCommentModel(
          id: '20000000-0000-4000-8000-000000000001',
          postId: '10000000-0000-4000-8000-000000000001',
          authorId: currentUserId,
          authorName: 'Nguyễn An',
          content: 'Góc này nhìn chill quá!',
          likesCount: 12,
          isLiked: true,
          createdAt: now.subtract(const Duration(minutes: 10)),
        ),
        PostCommentModel(
          id: '20000000-0000-4000-8000-000000000002',
          postId: '10000000-0000-4000-8000-000000000001',
          authorId: 'peer-tuan-001',
          authorName: 'Tuấn Nguyễn',
          content: 'Mai mình hẹn học nhóm ở đây nhé.',
          likesCount: 8,
          isLiked: false,
          createdAt: now.subtract(const Duration(minutes: 8)),
        ),
        PostCommentModel(
          id: '20000000-0000-4000-8000-000000000003',
          postId: '10000000-0000-4000-8000-000000000001',
          authorId: 'peer-minhanh-003',
          authorName: 'Minh Anh',
          parentId: '20000000-0000-4000-8000-000000000002',
          content: 'Được nha, 14:00 ở tầng 2 nhé.',
          likesCount: 6,
          isLiked: false,
          createdAt: now.subtract(const Duration(minutes: 6)),
        ),
        PostCommentModel(
          id: '20000000-0000-4000-8000-000000000004',
          postId: '10000000-0000-4000-8000-000000000001',
          authorId: 'peer-linh-002',
          authorName: 'Linh Trần',
          content: 'Mình mang tài liệu UI/UX theo.',
          likesCount: 4,
          isLiked: false,
          createdAt: now.subtract(const Duration(minutes: 4)),
        ),
      ];
      for (final c in comments) {
        await db.insert('post_comments_local', c.toLocalMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }

    final notifCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM notifications_local'),
        ) ??
        0;
    if (notifCount == 0) {
      final notifs = [
        AppNotificationModel(
          id: '30000000-0000-4000-8000-000000000001',
          type: 'deadline',
          title: 'Lab5 sắp đến hạn',
          body: 'Thiết kế UI/UX · Còn 1 ngày',
          targetRoute: '/utilities',
          isRead: false,
          createdAt: now.subtract(const Duration(minutes: 15)),
        ),
        AppNotificationModel(
          id: '30000000-0000-4000-8000-000000000002',
          type: 'message',
          title: 'Minh Anh đã nhắn cho bạn',
          body: 'Mình gửi ảnh tham khảo nhé.',
          targetRoute: '/chat',
          isRead: false,
          createdAt: now.subtract(const Duration(minutes: 25)),
        ),
        AppNotificationModel(
          id: '30000000-0000-4000-8000-000000000003',
          type: 'like',
          title: 'Linh thích bài viết của bạn',
          body: 'Một góc học tập, một chút bình yên.',
          targetRoute:
              '/feed/comments/10000000-0000-4000-8000-000000000001',
          isRead: false,
          createdAt: now.subtract(const Duration(minutes: 48)),
        ),
        AppNotificationModel(
          id: '30000000-0000-4000-8000-000000000004',
          type: 'friend_request',
          title: 'Tuấn gửi lời mời kết bạn',
          body: 'Bạn cùng lớp CNTT 24A',
          targetRoute: '/chat',
          isRead: false,
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
        AppNotificationModel(
          id: '30000000-0000-4000-8000-000000000005',
          type: 'document',
          title: 'Tài liệu mới trong nhóm',
          body: 'Slide UI/UX tuần 6 đã được cập nhật.',
          targetRoute: '/utilities',
          isRead: true,
          createdAt: now.subtract(const Duration(days: 1, hours: 2)),
        ),
        AppNotificationModel(
          id: '30000000-0000-4000-8000-000000000006',
          type: 'grade',
          title: 'Điểm môn UI/UX đã cập nhật',
          body: 'Điểm tổng kết: 8.70',
          targetRoute: '/utilities',
          isRead: true,
          createdAt: now.subtract(const Duration(days: 1, hours: 5)),
        ),
      ];
      for (final n in notifs) {
        await db.insert('notifications_local', n.toLocalMap(currentUserId),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }

    final historyCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM search_history_local'),
        ) ??
        0;
    if (historyCount == 0) {
      const defaults = [
        'Prototype CapGo',
        'Tài liệu Thiết kế UI/UX',
        'Nhóm CNTT 24A',
        'Deadline Lab5',
        'Minh Anh',
      ];
      for (var i = 0; i < defaults.length; i++) {
        final ts = now.subtract(Duration(minutes: i * 10)).toUtc().toIso8601String();
        await db.insert('search_history_local', {
          'id': _uuid.v4(),
          'user_id': currentUserId,
          'query': defaults[i],
          'created_at': ts,
          'updated_at': ts,
        });
      }
    }
  }

  @override
  Future<Set<String>> getLocalAcceptedFriendIds() async {
    final db = await _db.database;
    final rows = await db.query(
      'friendships_local',
      columns: ['peer_id'],
      where: 'status = ?',
      whereArgs: ['accepted'],
    );
    return rows
        .map((r) => (r['peer_id'] as String?)?.trim() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  @override
  Future<List<FeedPostModel>> getPosts({
    String filter = 'all',
    Set<String>? acceptedFriendIds,
    String? currentUserId,
    bool isDemo = false,
  }) async {
    final db = await _db.database;
    final rows = await db.query(
      'posts_local',
      where: filter == 'group' ? 'visibility = ?' : null,
      whereArgs: filter == 'group' ? ['group'] : null,
      orderBy: 'created_at DESC',
    );
    final posts = rows.map(FeedPostModel.fromLocalMap).toList();
    if (filter == 'friends') {
      final friendSet = acceptedFriendIds ?? const <String>{};
      return posts.where((p) {
        if (isDemo) {
          return friendSet.contains(p.authorId) ||
              p.visibility == 'friends' ||
              p.visibility == 'class';
        }
        return friendSet.contains(p.authorId) ||
            (currentUserId != null &&
                p.authorId == currentUserId &&
                p.visibility == 'friends');
      }).toList();
    }
    return posts;
  }

  @override
  Future<void> upsertPost(FeedPostModel post) async {
    final db = await _db.database;
    await db.insert(
      'posts_local',
      post.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> upsertPosts(List<FeedPostModel> posts) async {
    final db = await _db.database;
    final batch = db.batch();
    for (final post in posts) {
      batch.insert(
        'posts_local',
        post.toLocalMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<FeedPostModel?> getPostById(String postId) async {
    final db = await _db.database;
    final rows = await db.query(
      'posts_local',
      where: 'id = ?',
      whereArgs: [postId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FeedPostModel.fromLocalMap(rows.first);
  }

  @override
  Future<void> deletePost(String postId) async {
    final db = await _db.database;
    await db.delete('posts_local', where: 'id = ?', whereArgs: [postId]);
    await db
        .delete('post_comments_local', where: 'post_id = ?', whereArgs: [postId]);
  }

  @override
  Future<List<PostCommentModel>> getComments(String postId) async {
    final db = await _db.database;
    final rows = await db.query(
      'post_comments_local',
      where: 'post_id = ?',
      whereArgs: [postId],
      orderBy: 'created_at ASC',
    );
    return rows.map(PostCommentModel.fromLocalMap).toList();
  }

  @override
  Future<void> upsertComments(
    String postId,
    List<PostCommentModel> comments,
  ) async {
    if (comments.isEmpty) return;
    final db = await _db.database;
    final batch = db.batch();
    for (final c in comments) {
      batch.insert(
        'post_comments_local',
        c.toLocalMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
    final count = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM post_comments_local WHERE post_id = ?',
            [postId],
          ),
        ) ??
        comments.length;
    await db.rawUpdate(
      'UPDATE posts_local SET comments_count = ? WHERE id = ?',
      [count, postId],
    );
  }

  @override
  Future<void> insertComment(PostCommentModel comment) async {
    final db = await _db.database;
    await db.insert(
      'post_comments_local',
      comment.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await db.rawUpdate(
      'UPDATE posts_local SET comments_count = comments_count + 1 WHERE id = ?',
      [comment.postId],
    );
  }

  @override
  Future<PostCommentModel?> getCommentById(String commentId) async {
    final db = await _db.database;
    final rows = await db.query(
      'post_comments_local',
      where: 'id = ?',
      whereArgs: [commentId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PostCommentModel.fromLocalMap(rows.first);
  }

  @override
  Future<void> updateComment(PostCommentModel comment) async {
    final db = await _db.database;
    await db.update(
      'post_comments_local',
      comment.toLocalMap(),
      where: 'id = ?',
      whereArgs: [comment.id],
    );
  }

  @override
  Future<List<AppNotificationModel>> getNotifications({String? userId}) async {
    final db = await _db.database;
    final rows = await db.query(
      'notifications_local',
      where: (userId != null && userId.isNotEmpty) ? 'user_id = ?' : null,
      whereArgs: (userId != null && userId.isNotEmpty) ? [userId] : null,
      orderBy: 'created_at DESC',
    );
    return rows.map(AppNotificationModel.fromLocalMap).toList();
  }

  @override
  Future<void> upsertNotifications(
    List<AppNotificationModel> items,
    String userId,
  ) async {
    final db = await _db.database;
    final readRows = await db.query(
      'notifications_local',
      columns: ['id'],
      where: 'user_id = ? AND is_read = 1',
      whereArgs: [userId],
    );
    final readIds = readRows.map((r) => r['id'] as String).toSet();

    final batch = db.batch();
    for (final n in items) {
      final map = n.toLocalMap(userId);
      if (readIds.contains(n.id)) {
        map['is_read'] = 1;
      }
      batch.insert(
        'notifications_local',
        map,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> markNotificationRead(String id) async {
    final db = await _db.database;
    await db.update(
      'notifications_local',
      {
        'is_read': 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> markAllNotificationsRead({String? userId}) async {
    final db = await _db.database;
    await db.update(
      'notifications_local',
      {
        'is_read': 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: (userId != null && userId.isNotEmpty) ? 'user_id = ?' : null,
      whereArgs: (userId != null && userId.isNotEmpty) ? [userId] : null,
    );
  }

  @override
  Future<List<String>> getSearchHistory() async {
    final db = await _db.database;
    final rows = await db.query(
      'search_history_local',
      orderBy: 'created_at DESC',
      limit: 10,
    );
    return rows.map((r) => r['query'] as String).toList();
  }

  @override
  Future<void> addSearchQuery(String query, String userId) async {
    final clean = query.trim();
    if (clean.isEmpty) return;
    final db = await _db.database;
    await db.delete(
      'search_history_local',
      where: 'LOWER(query) = ?',
      whereArgs: [clean.toLowerCase()],
    );
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await db.insert('search_history_local', {
      'id': _uuid.v4(),
      'user_id': userId,
      'query': clean,
      'created_at': nowIso,
      'updated_at': nowIso,
    });
  }

  @override
  Future<void> removeSearchQuery(String query) async {
    final db = await _db.database;
    await db.delete(
      'search_history_local',
      where: 'query = ?',
      whereArgs: [query],
    );
  }

  @override
  Future<void> clearSearchHistory() async {
    final db = await _db.database;
    await db.delete('search_history_local');
  }

  @override
  Future<List<SearchResultItem>> searchLocal({
    required String? documentOwner,
    required String query,
    required SearchFilter filter,
  }) async {
    final q = query.toLowerCase();
    final posts = await getPosts();
    final results = <SearchResultItem>[];

    for (final p in posts) {
      final hasAttachment = p.imageUrls.isNotEmpty;
      final isInClass = p.visibility == 'class' ||
          p.authorSubtitle.contains('CNTT') ||
          p.hashtags.any((h) => h.toLowerCase().contains('cntt'));

      results.add(
        SearchResultItem(
          id: p.id,
          type: 'post',
          title: '${p.authorName} · ${p.topic}',
          subtitle: p.content.replaceAll('\n', ' '),
          targetRoute: '/feed/comments/${p.id}',
          isSaved: p.isSaved,
          hasAttachment: hasAttachment,
          isInClass: isInClass,
          createdAt: p.createdAt,
        ),
      );
    }

    // Dữ liệu học liệu & liên hệ mẫu có sẵn để tìm kiếm toàn app
    final now = DateTime.now();
    results.addAll([
      SearchResultItem(
        id: 'doc-uiux-1',
        type: 'document',
        title: 'Tài liệu Thiết kế UI/UX · Mood Paper & Coffee',
        subtitle: 'PDF · 1.2 MB · Lớp CNTT 24A',
        targetRoute: '/utilities',
        isSaved: true,
        hasAttachment: true,
        isInClass: true,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      SearchResultItem(
        id: 'doc-lab5-2',
        type: 'document',
        title: 'Deadline Lab5 · Prototype CapGo',
        subtitle: 'Bài tập Thiết kế UI/UX · Hạn 15/10',
        targetRoute: '/utilities',
        isSaved: false,
        hasAttachment: true,
        isInClass: true,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      SearchResultItem(
        id: 'person-ma',
        type: 'person',
        title: 'Minh Anh',
        subtitle: 'Bạn cùng lớp CNTT 24A · Nhóm UI/UX',
        targetRoute: '/chat',
        isSaved: false,
        hasAttachment: false,
        isInClass: true,
        createdAt: now,
      ),
      SearchResultItem(
        id: 'person-tuan',
        type: 'person',
        title: 'Tuấn Nguyễn',
        subtitle: 'Lớp CNTT 24A · Nhóm UI/UX',
        targetRoute: '/chat',
        isSaved: false,
        hasAttachment: false,
        isInClass: true,
        createdAt: now,
      ),
    ]);

    // Thêm từ documents_local nếu có
    final db = await _db.database;
    final docRows = await db.query(
      'documents_local',
      where: 'user_id = ?',
      whereArgs: [documentOwner],
    );
    for (final d in docRows) {
      results.add(
        SearchResultItem(
          id: d['id'] as String,
          type: 'document',
          title: (d['title'] as String?) ?? 'Tài liệu',
          subtitle: (d['content_text'] as String?) ?? 'Tài liệu học tập',
          targetRoute: '/utilities',
          isSaved: d['is_saved'] == 1,
          hasAttachment: true,
          isInClass: d['access_level'] == 'class',
          createdAt: DateTime.tryParse((d['updated_at'] as String?) ?? '') ??
              now,
        ),
      );
    }

    return results.where((item) {
      if (q.isNotEmpty) {
        final text = '${item.title} ${item.subtitle}'.toLowerCase();
        if (!text.contains(q)) return false;
      }
      if (filter.classOnly && !item.isInClass) return false;
      if (filter.savedOnly && !item.isSaved) return false;
      if (filter.withAttachmentOnly && !item.hasAttachment) return false;
      if (filter.contentType != 'all' && item.type != filter.contentType) {
        return false;
      }
      if (filter.timeRange == 'today') {
        final diff = now.difference(item.createdAt);
        if (diff.inHours >= 24) return false;
      } else if (filter.timeRange == 'week') {
        final diff = now.difference(item.createdAt);
        if (diff.inDays > 7) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}

/// Helper giữ import `dart:convert` có ích nếu cần mở rộng serialize.
String encodeJsonList(List<String> values) => jsonEncode(values);
