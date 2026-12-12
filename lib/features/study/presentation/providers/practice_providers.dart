import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../data/quiz_catalog.dart';
import '../../data/sqlite_flashcard_repository.dart';
import '../../domain/flashcards.dart';

final flashcardRepositoryProvider = Provider<FlashcardRepository>(
  (_) => SqliteFlashcardRepository(sl()),
);

final flashcardDecksProvider = FutureProvider.autoDispose.family(
  (ref, String userId) => ref.watch(flashcardRepositoryProvider).decks(userId),
);

final quizQuestionsProvider = FutureProvider.autoDispose(
  (_) => const QuizCatalog().load(),
);
