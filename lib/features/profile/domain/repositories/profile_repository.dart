import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/profile_entities.dart';

abstract class ProfileRepository {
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
  });

  Future<Either<Failure, ExtendedUserProfile>> updateProfile({
    required String userId,
    required String fullName,
    required String username,
    required String bio,
  });

  Future<Either<Failure, ExtendedUserProfile>> updateStudentInfo({
    required String userId,
    required String university,
    required String major,
    required String className,
    required String cohort,
    required String studentId,
  });

  Future<Either<Failure, ExtendedUserProfile>> updateAvatar({
    required String userId,
    String? avatarUrl,
  });

  Future<Either<Failure, ExtendedUserProfile>> updatePrivacy({
    required String userId,
    required PrivacySettings settings,
  });

  Future<Either<Failure, ExtendedUserProfile>> updateNotifications({
    required String userId,
    required NotificationSettings settings,
  });

  Future<Either<Failure, ExtendedUserProfile>> updateAppearance({
    required String userId,
    required String themeMode,
    required String fontScale,
    required bool reduceMotion,
    required String language,
  });

  Future<Either<Failure, Unit>> changePassword({
    required String userId,
    required String email,
    required String currentPassword,
    required String newPassword,
  });

  Future<Either<Failure, SavedItem>> addSavedItem({
    required String userId,
    required String itemType,
    required String title,
    String subtitle = '',
    String? url,
  });

  Future<Either<Failure, Unit>> removeSavedItem({
    required String userId,
    required String itemId,
  });

  Future<Either<Failure, BlockedUserItem>> blockUser({
    required String userId,
    required String blockedName,
    String blockedUsername = '',
  });

  Future<Either<Failure, Unit>> unblockUser({
    required String userId,
    required String blockId,
  });
}
