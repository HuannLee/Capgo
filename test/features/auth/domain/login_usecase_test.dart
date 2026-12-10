import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:capgo/features/auth/domain/repositories/auth_repository.dart';
import 'package:capgo/features/auth/domain/usecases/auth_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late LoginUseCase useCase;
  late MockAuthRepository mockRepo;

  setUp(() {
    mockRepo = MockAuthRepository();
    useCase = LoginUseCase(mockRepo);
  });

  const tUser = UserProfile(
    id: 'u1',
    fullName: 'Nguyễn An',
    username: 'nguyenan',
    email: 'demo@vku.udn.vn',
    studentId: 'SV240001',
    className: 'CNTT 24A',
    university: 'VKU',
  );

  test('trả về ValidationFailure khi email không hợp lệ và không gọi repo',
      () async {
    final result = await useCase(email: 'invalid-email', password: 'secret');

    expect(result, isA<Left<Failure, UserProfile>>());
    verifyZeroInteractions(mockRepo);
  });

  test('trả về UserProfile khi đăng nhập đúng thông tin', () async {
    when(
      () => mockRepo.login(
        email: 'demo@vku.udn.vn',
        password: 'VkuCapstone2026!',
        rememberMe: true,
      ),
    ).thenAnswer((_) async => const Right(tUser));

    final result = await useCase(
      email: 'demo@vku.udn.vn',
      password: 'VkuCapstone2026!',
    );

    expect(result, const Right(tUser));
    verify(
      () => mockRepo.login(
        email: 'demo@vku.udn.vn',
        password: 'VkuCapstone2026!',
        rememberMe: true,
      ),
    ).called(1);
  });
}
