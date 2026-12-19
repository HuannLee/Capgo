part of 'study_calendar_screen_test.dart';

void _previews() {
  testWidgets('Các màn lịch PNG', (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.padding = FakeViewPadding(top: 92, bottom: 130);
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      final fonts = FontLoader('Roboto');
      final files = Platform.isWindows
          ? ['C:/Windows/Fonts/segoeui.ttf', 'C:/Windows/Fonts/segoeuib.ttf']
          : ['assets/documents/roboto-regular.ttf'];
      for (final path in files) {
        fonts.addFont(File(path).readAsBytes().then(ByteData.sublistView));
      }
      await fonts.load();
    });
    final icons = FontLoader('MaterialIcons');
    await tester.runAsync(() async {
      icons.addFont(
        File(
          'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
        ).readAsBytes().then(ByteData.sublistView),
      );
      await icons.load();
    });
    Future<void> snap(String id) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('preview-root')),
      );
      expect(boundary.size, const Size(390, 844));
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/ui-preview/$id.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    Future<void> tap(String label) async {
      final finder = find.text(label).evaluate().isEmpty
          ? find.byTooltip(label)
          : find.text(label).last;
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    final repo = _Repository();
    final day = DateTime(2026, 10, 14, 14);
    final events = <ScheduleEvent>[];
    void add(
      int d,
      String name,
      int minutes,
      int duration, [
      String color = '#A77751',
      String icon = 'book',
    ]) {
      final start = DateTime(2026, 10, d, 0, minutes);
      events.add(
        ScheduleEvent(
          id: '$d$name',
          title: name,
          start: start,
          end: start.add(Duration(minutes: duration)),
          metadata: ScheduleEventMetadata(colorHex: color, iconName: icon),
        ),
      );
    }

    add(12, 'Dự án', 570, 85);
    add(13, 'UI/UX', 450, 95);
    add(14, 'UI/UX', 450, 95);
    add(14, 'Ôn bài', 630, 60, '#367451');
    add(14, 'Nhóm', 840, 90, '#AD4C53');
    add(15, 'Lab 5', 780, 85);
    add(16, 'SQL', 510, 85, '#367451');
    when(() => repo.list('u1')).thenAnswer((_) async => right(List.of(events)));
    await _openCalendar(tester, repo, now: () => day);
    await tap('Tuần');
    await snap('05.03');
    events.clear();
    for (final i in [2, 9, 12, 16, 19, 23, 27]) {
      add(i, 'Ôn tập', 480, 60);
    }
    add(14, 'Thiết kế UI/UX', 450, 90);
    add(14, 'Học nhóm CapGo', 840, 90, '#A77751', 'group');
    add(14, 'Tự học', 1050, 60);
    void refresh() => ProviderScope.containerOf(
      tester.element(find.byType(StudyCalendarScreen)),
      listen: false,
    ).invalidate(scheduleEventsProvider('u1'));
    refresh();
    await tester.pumpAndSettle();
    await tap('Tháng');
    await snap('05.04');
    events.clear();
    tester.view.padding = FakeViewPadding(top: 92, bottom: 30);
    await tap('Thêm sự kiện');
    await tester.enterText(_titleField, 'Học nhóm CapGo');
    await tester.enterText(_notesField, 'Hoàn thiện prototype cùng nhóm.');
    await tap('Học nhóm');
    await tap('Xanh lá');
    FocusManager.instance.primaryFocus?.unfocus();
    for (int i = 0; i < 2; i++) {
      await tester.tap(find.byType(Switch).at(i));
      await tester.pumpAndSettle();
    }
    await snap('05.05');
    for (int i = 0; i < 2; i++) {
      await tester.tap(find.byType(Switch).at(i));
      await tester.pumpAndSettle();
    }
    await tap('Tiếp tục');
    await tap('Tắt');
    await tap('15 phút');
    await tester.ensureVisible(find.text('Ngày'));
    await snap('05.06');
    await tap('Không lặp');
    await snap('05.07');
    await tester.pageBack();
    await tester.pumpAndSettle();
    const metadata = ScheduleEventMetadata(
      iconName: 'group',
      colorHex: '#367451',
      notes: 'Hoàn thiện prototype cùng nhóm.',
    );
    when(
      () => repo.add(
        userId: 'u1',
        title: 'Học nhóm CapGo',
        start: day,
        end: day.add(const Duration(hours: 1)),
        reminder: ScheduleReminder.fifteenMinutes,
        metadata: metadata,
      ),
    ).thenAnswer((_) async {
      final event = ScheduleEvent(
        id: 'group',
        title: 'Học nhóm CapGo',
        start: day,
        end: day.add(const Duration(hours: 1)),
        metadata: metadata,
        reminder: ScheduleReminder.fifteenMinutes,
      );
      events.add(event);
      return right(event);
    });
    await tap('Thêm sự kiện');
    expect(find.text('Hoàn tất'), findsOneWidget);
    await snap('05.08');
    await tap('Hoàn tất');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tap('Học nhóm CapGo');
    await snap('05.09');
    await tap('Xóa sự kiện');
    expect(find.text('Xóa sự kiện?'), findsOneWidget);
    await snap('05.10');
    await tap('Hủy');
  });
}
