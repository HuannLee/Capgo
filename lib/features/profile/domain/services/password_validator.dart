import '../entities/profile_entities.dart';

abstract final class PasswordValidator {
  static final RegExp _upperRegex = RegExp(r'[A-Z]');
  static final RegExp _digitRegex = RegExp(r'[0-9]');
  static final RegExp _specialRegex = RegExp(r'[!@#$%^&*(),.?":{}|<>_\-\[\]/\\+=~`]');

  /// Kiểm tra độ mạnh mật khẩu theo đúng 4 tiêu chí bảo mật (08.08).
  static PasswordStrengthReport evaluate(String password) {
    return PasswordStrengthReport(
      hasMinLength: password.length >= 8,
      hasUppercase: _upperRegex.hasMatch(password),
      hasDigit: _digitRegex.hasMatch(password),
      hasSpecialChar: _specialRegex.hasMatch(password),
    );
  }
}
