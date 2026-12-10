import 'package:capgo/features/profile/domain/services/password_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PasswordValidator', () {
    test('checks all 4 criteria accurately', () {
      final weak = PasswordValidator.evaluate('abc');
      expect(weak.hasMinLength, isFalse);
      expect(weak.hasUppercase, isFalse);
      expect(weak.hasDigit, isFalse);
      expect(weak.hasSpecialChar, isFalse);
      expect(weak.metCount, 0);
      expect(weak.isStrong, isFalse);

      final partial = PasswordValidator.evaluate('Abc12345');
      expect(partial.hasMinLength, isTrue);
      expect(partial.hasUppercase, isTrue);
      expect(partial.hasDigit, isTrue);
      expect(partial.hasSpecialChar, isFalse);
      expect(partial.metCount, 3);
      expect(partial.isStrong, isFalse);

      final strong = PasswordValidator.evaluate('VkuCapGo2026!');
      expect(strong.hasMinLength, isTrue);
      expect(strong.hasUppercase, isTrue);
      expect(strong.hasDigit, isTrue);
      expect(strong.hasSpecialChar, isTrue);
      expect(strong.metCount, 4);
      expect(strong.isStrong, isTrue);
    });
  });
}
