import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/feed/data/datasources/feed_local_datasource.dart';
import '../../features/feed/data/datasources/feed_remote_datasource.dart';
import '../../features/feed/data/repositories/feed_repository_impl.dart';
import '../../features/feed/domain/repositories/feed_repository.dart';
import '../../features/feed/domain/usecases/feed_usecases.dart';
import '../ai/ocr_service.dart';
import '../database/app_database.dart';
import '../network/network_info.dart';
import '../sync/sync_engine.dart';

final sl = GetIt.instance;

/// Đăng ký toàn bộ Dependency Injection bằng GetIt (chuẩn Tuần 9).
Future<void> setupLocator() async {
  if (sl.isRegistered<AppDatabase>()) return;

  // External & Core Services
  sl.registerLazySingleton(() => Connectivity());
  sl.registerLazySingleton(() => const FlutterSecureStorage());
  sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl(sl()));
  sl.registerLazySingleton(() => AppDatabase());
  sl.registerLazySingleton(() => SyncEngine(sl(), sl()));
  sl.registerLazySingleton(() => OcrService());

  // Feature 01: Auth DataSources & Repository
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(sl(), sl()),
  );
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remote: sl(),
      local: sl(),
      networkInfo: sl(),
      appDatabase: sl(),
    ),
  );

  // Feature 01: Auth UseCases
  sl.registerLazySingleton(() => GetCurrentUserUseCase(sl()));
  sl.registerLazySingleton(() => LoginUseCase(sl()));
  sl.registerLazySingleton(() => RegisterUseCase(sl()));
  sl.registerLazySingleton(() => ResetPasswordUseCase(sl()));
  sl.registerLazySingleton(() => LogoutUseCase(sl()));
  sl.registerLazySingleton(() => DeleteAccountUseCase(sl()));

  // Feature 02: Feed DataSources, Repository & UseCases
  sl.registerLazySingleton<FeedLocalDataSource>(
    () => FeedLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<FeedRemoteDataSource>(
    () => FeedRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<FeedRepository>(
    () => FeedRepositoryImpl(
      local: sl(),
      remote: sl(),
      networkInfo: sl(),
      syncEngine: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetPostsUseCase(sl()));
  sl.registerLazySingleton(() => CreatePostUseCase(sl()));
  sl.registerLazySingleton(() => ToggleLikePostUseCase(sl()));
  sl.registerLazySingleton(() => ToggleSavePostUseCase(sl()));
  sl.registerLazySingleton(() => DeletePostUseCase(sl()));
  sl.registerLazySingleton(() => GetCommentsUseCase(sl()));
  sl.registerLazySingleton(() => AddCommentUseCase(sl()));
  sl.registerLazySingleton(() => ToggleLikeCommentUseCase(sl()));
  sl.registerLazySingleton(() => GetNotificationsUseCase(sl()));
  sl.registerLazySingleton(() => MarkNotificationReadUseCase(sl()));
  sl.registerLazySingleton(() => MarkAllNotificationsReadUseCase(sl()));
  sl.registerLazySingleton(() => SearchFeedUseCase(sl()));
  sl.registerLazySingleton(() => ManageSearchHistoryUseCase(sl()));
}
