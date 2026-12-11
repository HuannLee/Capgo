import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/profile_entities.dart';
import '../repositories/profile_repository.dart';
import '../services/password_validator.dart';

class GetProfileBundleUseCase {
  final ProfileRepository _repository;
  const GetProfileBundleUseCase(this._repository);

  Future<Either<Failure, ProfileBundle>> call({
    required String userId,
    String? userEmail,
    String? fallbackFullName,
    String? fallbackUsername,
    String? fallbackStudentId,
    String? fallbackClassName,
    String? fallbackMajor,
    String? fallbackUniversity,
    String? fallbackBio,
  }) =>
      _repository.loadBundle(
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
}

class UpdateProfileUseCase {
  final ProfileRepository _repository;
  const UpdateProfileUseCase(this._repository);

  Future<Either<Failure, ExtendedUserProfile>> call({
    required String userId,
    required String fullName,
    required String username,
    required String bio,
  }) async {
    if (fullName.trim().isEmpty) {
      return left(const ValidationFailure('Họ và tên không được để trống.'));
    }
    if (username.trim().length < 3) {
      return left(
        const ValidationFailure('Tên người dùng phải có ít nhất 3 ký tự.'),
      );
    }
    return _repository.updateProfile(
      userId: userId,
      fullName: fullName.trim(),
      username: username.trim().replaceAll(' ', '_'),
      bio: bio.trim(),
    );
  }

  Future<Either<Failure, ExtendedUserProfile>> updateAvatar({
    required String userId,
    String? avatarUrl,
  }) =>
      _repository.updateAvatar(userId: userId, avatarUrl: avatarUrl);
}

class UpdateStudentInfoUseCase {
  final ProfileRepository _repository;
  const UpdateStudentInfoUseCase(this._repository);

  Future<Either<Failure, ExtendedUserProfile>> call({
    required String userId,
    required String university,
    required String major,
    required String className,
    required String cohort,
    required String studentId,
  }) async {
    if (university.trim().isEmpty ||
        className.trim().isEmpty ||
        studentId.trim().isEmpty) {
      return left(
        const ValidationFailure(
          'Vui lòng nhập đầy đủ Trường, Lớp và Mã sinh viên.',
        ),
      );
    }
    return _repository.updateStudentInfo(
      userId: userId,
      university: university.trim(),
      major: major.trim().isEmpty ? 'Công nghệ thông tin' : major.trim(),
      className: className.trim(),
      cohort: cohort.trim().isEmpty ? '2024 – 2028' : cohort.trim(),
      studentId: studentId.trim(),
    );
  }
}

class UpdateSettingsUseCase {
  final ProfileRepository _repository;
  const UpdateSettingsUseCase(this._repository);

  Future<Either<Failure, ExtendedUserProfile>> updatePrivacy({
    required String userId,
    required PrivacySettings settings,
  }) =>
      _repository.updatePrivacy(userId: userId, settings: settings);

  Future<Either<Failure, ExtendedUserProfile>> updateNotifications({
    required String userId,
    required NotificationSettings settings,
  }) =>
      _repository.updateNotifications(userId: userId, settings: settings);

  Future<Either<Failure, ExtendedUserProfile>> updateAppearance({
    required String userId,
    required String themeMode,
    required String fontScale,
    required bool reduceMotion,
    required String language,
  }) =>
      _repository.updateAppearance(
        userId: userId,
        themeMode: themeMode,
        fontScale: fontScale,
        reduceMotion: reduceMotion,
        language: language,
      );
}

class ChangePasswordUseCase {
  final ProfileRepository _repository;
  const ChangePasswordUseCase(this._repository);

  Future<Either<Failure, Unit>> call({
    required String userId,
    required String email,
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (currentPassword.isEmpty) {
      return left(const ValidationFailure('Vui lòng nhập mật khẩu hiện tại.'));
    }
    final report = PasswordValidator.evaluate(newPassword);
    if (!report.isStrong) {
      return left(
        const ValidationFailure(
          'Mật khẩu mới cần đủ ≥ 8 ký tự, có chữ hoa, số và ký tự đặc biệt.',
        ),
      );
    }
    if (newPassword != confirmPassword) {
      return left(
        const ValidationFailure('Mật khẩu xác nhận không khớp với mật khẩu mới.'),
      );
    }
    return _repository.changePassword(
      userId: userId,
      email: email,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}

class ManageSavedItemsUseCase {
  final ProfileRepository _repository;
  const ManageSavedItemsUseCase(this._repository);

  Future<Either<Failure, SavedItem>> add({
    required String userId,
    required String itemType,
    required String title,
    String subtitle = '',
    String? url,
  }) async {
    if (title.trim().isEmpty) {
      return left(const ValidationFailure('Tiêu đề mục lưu không được trống.'));
    }
    if (itemType != 'post' && itemType != 'document' && itemType != 'link') {
      return left(const ValidationFailure('Loại nội dung lưu không hợp lệ.'));
    }
    return _repository.addSavedItem(
      userId: userId,
      itemType: itemType,
      title: title.trim(),
      subtitle: subtitle.trim(),
      url: url?.trim().isEmpty ?? true ? null : url!.trim(),
    );
  }

  Future<Either<Failure, Unit>> remove({
    required String userId,
    required String itemId,
  }) =>
      _repository.removeSavedItem(userId: userId, itemId: itemId);
}

class ManageBlockedUsersUseCase {
  final ProfileRepository _repository;
  const ManageBlockedUsersUseCase(this._repository);

  Future<Either<Failure, BlockedUserItem>> block({
    required String userId,
    required String blockedName,
    String blockedUsername = '',
  }) async {
    if (blockedName.trim().isEmpty) {
      return left(
        const ValidationFailure('Vui lòng nhập tên người dùng cần chặn.'),
      );
    }
    return _repository.blockUser(
      userId: userId,
      blockedName: blockedName.trim(),
      blockedUsername: blockedUsername.trim(),
    );
  }

  Future<Either<Failure, Unit>> unblock({
    required String userId,
    required String blockId,
  }) =>
      _repository.unblockUser(userId: userId, blockId: blockId);
}
