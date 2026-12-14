import '../../../documents/library_screen.dart' show courseLibraryRevision;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart' show Either;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/env_config.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../data/deadline_file_store.dart';
import '../../data/sqlite_deadline_repository.dart';
import '../../data/sqlite_study_course_repository.dart';
import '../../data/supabase_study_catalogue.dart';
import '../../domain/study_course.dart';
import '../../domain/study_deadline.dart';
import '../study_file_actions.dart';

final studyCourseStoreProvider = Provider(
  (ref) => SqliteStudyCourseRepository(sl()),
);
final _deadlineFileStoreProvider = Provider((_) => DeadlineFileStore());

final studyFileActionsProvider = Provider(
  (ref) => StudyFileActions(ref.watch(_deadlineFileStoreProvider), sl()),
);

final deadlineRepositoryProvider = Provider<DeadlineRepository>(
  (ref) =>
      SqliteDeadlineRepository(sl(), ref.watch(_deadlineFileStoreProvider)),
);

final _studyCatalogueProvider = FutureProvider.autoDispose.family<void, String>(
  (_, userId) async {
    if (!EnvConfig.isSupabaseConfigured ||
        !await sl<NetworkInfo>().isConnected) {
      return;
    }
    await cacheSupabaseStudyCatalogue(sl(), Supabase.instance.client, userId);
  },
);

final studyDeadlinesProvider = FutureProvider.autoDispose
    .family<Either<Failure, List<StudyDeadline>>, String>((ref, userId) async {
      final repository = ref.watch(deadlineRepositoryProvider);
      await ref.watch(_studyCatalogueProvider(userId).future);
      return repository.list(userId);
    });

final studyDeadlineDetailProvider = FutureProvider.autoDispose
    .family<Either<Failure, StudyDeadline>, (String, String)>(
      (ref, key) => ref.watch(deadlineRepositoryProvider).find(key.$1, key.$2),
    );

final studyCoursesProvider = FutureProvider.autoDispose
    .family<List<StudyCourse>, String>((ref, userId) async {
      ref.watch(courseLibraryRevision(userId));
      final store = ref.watch(studyCourseStoreProvider);
      await ref.watch(_studyCatalogueProvider(userId).future);
      return store.listCurrent(userId);
    });
