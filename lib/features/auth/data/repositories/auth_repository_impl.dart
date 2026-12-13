import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/env_config.dart';
import '../../../../core/constants/vku_constants.dart';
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
  final bool? _supabaseConfiguredOverride;
  final Uuid _uuid = const Uuid();

  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required AuthLocalDataSource local,
    required NetworkInfo networkInfo,
    required AppDatabase appDatabase,
    bool? supabaseConfiguredOverride,
  })  : _remote = remote,
        _local = local,
        _networkInfo = networkInfo,
        _appDatabase = appDatabase,
        _supabaseConfiguredOverride = supabaseConfiguredOverride;

  bool get _useSupabase =>
      _supabaseConfiguredOverride ?? EnvConfig.isSupabaseConfigured;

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
      final prevUser = await _local.getCachedUser();

      Future<void> finalizeSession(
        UserProfileModel loggedIn, {
        required bool seedDemo,
      }) async {
        if (prevUser == null || prevUser.id != loggedIn.id) {
          await _appDatabase.clearSocialSessionCache();
        }
        await _local.cacheUser(loggedIn, password: password);
        if (seedDemo) {
          await _local.seedDemoOfflineDataIfEmpty(loggedIn);
        }
      }

      if (_useSupabase && await _networkInfo.isConnected) {
        try {
          final remoteUser = await _remote.login(normalized, password);
          if (isDemo) {
            await _remote.seedDemoDataIfNeeded();
          }
          await finalizeSession(remoteUser, seedDemo: isDemo);
          return Right(remoteUser);
        } on AuthException catch (e) {
          if (isDemo) {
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
                await finalizeSession(registeredUser, seedDemo: true);
                return Right(registeredUser);
              }
            } catch (_) {
              // Fallback sang tài khoản demo offline bên dưới nếu Confirm email còn bật
            }
            if (prevUser == null || prevUser.email.toLowerCase() != normalized) {
              await _appDatabase.clearSocialSessionCache();
            }
            final fallbackDemo =
                await _local.verifyLocalAccount(normalized, password);
            if (fallbackDemo != null) {
              return Right(fallbackDemo);
            }
            rethrow;
          }

          if (e.code == 'invalid_credentials') {
            final localUser =
                await _local.verifyLocalAccount(normalized, password);
            if (localUser != null) {
              if (prevUser == null || prevUser.id != localUser.id) {
                await _appDatabase.clearSocialSessionCache();
              }
              // Tài khoản từng đăng ký offline trên máy -> đồng bộ lên Supabase nếu có thể
              try {
                final syncedUser = await _remote.register(
                  fullName: localUser.fullName,
                  studentId: localUser.studentId,
                  className: localUser.className,
                  major: localUser.major,
                  university: localUser.university,
                  email: normalized,
                  password: password,
                );
                await finalizeSession(syncedUser, seedDemo: false);
                return Right(syncedUser);
              } catch (_) {
                return Right(localUser);
              }
            }
            rethrow;
          }

          if (e.code == 'email_not_confirmed') {
            final localUser =
                await _local.verifyLocalAccount(normalized, password);
            if (localUser != null) {
              if (prevUser == null || prevUser.id != localUser.id) {
                await _appDatabase.clearSocialSessionCache();
              }
              return Right(localUser);
            }
            rethrow;
          }

          rethrow;
        } on ServerException {
          final localUser =
              await _local.verifyLocalAccount(normalized, password);
          if (localUser != null) {
            if (prevUser == null || prevUser.id != localUser.id) {
              await _appDatabase.clearSocialSessionCache();
            }
            return Right(localUser);
          }
          rethrow;
        }
      }

      final localUser = await _local.verifyLocalAccount(normalized, password);
      if (localUser != null) {
        if (prevUser == null || prevUser.id != localUser.id) {
          await _appDatabase.clearSocialSessionCache();
        }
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
    String major = 'Công nghệ thông tin',
    String university = VkuConstants.universityName,
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    final isDemo = normalized == AuthLocalDataSourceImpl.demoEmail;
    try {
      if (_useSupabase && await _networkInfo.isConnected) {
        try {
          final remoteUser = await _remote.register(
            fullName: fullName,
            studentId: studentId,
            className: className,
            major: major,
            university: university,
            email: normalized,
            password: password,
          );
          await _appDatabase.clearSocialSessionCache();
          await _local.cacheUser(remoteUser, password: password);
          if (isDemo) {
            await _local.seedDemoOfflineDataIfEmpty(remoteUser);
          }
          return Right(remoteUser);
        } on ServerException {
          // Mạng chập chờn hoặc Supabase tạm không phản hồi -> tạo tài khoản offline cục bộ
        }
      }

      final newUser = UserProfileModel(
        id: _uuid.v4(),
        fullName: fullName,
        username: normalized.split('@').first,
        email: normalized,
        studentId: studentId,
        className: className,
        major: major,
        university: university,
      );
      await _appDatabase.clearSocialSessionCache();
      await _local.cacheUser(newUser, password: password);
      if (isDemo) {
        await _local.seedDemoOfflineDataIfEmpty(newUser);
      }
      return Right(newUser);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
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
      if (_useSupabase &&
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
      if (_useSupabase && await _networkInfo.isConnected) {
        await _remote.logout();
      }
      await _local.clearSession();
      await _appDatabase.clearSocialSessionCache();
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Đăng xuất thất bại: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteAccount() async {
    try {
      if (_useSupabase && await _networkInfo.isConnected) {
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
