import 'package:capgo/features/documents/document_store.dart';
import 'package:capgo/features/documents/library_view.dart';
import 'package:capgo/features/documents/presentation/import_page.dart';
import 'package:capgo/features/documents/presentation/editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store extends Fake implements DocumentStore {}

void main() {
  for (final mode in [Brightness.light, Brightness.dark]) {
    testWidgets('Small screen and large type · $mode', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Future<void> show(Widget child) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: mode),
            home: MediaQuery(
              data: MediaQueryData.fromView(
                tester.view,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      var retry = false;
      await show(
        LibraryView(
          documents: AsyncError(Exception(), StackTrace.current),
          onRetry: () => retry = true,
          onAdd: () {},
          onSave: (_) {},
        ),
      );
      final button = find.text('Lỗi tải tài liệu · Thử lại');
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -480));
      await tester.pumpAndSettle();
      await tester.ensureVisible(button);
      await tester.tap(button);
      expect(retry, isTrue);
      await show(ImportPage(_Store(), const [], const []));
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      for (final type in ['note', 'mindmap']) {
        await show(
          Editor(
            _Store(),
            {
              'id': 't',
              'user_id': 'a',
              'updated_at': 'today',
              'doc_type': type,
              'title': 'Tên rất dài ' * 10,
            },
            const [],
            const [],
            (_, _) async {},
            key: ValueKey(type),
          ),
        );
      }
    });
  }
}
