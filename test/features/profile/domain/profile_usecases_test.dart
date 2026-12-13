import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/features/profile/domain/entities/profile_entities.dart';
import 'package:capgo/features/profile/domain/repositories/profile_repository.dart';
import 'package:capgo/features/profile/domain/usecases/profile_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late _MockProfileRepository mockRepo;
  late UpdateProfileUseCase updateProfile;
  late ChangePasswordUseCase changePassword;
  late ManageSavedItemsUseCase manageSaved;

  setUp(() {
    mockRepo = _MockProfileRepository();
    updateProfile = UpdateProfileUseCase(mockRepo);
    changePassword = ChangePasswordUseCase(mockRepo);
    manageSaved = ManageSavedItemsUseCase(mockRepo);
  });

  test('UpdateProfileUseCase rejects blank name or short username', () async {
    final blankName = await updateProfile(
      userId: 'u1',
      fullName: '   ',
      username: 'huan',
      bio: '',
    );
    expect(blankName.isLeft(), isTrue);

    final shortUser = await updateProfile(
      userId: 'u1',
      fullName: 'HuannLee',
      username: 'ab',
      bio: '',
    );
    expect(shortUser.isLeft(), isTrue);
  });

  test('ChangePasswordUseCase enforces password strength and confirmation match', () async {
    final weak = await changePassword(
      userId: 'u1',
      email: 'a@vku.udn.vn',
      currentPassword: 'old',
      newPassword: 'weak',
      confirmPassword: 'weak',
    );
    expect(weak.isLeft(), isTrue);

    final mismatch = await changePassword(
      userId: 'u1',
      email: 'a@vku.udn.vn',
      currentPassword: 'old',
      newPassword: 'StrongPass1!',
      confirmPassword: 'DifferentPass1!',
    );
    mismatch.fold(
      (f) => expect(f, isA<ValidationFailure>()),
      (_) => fail('Expected mismatch failure'),
    );
  });

  test('ManageSavedItemsUseCase validates itemType and delegates valid add', () async {
    final invalid = await manageSaved.add(
      userId: 'u1',
      itemType: 'video',
      title: 'Test',
    );
    expect(invalid.isLeft(), isTrue);

    final now = DateTime(2026, 12, 11);
    final saved = SavedItem(
      id: 's1',
      userId: 'u1',
      itemType: 'link',
      title: 'Flutter Docs',
      subtitle: 'Docs',
      url: 'https://docs.flutter.dev',
      createdAt: now,
    );
    when(
      () => mockRepo.addSavedItem(
        userId: 'u1',
        itemType: 'link',
        title: 'Flutter Docs',
        subtitle: 'Docs',
        url: 'https://docs.flutter.dev',
      ),
    ).thenAnswer((_) async => right(saved));

    final ok = await manageSaved.add(
      userId: 'u1',
      itemType: 'link',
      title: ' Flutter Docs ',
      subtitle: ' Docs ',
      url: ' https://docs.flutter.dev ',
    );
    expect(ok, right(saved));
  });
}
