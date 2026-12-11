import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/vku_constants.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user_profile.dart';
import '../repositories/auth_repository.dart';

class GetCurrentUserUseCase {
  final AuthRepository _repository;
  const GetCurrentUserUseCase(this._repository);

  Future<Either<Failure, UserProfile?>> call() => _repository.getCurrentUser();
}

class LoginUseCase {
  final AuthRepository _repository;
  const LoginUseCase(this._repository);

  Future<Either<Failure, UserProfile>> call({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      return const Left(
        ValidationFailure('Email chưa hợp lệ. Vui lòng kiểm tra lại.'),
      );
    }
    if (password.isEmpty) {
      return const Left(
        ValidationFailure('Vui lòng nhập mật khẩu để đăng nhập.'),
      );
    }
    return _repository.login(
      email: trimmedEmail,
      password: password,
      rememberMe: rememberMe,
    );
  }
}

class RegisterUseCase {
  final AuthRepository _repository;
  const RegisterUseCase(this._repository);

  Future<Either<Failure, UserProfile>> call({
    required String fullName,
    required String studentId,
    required String className,
    String major = '',
    String university = VkuConstants.universityName,
    required String email,
    required String password,
    required bool acceptedTerms,
  }) async {
    if (fullName.trim().isEmpty ||
        studentId.trim().isEmpty ||
        className.trim().isEmpty) {
      return const Left(
        ValidationFailure('Vui lòng điền đầy đủ thông tin sinh viên.'),
      );
    }
    if (major.trim().isEmpty) {
      return const Left(
        ValidationFailure('Vui lòng chọn ngành học của bạn tại VKU.'),
      );
    }
    if (!email.trim().contains('@')) {
      return const Left(ValidationFailure('Email đăng ký chưa hợp lệ.'));
    }
    if (password.length < 8) {
      return const Left(
        ValidationFailure('Mật khẩu cần ít nhất 8 ký tự để bảo vệ tài khoản.'),
      );
    }
    if (!acceptedTerms) {
      return const Left(
        ValidationFailure('Bạn cần đồng ý Điều khoản & Chính sách riêng tư.'),
      );
    }
    return _repository.register(
      fullName: fullName.trim(),
      studentId: studentId.trim(),
      className: className.trim(),
      major: major.trim(),
      university: university.trim().isEmpty
          ? VkuConstants.universityName
          : university.trim(),
      email: email.trim(),
      password: password,
    );
  }
}

class ResetPasswordUseCase {
  final AuthRepository _repository;
  const ResetPasswordUseCase(this._repository);

  Future<Either<Failure, Unit>> call({
    required String identifier,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (identifier.trim().isEmpty) {
      return const Left(
        ValidationFailure('Nhập email hoặc mã sinh viên đã liên kết.'),
      );
    }
    if (newPassword.length < 8) {
      return const Left(
        ValidationFailure('Mật khẩu mới phải có ít nhất 8 ký tự.'),
      );
    }
    if (newPassword != confirmPassword) {
      return const Left(ValidationFailure('Hai mật khẩu chưa trùng khớp.'));
    }
    return _repository.resetPassword(
      identifier: identifier.trim(),
      newPassword: newPassword,
    );
  }
}

class LogoutUseCase {
  final AuthRepository _repository;
  const LogoutUseCase(this._repository);

  Future<Either<Failure, Unit>> call() => _repository.logout();
}

class DeleteAccountUseCase {
  final AuthRepository _repository;
  const DeleteAccountUseCase(this._repository);

  Future<Either<Failure, Unit>> call() => _repository.deleteAccount();
}
