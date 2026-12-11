import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/core/errors/exceptions.dart';
import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/core/network/network_info.dart';
import 'package:capgo/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:capgo/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:capgo/features/auth/data/models/user_profile_model.dart';
import 'package:capgo/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:capgo/features/auth/domain/entities/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class MockAuthLocalDataSource extends Mock implements AuthLocalDataSource {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

class MockAppDatabase extends Mock implements AppDatabase {}

void main() {
  late AuthRepositoryImpl repository;
  late MockAuthRemoteDataSource mockRemote;
  late MockAuthLocalDataSource mockLocal;
  late MockNetworkInfo mockNetworkInfo;
  late MockAppDatabase mockAppDatabase;

  const tEmail = 'huanlv.23itb@vku.udn.vn';
  const tPassword = 'Password123!';
  const tUser = UserProfileModel(
    id: 'user-123',
    fullName: 'HuannLee',
    username: 'huanlv.23itb',
    email: tEmail,
    studentId: '23IT.B061',
    className: '23GITB',
    major: 'An toàn thông tin',
    university: 'Đại học CNTT & TT Việt - Hàn (VKU)',
  );

  setUpAll(() {
    registerFallbackValue(tUser);
  });

  setUp(() {
    mockRemote = MockAuthRemoteDataSource();
    mockLocal = MockAuthLocalDataSource();
    mockNetworkInfo = MockNetworkInfo();
    mockAppDatabase = MockAppDatabase();
    repository = AuthRepositoryImpl(
      remote: mockRemote,
      local: mockLocal,
      networkInfo: mockNetworkInfo,
      appDatabase: mockAppDatabase,
      supabaseConfiguredOverride: true,
    );

    when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
    when(() => mockLocal.getCachedUser()).thenAnswer((_) async => null);
    when(() => mockLocal.cacheUser(any(), password: any(named: 'password')))
        .thenAnswer((_) async {});
    when(() => mockLocal.clearSession()).thenAnswer((_) async {});
    when(() => mockLocal.seedDemoOfflineDataIfEmpty(any()))
        .thenAnswer((_) async {});
    when(() => mockAppDatabase.clearSocialSessionCache())
        .thenAnswer((_) async {});
    when(() => mockRemote.logout()).thenAnswer((_) async {});
  });

  test(
      '1. đăng nhập remote tài khoản thật -> xóa cache cũ, lưu cache local và KHÔNG seed demo',
      () async {
    when(() => mockRemote.login(tEmail, tPassword))
        .thenAnswer((_) async => tUser);

    final result = await repository.login(
      email: '  HuanLV.23ITB@VKU.UDN.VN ',
      password: tPassword,
    );

    expect(result, const Right<Failure, UserProfile>(tUser));
    verify(() => mockRemote.login(tEmail, tPassword)).called(1);
    verify(() => mockAppDatabase.clearSocialSessionCache()).called(1);
    verify(() => mockLocal.cacheUser(tUser, password: tPassword)).called(1);
    verifyNever(() => mockLocal.seedDemoOfflineDataIfEmpty(any()));
  });

  test(
      '2. remote báo invalid_credentials nhưng khớp tài khoản đã lưu cục bộ -> đồng bộ/trả về Right',
      () async {
    when(() => mockRemote.login(tEmail, tPassword)).thenThrow(
      const AuthException('Email hoặc mật khẩu chưa đúng.', 'invalid_credentials'),
    );
    when(() => mockLocal.verifyLocalAccount(tEmail, tPassword))
        .thenAnswer((_) async => tUser);
    when(
      () => mockRemote.register(
        fullName: tUser.fullName,
        studentId: tUser.studentId,
        className: tUser.className,
        major: tUser.major,
        university: tUser.university,
        email: tEmail,
        password: tPassword,
      ),
    ).thenAnswer((_) async => tUser);

    final result = await repository.login(email: tEmail, password: tPassword);

    expect(result, const Right<Failure, UserProfile>(tUser));
    verify(() => mockLocal.verifyLocalAccount(tEmail, tPassword)).called(1);
  });

  test(
      '3. remote báo invalid_credentials và không có tài khoản cục bộ -> trả về Left(AuthFailure)',
      () async {
    const errMsg = 'Email hoặc mật khẩu chưa đúng.';
    when(() => mockRemote.login(tEmail, tPassword))
        .thenThrow(const AuthException(errMsg, 'invalid_credentials'));
    when(() => mockLocal.verifyLocalAccount(tEmail, tPassword))
        .thenAnswer((_) async => null);

    final result = await repository.login(email: tEmail, password: tPassword);

    expect(result, const Left<Failure, UserProfile>(AuthFailure(errMsg)));
  });

  test(
      '4. remote báo email_not_confirmed nhưng khớp mật khẩu đã đăng ký trên máy -> cho phép đăng nhập cục bộ',
      () async {
    when(() => mockRemote.login(tEmail, tPassword)).thenThrow(
      const AuthException('Email chưa xác nhận', 'email_not_confirmed'),
    );
    when(() => mockLocal.verifyLocalAccount(tEmail, tPassword))
        .thenAnswer((_) async => tUser);

    final result = await repository.login(email: tEmail, password: tPassword);

    expect(result, const Right<Failure, UserProfile>(tUser));
    verify(() => mockLocal.verifyLocalAccount(tEmail, tPassword)).called(1);
  });

  test(
      '5. remote báo ServerException nhưng khớp tài khoản cục bộ -> fallback về Right(localUser)',
      () async {
    when(() => mockRemote.login(tEmail, tPassword))
        .thenThrow(const ServerException('Mạng chập chờn'));
    when(() => mockLocal.verifyLocalAccount(tEmail, tPassword))
        .thenAnswer((_) async => tUser);

    final result = await repository.login(email: tEmail, password: tPassword);

    expect(result, const Right<Failure, UserProfile>(tUser));
    verify(() => mockLocal.verifyLocalAccount(tEmail, tPassword)).called(1);
  });

  test(
      '6. đăng ký tài khoản thật -> dọn sạch cache xã hội cũ và KHÔNG seed dữ liệu demo',
      () async {
    when(
      () => mockRemote.register(
        fullName: tUser.fullName,
        studentId: tUser.studentId,
        className: tUser.className,
        major: tUser.major,
        university: tUser.university,
        email: tEmail,
        password: tPassword,
      ),
    ).thenAnswer((_) async => tUser);

    final result = await repository.register(
      fullName: tUser.fullName,
      studentId: tUser.studentId,
      className: tUser.className,
      major: tUser.major,
      university: tUser.university,
      email: tEmail,
      password: tPassword,
    );

    expect(result, const Right<Failure, UserProfile>(tUser));
    result.fold(
      (_) => fail('Expected Right'),
      (u) => expect(u.major, 'An toàn thông tin'),
    );
    verify(() => mockAppDatabase.clearSocialSessionCache()).called(1);
    verifyNever(() => mockLocal.seedDemoOfflineDataIfEmpty(any()));
  });

  test('7. đăng xuất -> dọn sạch session và cache xã hội', () async {
    final result = await repository.logout();

    expect(result, const Right<Failure, Unit>(unit));
    verify(() => mockLocal.clearSession()).called(1);
    verify(() => mockAppDatabase.clearSocialSessionCache()).called(1);
  });
}
