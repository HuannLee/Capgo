import 'package:capgo/features/documents/document_store.dart';
import 'package:capgo/features/documents/library_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Search, saved and shared filters use document metadata', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    RowData? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: LibraryView(
          documents: const AsyncData([
            {
              'title': 'Alpha.pdf',
              'course_name': 'Toán',
              'is_saved': 1,
              'access_level': 'private',
            },
            {
              'title': 'Beta.docx',
              'is_saved': 0,
              'access_level': 'class',
              'published_access': 'class',
            },
          ]),
          onAdd: () {},
          onRetry: () {},
          onSave: (r) => saved = r,
        ),
      ),
    );
    expect(find.text('Chưa có tiến độ đọc'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'TOÁN');
    await tester.pumpAndSettle();
    expect(find.text('Beta'), findsNothing);
    await tester.tap(find.byTooltip('Bỏ lưu'));
    expect(saved?['title'], 'Alpha.pdf');
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Đã lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Beta'), findsNothing);
    await tester.tap(find.text('Chia sẻ'));
    await tester.pumpAndSettle();
    expect(find.text('Beta'), findsOneWidget);
    expect(find.byTooltip('Bỏ lưu'), findsNothing);
  });

  testWidgets('Small screen handles empty library and real page counts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var added = false;
    Future<void> show(List<RowData> rows) => tester.pumpWidget(
      MaterialApp(
        home: LibraryView(
          documents: AsyncData(rows),
          onAdd: () {
            added = true;
          },
          onRetry: () {},
          onSave: (_) {},
        ),
      ),
    );
    await show([]);
    await tester.tap(find.text('Thêm'));
    expect(added, isTrue);
    expect(find.text('Chưa có tài liệu'), findsOneWidget);
    await show([
      {'title': 'Thực hành.pdf', 'current_page': 2, 'page_count': 8},
    ]);
    expect(find.text('25%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
