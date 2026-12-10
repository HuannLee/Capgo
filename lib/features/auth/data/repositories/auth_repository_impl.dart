import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/env_config.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_profile_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;
  final NetworkInfo _networkInfo;
  final AppDatabase _appDatabase;
  final Uuid _uuid = const Uuid();

  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required AuthLocalDataSource local,
    required NetworkInfo networkInfo,
    required AppDatabase appDatabase,
  })  : _remote = remote,
        _local = local,
        _networkInfo = networkInfo,
        _appDatabase = appDatabase;

  @override
  Future<Either<Failure, UserProfile?>> getCurrentUser() async {
    try {
      final user = await _local.getCachedUser();
      return Right(user);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final normalized = email.trim().toLowerCase();
    final isDemo = normalized == AuthLocalDataSourceImpl.demoEmail &&
        password == AuthLocalDataSourceImpl.demoPass;

    try {
      if (EnvConfig.isSupabaseConfigured && await _networkInfo.isConnected) {
        try {
          final remoteUser = await _remote.login(email, password);
          if (isDemo) {
            await _remote.seedDemoDataIfNeeded();
          }
          await _local.cacheUser(remoteUser, password: password);
          await _local.seedDemoOfflineDataIfEmpty(remoteUser);
          return Right(remoteUser);
        } on AuthException {
          if (!isDemo) rethrow;
          // Nếu tài khoản demo chưa tồn tại trên Supabase -> tự đăng ký & seed dữ liệu mẫu
          try {
            final registeredUser = await _remote.register(
              fullName: 'Nguyễn An',
              studentId: 'SV240001',
              className: 'CNTT 24A',
              university: 'Đại học CNTT & TT Việt - Hàn (VKU)',
              email: AuthLocalDataSourceImpl.demoEmail,
              password: AuthLocalDataSourceImpl.demoPass,
            );
            if (_remote.hasActiveSession) {
              await _remote.seedDemoDataIfNeeded();
              await _local.cacheUser(registeredUser, password: password);
              await _local.seedDemoOfflineDataIfEmpty(registeredUser);
              return Right(registeredUser);
            }
          } catch (_) {
            // Fallback sang tài khoản demo offline bên dưới nếu Confirm email còn bật
          }
          final fallbackDemo =
              await _local.verifyLocalAccount(email, password);
          if (fallbackDemo != null) {
            return Right(fallbackDemo);
          }
          rethrow;
        }
      }

      final localUser = await _local.verifyLocalAccount(email, password);
      if (localUser != null) {
        return Right(localUser);
      }
      return const Left(
        AuthFailure(
          'Email hoặc mật khẩu chưa đúng. Bạn có thể dùng tài khoản demo VKU bên dưới.',
        ),
      );
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> register({
    required String fullName,
    required String studentId,
    required String className,
    required String university,
    required String email,
    required String password,
  }) async {
    try {
      if (EnvConfig.isSupabaseConfigured && await _networkInfo.isConnected) {
        final remoteUser = await _remote.register(
          fullName: fullName,
          studentId: studentId,
          className: className,
          university: university,
          email: email,
          password: password,
        );
        await _local.cacheUser(remoteUser, password: password);
        await _local.seedDemoOfflineDataIfEmpty(remoteUser);
        return Right(remoteUser);
      }

      final newUser = UserProfileModel(
        id: _uuid.v4(),
        fullName: fullName,
        username: email.split('@').first,
        email: email,
        studentId: studentId,
        className: className,
        university: university,
      );
      await _local.cacheUser(newUser, password: password);
      await _local.seedDemoOfflineDataIfEmpty(newUser);
      return Right(newUser);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Unit>> resetPassword({
    required String identifier,
    required String newPassword,
  }) async {
    try {
      if (EnvConfig.isSupabaseConfigured &&
          await _networkInfo.isConnected &&
          identifier.contains('@')) {
        await _remote.resetPassword(identifier);
      }
      await _local.updateLocalPassword(identifier, newPassword);
      return const Right(unit);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    try {
      if (EnvConfig.isSupabaseConfigured && await _networkInfo.isConnected) {
        await _remote.logout();
      }
      await _local.clearSession();
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Đăng xuất thất bại: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteAccount() async {
    try {
      if (EnvConfig.isSupabaseConfigured && await _networkInfo.isConnected) {
        await _remote.deleteAccount();
      }
      await _local.clearSession();
      await _appDatabase.clearAllUserData();
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure('Không thể xóa tài khoản: $e'));
    }
  }
}
