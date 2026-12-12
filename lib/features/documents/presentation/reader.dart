import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import '../document_store.dart';
import '../domain/content.dart';
import '../data/records.dart';
import 'paper.dart';

class Reader extends StatefulWidget {
  const Reader(this.store, this.row, {this.start, super.key});
  final DocumentStore store;
  final RowData row;
  final int? start;
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  PdfDocument? doc;
  PdfPageImage? image;
  ReadingState reading = ReadingState(1, 1, {});
  List<Data> saved = [], draft = [];
  String? tool, error;
  bool loading = false;
  double? sliding;
  Offset? anchor, end;
  final zoom = TransformationController();
  int get number => reading.page;
  Object get id => widget.row['id']!;
  @override
  void initState() {
    super.initState();
    render(widget.start ?? widget.row['current_page'] as int? ?? 1);
  }

  Future<void> persist() async {
    try {
      await widget.store.patch(id, reading.fields());
    } catch (_) {
      if (mounted) message(context, 'Không lưu được vị trí đọc.');
    }
  }

  Future<void> render(int n) async {
    if (!mounted || loading) return;
    setState(() {
      loading = true;
      error = null;
      sliding = null;
    });
    try {
      if (doc == null) {
        final file = await localFile(widget.row);
        doc = await PdfDocument.openFile(file.path);
        saved = objects(
          jsonDecode(widget.row['annotations_json'] as String? ?? '[]'),
        );
        reading = ReadingState(
          1,
          doc!.pagesCount,
          (jsonDecode(widget.row['bookmarks'] as String? ?? '[]') as List)
              .cast<int>()
              .toSet(),
        );
      }
      if (!mounted) return;
      final next = reading.go(n);
      final source = await doc!.getPage(next.page);
      try {
        final ratio = 2400 / math.max(source.width, source.height);
        final result = await source.render(
          width: source.width * ratio,
          height: source.height * ratio,
          backgroundColor: '#FFFFFF',
        );
        if (result == null) throw StateError('Page');
        if (!mounted) return;
        zoom.value = Matrix4.identity();
        reading = next;
        image = result;
        await persist();
      } finally {
        await source.close();
      }
    } catch (_) {
      error =
          'Không hiển thị được PDF. Kiểm tra file bị thiếu, hỏng hoặc có mật khẩu.';
    } finally {
      if (mounted) {
        setState(() => loading = false);
      } else {
        await doc?.close();
      }
    }
  }

  @override
  void dispose() {
    if (!loading) doc?.close();
    zoom.dispose();
    super.dispose();
  }

  void edit() {
    setState(() {
      draft = saved.map((e) => Data.of(e)).toList();
      tool = 'Tô sáng';
    });
  }

  void cancel() {
    setState(() {
      tool = null;
      anchor = end = null;
    });
  }

  Future<void> commit() async {
    try {
      await widget.store.patch(id, {'annotations_json': jsonEncode(draft)});
      if (mounted) {
        saved = draft;
        cancel();
        message(context, 'Đã lưu chú thích');
      }
    } catch (_) {
      if (mounted) message(context, 'Lưu chú thích thất bại');
    }
  }

  Future<void> annotate(Offset a, Offset b) async {
    final type = tool;
    String? text;
    if (type == 'Ghi chú') {
      text = await ask(context, 'Ghi chú · Trang $number');
      if (text == null || !mounted) return;
    }
    final now = stamp();
    setState(
      () => draft.add({
        'id': newId(),
        'page': number,
        'type': type,
        'text': text ?? '',
        'x': math.min(a.dx, b.dx),
        'y': math.min(a.dy, b.dy),
        'right': math.max(a.dx, b.dx),
        'bottom': math.max(a.dy, b.dy),
        'color': type == 'Tô sáng'
            ? 0x80ffcc44
            : type == 'Gạch chân'
            ? 0xffbe563c
            : 0xff895636,
        'created_at': now,
        'updated_at': now,
      }),
    );
  }

  Future<void> manage(Data item) async {
    final choice = await options(context, {
      'edit': item['text'] == '' ? 'Thêm nội dung' : 'Sửa ghi chú',
      'delete': 'Xóa chú thích',
    });
    if (!mounted) return;
    if (choice == 'delete') setState(() => draft.remove(item));
    if (choice == 'edit') {
      final text = await ask(context, 'Nội dung', item['text']);
      if (text != null && mounted) {
        setState(() {
          item['text'] = text;
          item['updated_at'] = stamp();
        });
      }
    }
  }

  Widget canvas() {
    final img = image!;
    final draw = tool != null && tool != 'Di chuyển';
    return InteractiveViewer(
      transformationController: zoom,
      maxScale: 6,
      panEnabled: !draw,
      scaleEnabled: !draw,
      child: Center(
        child: AspectRatio(
          aspectRatio: img.width! / img.height!,
          child: LayoutBuilder(
            builder: (c, box) {
              Offset unit(Offset o) => Offset(
                (o.dx / box.maxWidth).clamp(0, 1),
                (o.dy / box.maxHeight).clamp(0, 1),
              );
              final entries = (tool == null ? saved : draft)
                  .where((e) => e['page'] == number)
                  .toList();
              return GestureDetector(
                onTapUp: tool == 'Ghi chú'
                    ? (e) =>
                          annotate(unit(e.localPosition), unit(e.localPosition))
                    : null,
                onPanStart: draw && tool != 'Ghi chú'
                    ? (e) =>
                          setState(() => anchor = end = unit(e.localPosition))
                    : null,
                onPanUpdate: draw && tool != 'Ghi chú'
                    ? (e) => setState(() => end = unit(e.localPosition))
                    : null,
                onPanCancel: () => setState(() => anchor = end = null),
                onPanEnd: draw && tool != 'Ghi chú'
                    ? (_) {
                        if (anchor != null && end != null) {
                          annotate(anchor!, end!);
                        }
                        setState(() => anchor = end = null);
                      }
                    : null,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(img.bytes, fit: BoxFit.fill),
                    CustomPaint(painter: _Marks(entries, anchor, end, tool)),
                    for (final e in entries)
                      if (e['type'] == 'Ghi chú')
                        Positioned(
                          left: (e['x'] * box.maxWidth).clamp(
                            0.0,
                            math.max(0.0, box.maxWidth - 24),
                          ),
                          top: (e['y'] * box.maxHeight).clamp(
                            0.0,
                            math.max(0.0, box.maxHeight - 24),
                          ),
                          child: GestureDetector(
                            onTap: () => tool == null
                                ? message(context, e['text'])
                                : manage(e),
                            child: Container(
                              color: brown,
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              child: Text(
                                '${entries.indexOf(e) + 1}',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> jump() async {
    final input = await ask(
      context,
      'Đến trang (1–${reading.count})',
      '$number',
    );
    if (!mounted || input == null) return;
    final n = int.tryParse(input);
    if (n == null || n < 1 || n > reading.count) {
      message(context, 'Số trang không hợp lệ');
      return;
    }
    await render(n);
  }

  Future<void> bookmarks() async {
    final choices = {
      for (final n in reading.marks) '$n': 'Dấu trang · $n',
      for (final e in saved)
        'a${e['id']}': "Trang ${e['page']} · ${e['type']} ${e['text']}",
    };
    if (choices.isEmpty) {
      message(context, 'Chưa có dấu trang hoặc chú thích');
      return;
    }
    final key = await options(context, choices);
    if (key != null && mounted) {
      await render(
        int.tryParse(key) ??
            saved.firstWhere((e) => 'a${e['id']}' == key)['page'],
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final marked = reading.marks.contains(number);
    return PopScope(
      canPop: tool == null,
      onPopInvokedWithResult: (did, _) {
        if (!did && tool != null) cancel();
      },
      child: page(
        context,
        widget.row['title'] as String,
        loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
            ? Center(child: Text(error!))
            : Column(
                children: [
                  Expanded(child: canvas()),
                  if (tool == null) ...[
                    Slider(
                      activeColor: olive,
                      min: 1,
                      max: reading.count.toDouble(),
                      value: sliding ?? number.toDouble(),
                      onChanged: (v) => setState(() => sliding = v),
                      onChangeEnd: (v) => render(v.round()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: number == 1
                              ? null
                              : () => render(number - 1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Flexible(
                          child: TextButton(
                            onPressed: jump,
                            child: Text(
                              'Trang ${sliding?.round() ?? number} / ${reading.count}',
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: number == reading.count
                              ? null
                              : () => render(number + 1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: action(
                            marked ? 'Bỏ dấu trang' : 'Đánh dấu',
                            () {
                              setState(reading.toggle);
                              persist();
                            },
                            soft: true,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: action('Chú thích', edit)),
                      ],
                    ),
                  ] else ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final label in [
                            'Tô sáng',
                            'Gạch chân',
                            'Ghi chú',
                            'Di chuyển',
                          ])
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 8,
                              ),
                              child: action(
                                label,
                                () => setState(() => tool = label),
                                soft: tool != label,
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 92,
                      child: panel(
                        context,
                        ListView(
                          children: [
                            Text(
                              tool == 'Ghi chú'
                                  ? 'Chạm vào trang để thêm ghi chú'
                                  : tool == 'Di chuyển'
                                  ? 'Kéo hoặc chụm để thu phóng'
                                  : 'Kéo trên trang để đánh dấu vùng',
                            ),
                            for (final e in draft.where(
                              (e) => e['page'] == number,
                            ))
                              ListTile(
                                title: Text("${e['type']} · ${e['text']}"),
                                onTap: () => manage(e),
                                trailing: const Icon(Icons.edit_outlined),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
        actions: tool == null
            ? [
                TextButton(
                  onPressed: loading || error != null ? null : bookmarks,
                  child: const Text('Dấu trang'),
                ),
              ]
            : [
                TextButton(onPressed: cancel, child: const Text('Hủy')),
                TextButton(onPressed: commit, child: const Text('Lưu')),
              ],
      ),
    );
  }
}

class _Marks extends CustomPainter {
  _Marks(this.items, this.a, this.b, this.tool);
  final List<Data> items;
  final Offset? a, b;
  final String? tool;
  @override
  void paint(Canvas canvas, Size size) {
    void mark(String type, Offset start, Offset end, int color) {
      final rect = Rect.fromPoints(
        start.scale(size.width, size.height),
        end.scale(size.width, size.height),
      );
      final p = Paint()
        ..color = Color(color)
        ..strokeWidth = 2;
      if (type == 'Gạch chân') {
        canvas.drawLine(rect.bottomLeft, rect.bottomRight, p);
      }
      if (type == 'Tô sáng') {
        canvas.drawRect(
          rect.height < 4
              ? Rect.fromLTWH(rect.left, rect.top - 5, rect.width, 10)
              : rect,
          p,
        );
      }
    }

    for (final e in items) {
      mark(
        e['type'],
        Offset(e['x'], e['y']),
        Offset(e['right'], e['bottom']),
        e['color'],
      );
    }
    if (a != null && b != null) mark(tool!, a!, b!, 0x88efa933);
  }

  @override
  bool shouldRepaint(_Marks old) => true;
}
