import 'dart:io';
import 'package:capgo/features/documents/document_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts supported extensions through 50 MB inclusive', () {
    for (final ext in ['PDF', 'docx', 'PPTX', 'jpg', 'png']) {
      expect(validateDocument('a.$ext', 52428800), '.${ext.toLowerCase()}');
    }
    for (final name in ['a.pdf.exe', 'a', 'a.jpeg']) {
      expect(() => validateDocument(name, 1), throwsFormatException);
    }
    for (final size in [0, 52428801]) {
      expect(() => validateDocument('a.pdf', size), throwsFormatException);
    }
  });
  test('combines title with independent saved and access states', () {
    final row = {
      'title': 'Đại số.pdf',
      'is_saved': 1,
      'access_level': 'private',
    };
    expect(LibraryFilter.saved.matches(row, ' ĐẠI '), isTrue);
    expect(LibraryFilter.all.matches(row, 'xyz'), isFalse);
    expect(LibraryFilter.shared.matches(row, ''), isFalse);
    for (final level in ['class', 'friends']) {
      final requested = {...row, 'access_level': level, 'is_saved': 0};
      expect(LibraryFilter.shared.matches(requested, ''), isFalse);
      final shared = {...requested, 'published_access': level};
      expect(LibraryFilter.shared.matches(shared, 'số'), isTrue);
      expect(LibraryFilter.saved.matches(shared, ''), isFalse);
    }
  });
  test(
    'copy survives source removal and failed insert leaves no orphan',
    () async {
      final dir = await Directory.systemTemp.createTemp('capgo_docs_');
      addTearDown(() => dir.delete(recursive: true));
      final source = await File('${dir.path}/a.pdf').writeAsString('%PDF-');
      final target = File('${dir.path}/docs/id.pdf');
      await expectLater(
        copyDocument(
          source,
          target,
          'a.pdf',
          (_) async => throw StateError('insert'),
        ),
        throwsStateError,
      );
      expect(await target.exists(), isFalse);
      await copyDocument(source, target, 'a.pdf', (size) async {
        expect(size, 5);
      });
      await source.delete();
      expect(await target.readAsString(), '%PDF-');
    },
  );
}
