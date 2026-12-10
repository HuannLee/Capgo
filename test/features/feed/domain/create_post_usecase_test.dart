import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/features/feed/domain/entities/feed_entities.dart';
import 'package:capgo/features/feed/domain/repositories/feed_repository.dart';
import 'package:capgo/features/feed/domain/usecases/feed_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockFeedRepository extends Mock implements FeedRepository {}

void main() {
  late CreatePostUseCase useCase;
  late MockFeedRepository mockRepo;

  setUp(() {
    mockRepo = MockFeedRepository();
    useCase = CreatePostUseCase(mockRepo);
  });

  final tPost = FeedPost(
    id: 'p1',
    authorId: 'u1',
    authorName: 'Nguyễn An',
    authorSubtitle: 'Lớp CNTT 24A',
    content: 'Mình vừa hoàn thành prototype CapGo.',
    topic: 'Chia sẻ học tập',
    hashtags: const ['CapGo'],
    imageUrls: const [],
    visibility: 'class',
    likesCount: 0,
    commentsCount: 0,
    isLiked: false,
    isSaved: false,
    createdAt: DateTime(2026, 12, 10),
  );

  test(
      'trả về ValidationFailure khi nội dung và ảnh đều trống (Figma 09.02)',
      () async {
    final result = await useCase(
      authorId: 'u1',
      authorName: 'Nguyễn An',
      content: '   ',
      topic: 'Chia sẻ học tập',
      hashtags: const [],
      imagePaths: const [],
      visibility: 'class',
    );

    expect(result, isA<Left<Failure, FeedPost>>());
    verifyZeroInteractions(mockRepo);
  });

  test('gọi repository.createPost và trả về FeedPost khi dữ liệu hợp lệ',
      () async {
    when(
      () => mockRepo.createPost(
        authorId: 'u1',
        authorName: 'Nguyễn An',
        content: 'Mình vừa hoàn thành prototype CapGo.',
        topic: 'Chia sẻ học tập',
        hashtags: const ['CapGo'],
        imagePaths: const [],
        visibility: 'class',
      ),
    ).thenAnswer((_) async => Right(tPost));

    final result = await useCase(
      authorId: 'u1',
      authorName: 'Nguyễn An',
      content: '  Mình vừa hoàn thành prototype CapGo. ',
      topic: 'Chia sẻ học tập',
      hashtags: const ['CapGo'],
      imagePaths: const [],
      visibility: 'class',
    );

    expect(result, Right(tPost));
    verify(
      () => mockRepo.createPost(
        authorId: 'u1',
        authorName: 'Nguyễn An',
        content: 'Mình vừa hoàn thành prototype CapGo.',
        topic: 'Chia sẻ học tập',
        hashtags: const ['CapGo'],
        imagePaths: const [],
        visibility: 'class',
      ),
    ).called(1);
  });
}
