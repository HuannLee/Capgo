import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/env_config.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../domain/entities/profile_entities.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_local_datasource.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileLocalDataSource _local;
  final SyncEngine _syncEngine;
  final Uuid _uuid = const Uuid();

  ProfileRepositoryImpl({
    required ProfileLocalDataSource local,
    required SyncEngine syncEngine,
  })  : _local = local,
        _syncEngine = syncEngine;

  @override
  Future<Either<Failure, ProfileBundle>> loadBundle({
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
    try {
      final bundle = await _local.loadBundle(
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
      return right(bundle);
    } on Exception {
      return left(
        const CacheFailure('Không thể tải dữ liệu hồ sơ từ thiết bị.'),
      );
    }
  }

  @override
  Future<Either<Failure, ExtendedUserProfile>> updateProfile({
    required String userId,
    required String fullName,
    required String username,
    required String bio,
  }) async {
    try {
      final current = await _local.getOrCreateProfile(userId: userId);
      final updated = current.copyWith(
        fullName: fullName,
        username: username,
        bio: bio,
      );
      await _local.updateProfileRow(updated);
      await _enqueueProfileSync(updated);
      return right(updated);
    } on Exception {
      return left(const CacheFailure('Không thể cập nhật hồ sơ cá nhân.'));
    }
  }

  @override
  Future<Either<Failure, ExtendedUserProfile>> updateStudentInfo({
    required String userId,
    required String university,
    required String major,
    required String className,
    required String cohort,
    required String studentId,
  }) async {
    try {
      final current = await _local.getOrCreateProfile(userId: userId);
      final updated = current.copyWith(
        university: university,
        major: major,
        className: className,
        cohort: cohort,
        studentId: studentId,
      );
      await _local.updateProfileRow(updated);
      await _enqueueProfileSync(updated);
      return right(updated);
    } on Exception {
      return left(const CacheFailure('Không thể cập nhật thông tin sinh viên.'));
    }
  }

  @override
  Future<Either<Failure, ExtendedUserProfile>> updateAvatar({
    required String userId,
    String? avatarUrl,
  }) async {
    try {
      final current = await _local.getOrCreateProfile(userId: userId);
      final updated = avatarUrl == null
          ? current.copyWith(clearAvatar: true)
          : current.copyWith(avatarUrl: avatarUrl);
      await _local.updateProfileRow(updated);
      await _enqueueProfileSync(updated);
      return right(updated);
    } on Exception {
      return left(const CacheFailure('Không thể cập nhật ảnh đại diện.'));
    }
  }

  @override
  Future<Either<Failure, ExtendedUserProfile>> updatePrivacy({
    required String userId,
    required PrivacySettings settings,
  }) async {
    try {
      final current = await _local.getOrCreateProfile(userId: userId);
      final updated = current.copyWith(privacySettings: settings);
      await _local.updateProfileRow(updated);
      await _enqueueProfileSync(updated);
      return right(updated);
    } on Exception {
      return left(const CacheFailure('Không thể cập nhật quyền riêng tư.'));
    }
  }

  @override
  Future<Either<Failure, ExtendedUserProfile>> updateNotifications({
    required String userId,
    required NotificationSettings settings,
  }) async {
    try {
      final current = await _local.getOrCreateProfile(userId: userId);
      final updated = current.copyWith(notificationSettings: settings);
      await _local.updateProfileRow(updated);
      await _enqueueProfileSync(updated);
      return right(updated);
    } on Exception {
      return left(const CacheFailure('Không thể cập nhật cài đặt thông báo.'));
    }
  }

  @override
  Future<Either<Failure, ExtendedUserProfile>> updateAppearance({
    required String userId,
    required String themeMode,
    required String fontScale,
    required bool reduceMotion,
    required String language,
  }) async {
    try {
      final current = await _local.getOrCreateProfile(userId: userId);
      final updated = current.copyWith(
        themeMode: themeMode,
        fontScale: fontScale,
        reduceMotion: reduceMotion,
        language: language,
      );
      await _local.updateProfileRow(updated);
      await _enqueueProfileSync(updated);
      return right(updated);
    } on Exception {
      return left(
        const CacheFailure('Không thể lưu tuỳ chỉnh giao diện & ngôn ngữ.'),
      );
    }
  }

  @override
  Future<Either<Failure, Unit>> changePassword({
    required String userId,
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      if (EnvConfig.isSupabaseConfigured) {
        try {
          final client = Supabase.instance.client;
          if (client.auth.currentUser != null) {
            await client.auth.updateUser(UserAttributes(password: newPassword));
          }
        } on AuthApiException catch (e) {
          return left(AuthFailure(e.message));
        } catch (_) {
          // Ngoại tuyến hoặc demo: vẫn cho cập nhật hash cục bộ
        }
      }
      await _local.updateLocalPassword(userId: userId, newPassword: newPassword);
      return right(unit);
    } on Exception {
      return left(const CacheFailure('Không thể đổi mật khẩu.'));
    }
  }

  @override
  Future<Either<Failure, SavedItem>> addSavedItem({
    required String userId,
    required String itemType,
    required String title,
    String subtitle = '',
    String? url,
  }) async {
    try {
      final item = SavedItem(
        id: _uuid.v4(),
        userId: userId,
        itemType: itemType,
        title: title,
        subtitle: subtitle,
        url: url,
        createdAt: DateTime.now(),
      );
      final saved = await _local.addSavedItem(item);
      await _syncEngine.enqueue(
        tableName: 'saved_items',
        recordId: saved.id,
        operation: SyncOperation.upsert,
        payload: {
          'id': saved.id,
          'user_id': saved.userId,
          'item_type': saved.itemType,
          'reference_id': saved.referenceId,
          'title': saved.title,
          'subtitle': saved.subtitle.isEmpty ? null : saved.subtitle,
          'url': saved.url,
          'created_at': saved.createdAt.toUtc().toIso8601String(),
          'updated_at': saved.createdAt.toUtc().toIso8601String(),
        },
      );
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể lưu vào kho nội dung.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> removeSavedItem({
    required String userId,
    required String itemId,
  }) async {
    try {
      await _local.removeSavedItem(userId: userId, itemId: itemId);
      if (!itemId.startsWith('saved-post-')) {
        await _syncEngine.enqueue(
          tableName: 'saved_items',
          recordId: itemId,
          operation: SyncOperation.delete,
          payload: {'id': itemId, 'user_id': userId},
        );
      }
      return right(unit);
    } on Exception {
      return left(const CacheFailure('Không thể xóa nội dung đã lưu.'));
    }
  }

  @override
  Future<Either<Failure, BlockedUserItem>> blockUser({
    required String userId,
    required String blockedName,
    String blockedUsername = '',
  }) async {
    try {
      final item = BlockedUserItem(
        id: _uuid.v4(),
        userId: userId,
        blockedUserId: _uuid.v4(),
        blockedName: blockedName,
        blockedUsername: blockedUsername,
        createdAt: DateTime.now(),
      );
      final saved = await _local.blockUser(item);
      await _syncEngine.enqueue(
        tableName: 'blocked_users',
        recordId: saved.id,
        operation: SyncOperation.upsert,
        payload: {
          'id': saved.id,
          'user_id': saved.userId,
          'blocked_user_id': saved.blockedUserId,
          'created_at': saved.createdAt.toUtc().toIso8601String(),
          'updated_at': saved.createdAt.toUtc().toIso8601String(),
        },
      );
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể thêm người dùng vào danh sách chặn.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> unblockUser({
    required String userId,
    required String blockId,
  }) async {
    try {
      await _local.unblockUser(userId: userId, blockId: blockId);
      await _syncEngine.enqueue(
        tableName: 'blocked_users',
        recordId: blockId,
        operation: SyncOperation.delete,
        payload: {'id': blockId, 'user_id': userId},
      );
      return right(unit);
    } on Exception {
      return left(const CacheFailure('Không thể bỏ chặn người dùng.'));
    }
  }

  Future<void> _enqueueProfileSync(ExtendedUserProfile p) async {
    await _syncEngine.enqueue(
      tableName: 'profiles',
      recordId: p.id,
      operation: SyncOperation.upsert,
      payload: {
        'id': p.id,
        'full_name': p.fullName,
        'username': p.username,
        'email': p.email,
        'student_id': p.studentId,
        'class_name': p.className,
        'major': p.major,
        'cohort': p.cohort,
        'university': p.university,
        'bio': p.bio,
        'avatar_url': p.avatarUrl,
        'theme_mode': p.themeMode,
        'font_scale': p.fontScale,
        'reduce_motion': p.reduceMotion,
        'language': p.language,
        'privacy_settings': p.privacySettings.toJson(),
        'notification_settings': p.notificationSettings.toJson(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }
}
