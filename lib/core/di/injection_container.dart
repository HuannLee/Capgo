import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/chat/data/datasources/call_local_datasource.dart';
import '../../features/chat/data/datasources/chat_local_datasource.dart';
import '../../features/chat/data/datasources/chat_remote_datasource.dart';
import '../../features/chat/data/repositories/call_repository_impl.dart';
import '../../features/chat/data/repositories/chat_repository_impl.dart';
import '../../features/chat/domain/repositories/call_repository.dart';
import '../../features/chat/domain/repositories/chat_repository.dart';
import '../../features/chat/domain/usecases/call_usecases.dart';
import '../../features/chat/domain/usecases/chat_usecases.dart';
import '../../features/community/data/datasources/community_local_datasource.dart';
import '../../features/community/data/datasources/qr_checkin_service.dart';
import '../../features/community/data/repositories/community_repository_impl.dart';
import '../../features/community/domain/repositories/community_repository.dart';
import '../../features/community/domain/usecases/community_usecases.dart';
import '../../features/feed/data/datasources/feed_local_datasource.dart';
import '../../features/feed/data/datasources/feed_remote_datasource.dart';
import '../../features/feed/data/repositories/feed_repository_impl.dart';
import '../../features/feed/domain/repositories/feed_repository.dart';
import '../../features/feed/domain/usecases/feed_usecases.dart';
import '../../features/study/data/repositories/course_repository_impl.dart';
import '../../features/study/data/repositories/exam_repository_impl.dart';
import '../../features/study/data/repositories/semester_repository_impl.dart';
import '../../features/study/domain/repositories/course_repository.dart';
import '../../features/study/domain/repositories/exam_repository.dart';
import '../../features/study/domain/repositories/semester_repository.dart';
import '../../features/study/domain/usecases/course_usecases.dart';
import '../../features/study/domain/usecases/exam_usecases.dart';
import '../../features/study/domain/usecases/semester_usecases.dart';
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

  // Feature 03: Chat, Group Tools & Friends
  sl.registerLazySingleton<ChatLocalDataSource>(
    () => ChatLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<ChatRemoteDataSource>(
    () => ChatRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<ChatRepository>(
    () => ChatRepositoryImpl(
      local: sl(),
      syncEngine: sl(),
      remote: sl(),
      networkInfo: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetConversationsUseCase(sl()));
  sl.registerLazySingleton(() => CreateDirectConversationUseCase(sl()));
  sl.registerLazySingleton(() => CreateGroupUseCase(sl()));
  sl.registerLazySingleton(() => SendMessageUseCase(sl()));
  sl.registerLazySingleton(() => CreatePollUseCase(sl()));
  sl.registerLazySingleton(() => ManageMessagesUseCase(sl()));
  sl.registerLazySingleton(() => ManageGroupUseCase(sl()));
  sl.registerLazySingleton(() => ManageFriendsUseCase(sl()));

  // Feature 03 (Chặng 3): Group Video Call WebRTC
  sl.registerLazySingleton<CallLocalDataSource>(
    () => CallLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<CallRepository>(
    () => CallRepositoryImpl(local: sl(), syncEngine: sl()),
  );
  sl.registerLazySingleton(() => StartCallUseCase(sl()));
  sl.registerLazySingleton(() => EndCallUseCase(sl()));
  sl.registerLazySingleton(() => RateCallUseCase(sl()));
  sl.registerLazySingleton(() => GetCallHistoryUseCase(sl()));

  // Feature 04 (Chặng 4): Community, QR Events & Campus Utilities
  sl.registerLazySingleton<CommunityLocalDataSource>(
    () => CommunityLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton(() => QrCheckInService());
  sl.registerLazySingleton<CommunityRepository>(
    () => CommunityRepositoryImpl(local: sl(), syncEngine: sl()),
  );
  sl.registerLazySingleton(() => ManageCommunitiesUseCase(sl()));
  sl.registerLazySingleton(() => ManageEventsUseCase(sl()));
  sl.registerLazySingleton(() => ManageCampusUtilitiesUseCase(sl()));

  sl.registerLazySingleton<SemesterRepository>(
    () => SemesterRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetSemestersUseCase(sl()));
  sl.registerLazySingleton(() => CreateSemesterUseCase(sl()));
  sl.registerLazySingleton<CourseRepository>(() => CourseRepositoryImpl(sl()));
  sl.registerLazySingleton(() => GetCoursesUseCase(sl()));
  sl.registerLazySingleton(() => CreateCourseUseCase(sl()));
  sl.registerLazySingleton(() => SaveCourseSessionUseCase(sl()));
  sl.registerLazySingleton<ExamRepository>(() => ExamRepositoryImpl(sl()));
  sl.registerLazySingleton(() => GetExamsUseCase(sl()));
  sl.registerLazySingleton(() => GetExamDetailsUseCase(sl()));
  sl.registerLazySingleton(() => ManageExamChecklistUseCase(sl()));
  sl.registerLazySingleton(() => CreateExamUseCase(sl()));
}
