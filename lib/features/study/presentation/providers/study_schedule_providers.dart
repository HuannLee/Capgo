import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart' show Either;

import '../../../../core/di/injection_container.dart';
import '../../../../core/errors/failures.dart';
import '../../data/sqlite_schedule_repository.dart';
import '../../domain/schedule_event.dart';

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (_) => SqliteScheduleRepository(sl(), sl()),
);

final scheduleEventsProvider = FutureProvider.autoDispose
    .family<Either<Failure, List<ScheduleEvent>>, String>(
      (ref, userId) => ref.watch(scheduleRepositoryProvider).list(userId),
    );
