import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/user_profile_model.dart';

abstract class AuthLocalDataSource {
  Future<UserProfileModel?> getCachedUser();
  Future<void> cacheUser(UserProfileModel user, {String? password});
  Future<UserProfileModel?> verifyLocalAccount(String email, String password);
  Future<void> updateLocalPassword(String identifier, String newPassword);
  Future<void> clearSession();
  Future<void> seedDemoOfflineDataIfEmpty(UserProfileModel user);
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  static const _activeUserIdKey = 'capgo_active_user_id';
  static const demoEmail = 'demo@vku.udn.vn';
  static const demoPass = 'VkuCapstone2026!';

  final AppDatabase _db;
  final FlutterSecureStorage _secureStorage;

  AuthLocalDataSourceImpl(this._db, this._secureStorage);

  @override
  Future<UserProfileModel?> getCachedUser() async {
    try {
      final activeId = await _secureStorage.read(key: _activeUserIdKey);
      if (activeId == null) return null;
      final db = await _db.database;
      final rows = await db.query(
        'profiles_local',
        where: 'id = ?',
        whereArgs: [activeId],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return UserProfileModel.fromJson(rows.first);
    } catch (e) {
      throw CacheException('Không thể đọc phiên đăng nhập cục bộ: $e');
    }
  }

  @override
  Future<void> cacheUser(UserProfileModel user, {String? password}) async {
    try {
      final db = await _db.database;
      final existing = await db.query(
        'profiles_local',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [user.id],
        limit: 1,
      );
      if (existing.isEmpty) {
        await db.insert(
          'profiles_local',
          user.toJson(passwordHash: password),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } else {
        await db.update(
          'profiles_local',
          {
            'full_name': user.fullName,
            'username': user.username,
            'email': user.email,
            'student_id': user.studentId,
            'class_name': user.className,
            'major': user.major,
            'university': user.university,
            'bio': user.bio,
            'password_hash': ?password,
            if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty)
              'avatar_url': user.avatarUrl,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [user.id],
        );
      }
      await _secureStorage.write(key: _activeUserIdKey, value: user.id);
    } catch (e) {
      throw CacheException('Không thể lưu phiên đăng nhập: $e');
    }
  }

  @override
  Future<UserProfileModel?> verifyLocalAccount(
    String email,
    String password,
  ) async {
    final db = await _db.database;
    final normalized = email.trim().toLowerCase();

    // Tài khoản demo chuẩn VKU luôn hoạt động offline
    if (normalized == demoEmail && password == demoPass) {
      final demoUser = const UserProfileModel(
        id: '00000000-0000-4000-8000-000000000001',
        fullName: 'Nguyễn An',
        username: 'nguyenan',
        email: demoEmail,
        studentId: 'SV240001',
        className: 'CNTT 24A',
        university: 'Đại học CNTT & TT Việt - Hàn (VKU)',
      );
      await cacheUser(demoUser, password: demoPass);
      await seedDemoOfflineDataIfEmpty(demoUser);
      return demoUser;
    }

    final rows = await db.query(
      'profiles_local',
      where: 'LOWER(email) = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final storedPass = rows.first['password_hash'] as String?;
    if (storedPass == null || storedPass != password) {
      return null;
    }
    final user = UserProfileModel.fromJson(rows.first);
    await _secureStorage.write(key: _activeUserIdKey, value: user.id);
    return user;
  }

  @override
  Future<void> updateLocalPassword(String identifier, String newPassword) async {
    final db = await _db.database;
    final key = identifier.trim().toLowerCase();
    final updated = await db.update(
      'profiles_local',
      {
        'password_hash': newPassword,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'LOWER(email) = ? OR LOWER(student_id) = ?',
      whereArgs: [key, key],
    );
    if (updated == 0 && key != demoEmail && key != 'sv240001') {
      throw const AuthException('Không tìm thấy tài khoản khớp email hoặc mã SV.');
    }
  }

  @override
  Future<void> clearSession() async {
    await _secureStorage.delete(key: _activeUserIdKey);
  }

  @override
  Future<void> seedDemoOfflineDataIfEmpty(UserProfileModel user) async {
    final db = await _db.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final existing = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM transactions_local'),
        ) ??
        0;
    if (existing > 0) return;

    await db.insert('posts_local', {
      'id': 'post-demo-1',
      'author_id': user.id,
      'author_name': 'Minh Anh',
      'content':
          'Một góc học tập, một chút bình yên. Mình vừa hoàn thành prototype đầu tiên cho CapGo!',
      'topic': 'Nhóm UI/UX',
      'visibility': 'group',
      'likes_count': 24,
      'comments_count': 6,
      'created_at': nowIso,
      'updated_at': nowIso,
    });

    await db.insert('transactions_local', {
      'id': 'tx-demo-1',
      'user_id': user.id,
      'type': 'expense',
      'amount': 50000,
      'category': 'Ăn uống',
      'note': 'Ăn trưa cơm gà căn tin',
      'merchant_name': 'BẾP NHỎ SINH VIÊN',
      'transaction_date': nowIso,
      'updated_at': nowIso,
    });
    await db.insert('transactions_local', {
      'id': 'tx-demo-2',
      'user_id': user.id,
      'type': 'income',
      'amount': 6000000,
      'category': 'Thu nhập',
      'note': 'Gia đình hỗ trợ & học bổng tháng 12',
      'merchant_name': 'VKU',
      'transaction_date': nowIso,
      'updated_at': nowIso,
    });

    await db.insert('deadlines_local', {
      'id': 'dl-demo-1',
      'user_id': user.id,
      'course_name': 'Thiết kế UI/UX',
      'title': 'Hoàn thành Lab5 Prototype CapGo',
      'due_at': DateTime.now().add(const Duration(days: 1)).toIso8601String(),
      'status': 'in_progress',
      'updated_at': nowIso,
    });
  }
}
