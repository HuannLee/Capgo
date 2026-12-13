import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import 'document_store.dart';
import 'presentation/paper.dart';

const _ink = Color(0xff302922),
    _coffee = Color(0xff895636),
    _muted = Color(0xff76695e),
    _sand = Color(0xffede8df),
    _olive = Color(0xff61734d),
    _paper = Color(0xfffffefb);
const _bold = FontWeight.w700, _semi = FontWeight.w600;

TextStyle _style(
  double size, [
  FontWeight weight = FontWeight.w400,
  Color color = _ink,
]) => TextStyle(
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 1.22,
  letterSpacing: 0,
);
BoxDecoration _box(Color color, double radius) =>
    BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius));

String _format(RowData row) {
  final ext = p.extension(row['title'] as String);
  return (ext.isEmpty ? row['doc_type'].toString() : ext.substring(1))
      .toUpperCase();
}

String _name(RowData row) {
  final title = row['title'] as String;
  return formats.contains(
        p.extension(title).toLowerCase().replaceFirst('.', ''),
      )
      ? p.basenameWithoutExtension(title)
      : title;
}

String _info(RowData row) {
  final bytes = row['size_bytes'] as int?;
  return [
    row['course_name'],
    row['folder_name'],
    if (bytes != null)
      bytes < 1048576
          ? '${(bytes / 1024).ceil()} KB'
          : "${(bytes / 1048576).toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '').replaceFirst('.', ',')} MB",
  ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
}

class LibraryView extends StatefulWidget {
  const LibraryView({
    super.key,
    required this.documents,
    required this.onRetry,
    required this.onAdd,
    required this.onSave,
    this.onOpen,
    this.onMore,
  });
  final ValueChanged<RowData>? onOpen, onMore;
  final AsyncValue<List<RowData>> documents;
  final VoidCallback onRetry;
  final VoidCallback? onAdd;
  final ValueChanged<RowData>? onSave;
  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
  String query = '', format = '';
  LibraryFilter filter = LibraryFilter.all;
  bool byName = false;

  Widget _search() => Container(
    constraints: const BoxConstraints(minHeight: 46),
    decoration: _box(_sand, 15),
    child: Row(
      children: [
        const SizedBox(width: 14),
        const Icon(Icons.search, size: 24, color: _muted),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            style: _style(14),
            cursorColor: _coffee,
            onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
            decoration: InputDecoration(
              isCollapsed: true,
              filled: false,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              hintText: 'Tìm tài liệu hoặc môn học',
              hintStyle: _style(14, FontWeight.w400, _muted),
            ),
          ),
        ),
        PopupMenuButton<String>(
          tooltip: format.isEmpty ? 'Lọc định dạng' : format,
          initialValue: format,
          onSelected: (v) => setState(() => format = v),
          itemBuilder: (_) => [
            const PopupMenuItem(value: '', child: Text('Tất cả định dạng')),
            for (final ext in [...formats, 'note', 'mindmap'])
              PopupMenuItem(
                value: ext.toUpperCase(),
                child: Text(ext.toUpperCase()),
              ),
          ],
          child: SizedBox(
            width: 50,
            height: 46,
            child: Center(
              child: format.isEmpty
                  ? const Icon(Icons.tune, size: 22, color: _coffee)
                  : Text(format, style: _style(12, _bold, _coffee)),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _filters() => Wrap(
    spacing: 8,
    runSpacing: 6,
    children: [
      for (final f in LibraryFilter.values)
        Semantics(
          button: true,
          selected: f == filter,
          child: InkWell(
            borderRadius: BorderRadius.circular(17),
            onTap: () => setState(() => filter = f),
            child: Container(
              width: 90,
              constraints: const BoxConstraints(minHeight: 35),
              alignment: Alignment.center,
              decoration: _box(filter == f ? _coffee : _sand, 17),
              child: Text(
                f.label,
                style: _style(
                  13,
                  _semi,
                  filter == f ? Colors.white : const Color(0xff615549),
                ),
              ),
            ),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final rows = widget.documents.asData?.value ?? const <RowData>[];
    final recent = rows.toList()
      ..sort(
        (a, b) => (b['read_at'] as String? ?? '').compareTo(
          a['read_at'] as String? ?? '',
        ),
      );
    final visible = rows
        .where(
          (r) =>
              filter.matches(r, '') &&
              (format.isEmpty || _format(r) == format) &&
              [
                r['title'],
                r['course_name'],
                r['folder_name'],
                r['content_text'],
              ].whereType<String>().any((s) => s.toLowerCase().contains(query)),
        )
        .toList();
    if (byName) {
      visible.sort(
        (a, b) => _name(a).toLowerCase().compareTo(_name(b).toLowerCase()),
      );
    }
    return Scaffold(
      backgroundColor: dark(context)
          ? const Color(0xff211e1a)
          : const Color(0xfff9f6ef),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    (46 - MediaQuery.paddingOf(context).top).clamp(3.0, 16.0),
                    20,
                    15,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Semantics(
                              button: true,
                              label: 'Quay lại',
                              child: InkWell(
                                onTap: () => Navigator.maybePop(context),
                                child: const SizedBox(
                                  width: 33,
                                  height: 42,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Icon(
                                      Icons.arrow_back,
                                      size: 22,
                                      color: Color(0xff815133),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: FittedBox(
                                alignment: Alignment.centerLeft,
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Tài liệu học tập',
                                  style: _style(
                                    22,
                                    _bold,
                                    dark(context) ? _paper : _ink,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Semantics(
                              button: true,
                              child: InkWell(
                                onTap: widget.onAdd,
                                child: Container(
                                  decoration: _box(_coffee, 15),
                                  width: 82,
                                  height: 39,
                                  alignment: Alignment.center,
                                  child: widget.onAdd == null
                                      ? const SizedBox.square(
                                          dimension: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : FittedBox(
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.add,
                                                size: 18,
                                                color: Colors.white,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Thêm',
                                                style: _style(
                                                  14,
                                                  _semi,
                                                  Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 17),
                        _search(),
                        const SizedBox(height: 21),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: rows.isEmpty
                              ? widget.onAdd
                              : () => widget.onOpen?.call(recent.first),
                          child: _ReadingCard(recent),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Thư viện',
                                style: _style(
                                  20,
                                  _bold,
                                  dark(context) ? _paper : _ink,
                                ),
                              ),
                            ),
                            PopupMenuButton<bool>(
                              tooltip: 'Sắp xếp',
                              initialValue: byName,
                              onSelected: (v) => setState(() => byName = v),
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: false,
                                  child: Text('Mới nhất'),
                                ),
                                PopupMenuItem(
                                  value: true,
                                  child: Text('Tên A–Z'),
                                ),
                              ],
                              child: SizedBox(
                                height: 36,
                                child: Row(
                                  children: [
                                    Text(
                                      byName ? 'Tên A–Z' : 'Mới nhất',
                                      style: _style(13, _semi, accent(context)),
                                    ),
                                    const SizedBox(width: 3),
                                    const Icon(
                                      Icons.keyboard_arrow_down,
                                      size: 21,
                                      color: _coffee,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _filters(),
                      ],
                    ),
                  ),
                ),
                if (visible.isEmpty)
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: _box(sheet(context), 18),
                      padding: const EdgeInsets.all(26),
                      alignment: Alignment.center,
                      child: widget.documents.when(
                        loading: () =>
                            const CircularProgressIndicator(color: _coffee),
                        error: (_, _) => TextButton(
                          onPressed: widget.onRetry,
                          child: const Text('Lỗi tải tài liệu · Thử lại'),
                        ),
                        data: (_) => Text(
                          rows.isEmpty
                              ? 'Nhấn Thêm để nhập tài liệu đầu tiên.'
                              : 'Không có tài liệu phù hợp',
                          textAlign: TextAlign.center,
                          style: _style(
                            14,
                            _semi,
                            dark(context) ? tan : _muted,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, i) => GestureDetector(
                        onTap: () => widget.onOpen?.call(visible[i]),
                        child: Container(
                          padding: EdgeInsets.only(
                            top: i == 0 ? 1 : 0,
                            bottom: i == visible.length - 1 ? 2 : 0,
                          ),
                          decoration: BoxDecoration(
                            color: sheet(context),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(i == 0 ? 18 : 0),
                              bottom: Radius.circular(
                                i == visible.length - 1 ? 18 : 0,
                              ),
                            ),
                          ),
                          child: _DocumentRow(
                            visible[i],
                            i == visible.length - 1,
                            widget.onSave,
                            widget.onMore,
                          ),
                        ),
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 21)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow(this.row, this.last, this.onSave, this.onMore);
  final ValueChanged<RowData>? onMore;
  final RowData row;
  final bool last;
  final ValueChanged<RowData>? onSave;
  @override
  Widget build(BuildContext context) {
    final saved = row['is_saved'] == 1;
    final (label, bg, fg) = switch (_format(row)) {
      'PDF' => ('PDF', const Color(0xfff6e3da), const Color(0xffa24f3e)),
      'PPTX' => ('PPT', const Color(0xfff9ebcf), const Color(0xffa06423)),
      'DOCX' => ('DOC', const Color(0xffe3ebf0), const Color(0xff456985)),
      final type => (type, const Color(0xffe8eedc), _olive),
    };
    final info = _info(row);
    return Container(
      margin: const EdgeInsets.only(left: 15, right: 8),
      constraints: const BoxConstraints(minHeight: 76),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: _box(bg, 12),
                padding: const EdgeInsets.all(5),
                alignment: Alignment.center,
                child: FittedBox(
                  child: Text(label, style: _style(12, _bold, fg)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name(row),
                      style: _style(15, _semi, dark(context) ? _paper : _ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (info.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        info,
                        style: _style(
                          12,
                          FontWeight.w400,
                          dark(context) ? tan : _muted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              _action(
                saved ? 'Bỏ lưu' : 'Đánh dấu đã lưu',
                saved ? Icons.bookmark : Icons.bookmark_border,
                accent(context),
                onSave == null ? null : () => onSave!(row),
              ),
              _action(
                'Chi tiết tài liệu',
                Icons.more_horiz,
                dark(context) ? tan : _muted,
                () => onMore?.call(row),
              ),
            ],
          ),
          if (!last)
            const Positioned(
              left: 1,
              right: 8,
              bottom: 0,
              child: ColoredBox(
                color: Color(0xffeee8de),
                child: SizedBox(height: 1),
              ),
            ),
        ],
      ),
    );
  }

  Widget _action(
    String label,
    IconData icon,
    Color color,
    VoidCallback? callback,
  ) => Tooltip(
    message: label,
    child: InkWell(
      onTap: callback,
      child: SizedBox(
        width: 34,
        height: 48,
        child: Icon(icon, color: color, size: 22),
      ),
    ),
  );
}

class _ReadingCard extends StatelessWidget {
  const _ReadingCard(this.rows);
  final List<RowData> rows;
  @override
  Widget build(BuildContext context) {
    // Imported files have no reading position until the reader provides one.
    final reading = rows.where((r) {
      final page = r['current_page'], count = r['page_count'];
      return page is int && count is int && page > 0 && page <= count;
    }).firstOrNull;
    final row = reading ?? rows.firstOrNull;
    final fraction = reading == null
        ? null
        : (reading['current_page'] as int) / (reading['page_count'] as int);
    final course = row?['course_name'] as String?;
    return Container(
      constraints: const BoxConstraints(minHeight: 149),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: _box(const Color(0xffeddfc8), 21),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ĐỌC TIẾP', style: _style(11, _bold, _coffee)),
                const SizedBox(height: 7),
                Text(
                  row == null ? 'Chưa có tài liệu' : course ?? _name(row),
                  style: _style(21, _bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  row == null
                      ? 'Thêm file để bắt đầu'
                      : course == null
                      ? _info(row)
                      : _name(row),
                  style: _style(13, FontWeight.w400, const Color(0xff625344)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 184),
                  child: Column(
                    children: [
                      Container(
                        height: 6,
                        decoration: _box(const Color(0xffd8c9b1), 3),
                        alignment: Alignment.centerLeft,
                        child: fraction == null
                            ? null
                            : FractionallySizedBox(
                                widthFactor: fraction,
                                child: Container(decoration: _box(_olive, 3)),
                              ),
                      ),
                      const SizedBox(height: 9),
                      if (fraction != null)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                "Trang ${reading!['current_page']} / ${reading['page_count']}",
                                style: _style(12, _semi, _olive),
                              ),
                            ),
                            Text(
                              '${(fraction * 100).round()}%',
                              style: _style(12, _bold, _olive),
                            ),
                          ],
                        )
                      else
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Chưa có tiến độ đọc',
                            style: _style(12, _semi, _olive),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Transform.rotate(
            angle: 0.139626,
            child: SizedBox(
              width: 94,
              height: 117,
              child: CustomPaint(
                painter: const _Cover(),
                child: Padding(
                  padding: const EdgeInsets.only(left: 18, top: 7, right: 8),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: row == null
                        ? null
                        : FittedBox(
                            child: Text(
                              _format(row),
                              style: _style(16, _bold, const Color(0xfffff4d9)),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Cover extends CustomPainter {
  const _Cover();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    void layer(double x, double y, double height, int color) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, 86, height),
            const Radius.circular(6),
          ),
          paint..color = Color(color),
        );
    layer(4, 6, 113, 0xffb49c7a);
    layer(1, 3, 113, 0xfffff9ec);
    layer(0, 0, 111, 0xff607456);
    canvas.drawRect(
      const Rect.fromLTWH(7, 0, 2, 111),
      paint..color = const Color(0xff94a083),
    );
    paint
      ..color = const Color(0xfff2d8ad)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7;
    for (double y = 49; y <= 71; y += 11) {
      canvas.drawOval(Rect.fromLTWH(21, y - 7, 42, 14), paint);
      canvas.drawPath(
        Path()
          ..moveTo(21, y)
          ..relativeLineTo(0, 10)
          ..relativeQuadraticBezierTo(21, 15, 42, 0)
          ..relativeLineTo(0, -10),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Cover oldDelegate) => false;
}
