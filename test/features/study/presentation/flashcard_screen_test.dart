import 'package:capgo/features/study/domain/flashcards.dart';
import 'package:capgo/features/study/presentation/providers/practice_providers.dart';
import 'package:capgo/features/study/presentation/screens/flashcard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Flashcards implements FlashcardRepository {
  String? title;
  StudyFlashcard? card;
  final days = <String>{};

  @override
  Future<void> remove(String userId, String deckId, {String? cardId}) async {}
  @override
  Future<void> createDeck(
    String userId,
    String title, {
    String? courseId,
    String? deckId,
  }) async {
    this.title = title;
  }

  @override
  Future<List<FlashcardDeck>> decks(String userId) async => [
    if (title case final title?)
      FlashcardDeck(
        id: 'deck',
        title: title,
        cards: [?card],
        rememberedDays: Set.of(days),
      ),
  ];

  @override
  Future<void> saveCard(
    String userId,
    String deckId,
    FlashcardContent content, {
    String? cardId,
  }) async {
    card = StudyFlashcard(
      id: 'card',
      content: content,
      nextReview: DateTime.now(),
    );
  }

  @override
  Future<void> rate(
    String userId,
    String deckId,
    String cardId,
    RecallRating rating,
    DateTime now,
  ) async {
    card = StudyFlashcard(
      id: cardId,
      content: card!.content,
      nextReview: rating.nextReview(now),
      lastRating: rating,
    );
    if (rating == RecallRating.remembered) days.add(FlashcardDeck.dayKey(now));
  }
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'validate, create, edit and review a card in ${brightness.name} mode',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        addTearDown(tester.view.resetViewInsets);
        final repository = _Flashcards();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              courseChoicesProvider(
                'student',
              ).overrideWith((_) async => <String, String>{}),
              flashcardRepositoryProvider.overrideWithValue(repository),
            ],
            child: MaterialApp(
              theme: ThemeData(
                brightness: brightness,
                splashFactory: InkRipple.splashFactory,
              ),
              home: const FlashcardLibraryScreen(userId: 'student'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        Future<void> tap(String text) async {
          await tester.ensureVisible(find.text(text).last);
          await tester.tap(find.text(text).last);
          await tester.pumpAndSettle();
        }

        await tap('+ Tạo bộ thẻ');
        await tap('Lưu bộ thẻ');
        expect(find.text('Nhập tên bộ thẻ.'), findsOneWidget);
        await tester.enterText(find.byType(TextField).last, 'Cơ sở dữ liệu');
        await tap('Lưu bộ thẻ');
        await tap('Cơ sở dữ liệu');
        await tap('Thêm thẻ');
        await tap('Lưu thẻ');
        expect(find.text('Nhập nội dung Mặt trước.'), findsOneWidget);
        expect(find.text('Nhập nội dung Mặt sau.'), findsOneWidget);
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'Primary key');
        await tester.enterText(fields.at(1), 'Unique');
        await tester.enterText(fields.at(2), 'Ràng buộc');
        await tap('Lưu thẻ');
        await tester.pageBack();
        await tester.pumpAndSettle();
        final search = find.byType(TextField);
        await tester.enterText(search, 'rang buoc');
        await tester.pumpAndSettle();
        expect(find.text('1 thẻ'), findsOneWidget);
        await tap('Cơ sở dữ liệu');
        await tap('Primary key');
        await tester.ensureVisible(fields.at(1));
        await tester.enterText(fields.at(1), 'Unique and non-null');
        tester.view.viewInsets = const FakeViewPadding(bottom: 240);
        await tester.pumpAndSettle();
        expect(find.text('Độ khó').hitTestable(), findsNothing);
        await tap('Lưu thẻ');
        tester.view.resetViewInsets();
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tap('Bắt đầu ôn');
        expect(find.text('Đã nhớ'), findsNothing);
        await tap('Lật thẻ');
        expect(find.text('Unique and non-null'), findsOneWidget);
        expect(find.text('Khó'), findsOneWidget);
        expect(find.text('Tạm ổn'), findsOneWidget);
        await tap('Đã nhớ');
        expect(find.textContaining('sau 7 ngày'), findsOneWidget);
        expect(repository.card!.lastRating, isNull);
        await tap('Xem lại câu hỏi');
        expect(find.text('Unique and non-null'), findsNothing);
        await tap('Lật thẻ');
        await tap('Hoàn thành');
        await tap('Hoàn tất ôn tập');
        expect(find.text('0 thẻ'), findsOneWidget);
        expect(find.text('Đã nhớ 100%'), findsOneWidget);
        for (final query in ['CO SO du lieu', 'rang buoc', 'primary key']) {
          await tester.enterText(search, query);
          await tester.pumpAndSettle();
          expect(find.text('Cơ sở dữ liệu'), findsOneWidget);
        }
        await tester.enterText(search, 'không khớp');
        await tester.pumpAndSettle();
        expect(find.text('Không tìm thấy bộ thẻ phù hợp.'), findsOneWidget);
        expect(find.text('Cơ sở dữ liệu'), findsNothing);
        await tester.tap(find.byTooltip('Xóa tìm kiếm'));
        await tester.pumpAndSettle();
        expect(find.text('Cơ sở dữ liệu'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  }
}
