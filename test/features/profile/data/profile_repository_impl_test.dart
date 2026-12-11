import 'package:capgo/core/network/network_info.dart';
import 'package:capgo/core/services/media_storage_service.dart';
import 'package:capgo/core/sync/sync_engine.dart';
import 'package:capgo/features/profile/data/datasources/profile_local_datasource.dart';
import 'package:capgo/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:capgo/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:capgo/features/profile/domain/entities/profile_entities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileLocalDataSource extends Mock
    implements ProfileLocalDataSource {}

class _MockProfileRemoteDataSource extends Mock
    implements ProfileRemoteDataSource {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _MockMediaStorageService extends Mock implements MediaStorageService {}

class _MockSyncEngine extends Mock implements SyncEngine {}

void main() {
  late _MockProfileLocalDataSource mockLocal;
  late _MockProfileRemoteDataSource mockRemote;
  late _MockNetworkInfo mockNetwork;
  late _MockMediaStorageService mockMedia;
  late _MockSyncEngine mockSync;
  late ProfileRepositoryImpl repository;

  const userId = '11111111-1111-4000-8000-111111111111';
  const baseProfile = ExtendedUserProfile(
    id: userId,
    fullName: 'HuannLee',
    username: 'huannlee',
    email: 'huanlv.23itb@vku.udn.vn',
    studentId: '23IT.B061',
    className: '23GITB',
    major: 'Công nghệ thông tin',
    university: 'Đại học CNTT & TT Việt - Hàn (VKU)',
    bio: 'Sinh viên VKU',
  );

  setUpAll(() {
    registerFallbackValue(baseProfile);
    registerFallbackValue(SyncOperation.upsert);
  });

  setUp(() {
    mockLocal = _MockProfileLocalDataSource();
    mockRemote = _MockProfileRemoteDataSource();
    mockNetwork = _MockNetworkInfo();
    mockMedia = _MockMediaStorageService();
    mockSync = _MockSyncEngine();

    when(() => mockNetwork.isConnected).thenAnswer((_) async => true);

    repository = ProfileRepositoryImpl(
      local: mockLocal,
      remote: mockRemote,
      networkInfo: mockNetwork,
      mediaStorage: mockMedia,
      syncEngine: mockSync,
    );
  });

  test('updateAvatar uploads image and syncs directly to ProfileRemoteDataSource',
      () async {
    const uploadedUrl = 'https://cdn.example.com/avatars/u1/avatar.jpg';

    when(() => mockLocal.getOrCreateProfile(userId: userId))
        .thenAnswer((_) async => baseProfile);
    when(
      () => mockMedia.uploadImage(
        localPath: '/tmp/avatar.jpg',
        bucket: 'avatars',
        userId: userId,
        filePrefix: 'avatar',
        fallbackBase64DataUri: true,
        maxFallbackBytes: 1200000,
      ),
    ).thenAnswer((_) async => uploadedUrl);
    when(() => mockLocal.updateProfileRow(any())).thenAnswer(
      (inv) async => inv.positionalArguments.first as ExtendedUserProfile,
    );
    when(() => mockRemote.updateAvatar(userId, uploadedUrl))
        .thenAnswer((_) async {});

    final res = await repository.updateAvatar(
      userId: userId,
      avatarUrl: '/tmp/avatar.jpg',
    );

    expect(res.isRight(), isTrue);
    final updated = res.getOrElse((_) => baseProfile);
    expect(updated.avatarUrl, uploadedUrl);
    verify(() => mockRemote.updateAvatar(userId, uploadedUrl)).called(1);
    verifyNever(
      () => mockSync.enqueue(
        tableName: any(named: 'tableName'),
        recordId: any(named: 'recordId'),
        operation: any(named: 'operation'),
        payload: any(named: 'payload'),
      ),
    );
  });

  test('loadBundle fetches remote profile & syncs to local when online',
      () async {
    final remoteProfile = baseProfile.copyWith(
      avatarUrl: 'data:image/jpeg;base64,/9j/4AAQ',
      bio: 'Đã đồng bộ từ Supabase',
    );
    final expectedBundle = ProfileBundle(
      profile: remoteProfile,
      stats: const ProfileStats(),
    );

    when(
      () => mockLocal.getOrCreateProfile(
        userId: userId,
        userEmail: any(named: 'userEmail'),
        fallbackFullName: any(named: 'fallbackFullName'),
        fallbackUsername: any(named: 'fallbackUsername'),
        fallbackStudentId: any(named: 'fallbackStudentId'),
        fallbackClassName: any(named: 'fallbackClassName'),
        fallbackMajor: any(named: 'fallbackMajor'),
        fallbackUniversity: any(named: 'fallbackUniversity'),
        fallbackBio: any(named: 'fallbackBio'),
      ),
    ).thenAnswer((_) async => baseProfile);
    when(() => mockRemote.fetchProfile(userId))
        .thenAnswer((_) async => remoteProfile);
    when(() => mockRemote.fetchSavedItems(userId))
        .thenAnswer((_) async => const []);
    when(() => mockLocal.updateProfileRow(remoteProfile))
        .thenAnswer((_) async => remoteProfile);
    when(
      () => mockLocal.loadBundle(
        userId: userId,
        userEmail: any(named: 'userEmail'),
        fallbackFullName: any(named: 'fallbackFullName'),
        fallbackUsername: any(named: 'fallbackUsername'),
        fallbackStudentId: any(named: 'fallbackStudentId'),
        fallbackClassName: any(named: 'fallbackClassName'),
        fallbackMajor: any(named: 'fallbackMajor'),
        fallbackUniversity: any(named: 'fallbackUniversity'),
        fallbackBio: any(named: 'fallbackBio'),
      ),
    ).thenAnswer((_) async => expectedBundle);

    final res = await repository.loadBundle(userId: userId);

    expect(res.isRight(), isTrue);
    expect(res.getOrElse((_) => expectedBundle).profile.avatarUrl,
        remoteProfile.avatarUrl);
    verify(() => mockLocal.updateProfileRow(remoteProfile)).called(1);
  });
}
