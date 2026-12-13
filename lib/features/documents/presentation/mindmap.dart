import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/records.dart';
import '../domain/content.dart';
import 'paper.dart';

Data rootNode(String name) => {
  'id': newId(),
  'title': name,
  'x': 1100.0,
  'y': 1100.0,
  'color': 0xff895636,
  'text': '',
};

class MindMap extends StatefulWidget {
  const MindMap(this.nodes, {this.changed, super.key});
  final List<Data> nodes;
  final VoidCallback? changed;
  @override
  State<MindMap> createState() => _MindMapState();
}

class _MindMapState extends State<MindMap> {
  final zoom = TransformationController();
  late Data selected = widget.nodes.first;
  Data? connecting;
  Size viewport = Size.zero;
  void center([double scale = 1]) {
    final root = widget.nodes.first;
    zoom.value = Matrix4.identity()
      ..setEntry(0, 0, scale)
      ..setEntry(1, 1, scale)
      ..setTranslationRaw(
        viewport.width / 2 - (root['x'] + 62) * scale,
        viewport.height / 2 - (root['y'] + 26) * scale,
        0,
      );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) center();
    });
  }

  @override
  void dispose() {
    zoom.dispose();
    super.dispose();
  }

  void update() {
    setState(() {});
    widget.changed?.call();
  }

  Future<void> add() async {
    final name = await ask(context, 'Thêm nhánh');
    if (name == null || !mounted) return;
    final count = widget.nodes
        .where((e) => e['parent'] == selected['id'])
        .length;
    final side = count.isEven ? -1 : 1;
    final node = {
      ...rootNode(name),
      'parent': selected['id'],
      'x': (selected['x'] + side * 86).clamp(0.0, 2270.0),
      'y': (selected['y'] + (count % 4 < 2 ? -1 : 1) * (112 + count ~/ 4 * 75))
          .clamp(0.0, 2330.0),
      'color': side < 0 ? 0xffe8eedc : 0xffeddfc8,
    };
    widget.nodes.add(node);
    selected = node;
    update();
  }

  Future<void> edit() async {
    final key = await options(context, {
      'title': 'Tên chủ đề',
      'text': 'Nội dung · ${selected['text'] ?? ''}',
      'color': 'Đổi màu',
      if (selected['parent'] != null) 'remove': 'Xóa nhánh',
    });
    if (key == null || !mounted) return;
    if (key == 'remove') {
      if (!await confirm(context, 'Xóa cả nhánh và các chủ đề con?', 'Xóa') ||
          !mounted) {
        return;
      }
      Branches(widget.nodes).remove(selected);
      selected = widget.nodes.first;
    } else if (key == 'color') {
      const colors = [
        0xff895636,
        0xffe8eedc,
        0xffeddfc8,
        0xffe3ebf0,
        0xfff6e3da,
      ];
      selected[key] =
          colors[(colors.indexOf(selected[key]) + 1) % colors.length];
    } else {
      final s = await ask(
        context,
        key == 'title' ? 'Tên chủ đề' : 'Nội dung',
        selected[key] ?? '',
      );
      if (s == null || !mounted) return;
      selected[key] = s;
    }
    connecting = null;
    update();
  }

  @override
  Widget build(BuildContext context) {
    final editable = widget.changed != null;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              viewport = box.biggest;
              return ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: ColoredBox(
                  color: sheet(context),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: InteractiveViewer(
                          constrained: false,
                          transformationController: zoom,
                          minScale: .2,
                          maxScale: 3,
                          boundaryMargin: const EdgeInsets.all(800),
                          child: SizedBox.square(
                            dimension: 2400,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _Lines(widget.nodes),
                                  ),
                                ),
                                for (final n in widget.nodes)
                                  Positioned(
                                    key: ValueKey(n['id']),
                                    left: n['x'],
                                    top: n['y'],
                                    child: GestureDetector(
                                      onTap: () {
                                        if (connecting != null) {
                                          if (!Branches(
                                            widget.nodes,
                                          ).connect(connecting!, n)) {
                                            message(
                                              context,
                                              'Không thể nối vào chính nhánh này.',
                                            );
                                          }
                                          connecting = null;
                                          update();
                                        } else {
                                          setState(() => selected = n);
                                          if (!editable) {
                                            message(
                                              context,
                                              "${n['title']} · ${n['text'] ?? ''}",
                                            );
                                          }
                                        }
                                      },
                                      onDoubleTap: editable
                                          ? () {
                                              selected = n;
                                              edit();
                                            }
                                          : null,
                                      onPanUpdate: editable
                                          ? (d) {
                                              selected = n;
                                              n['x'] = (n['x'] + d.delta.dx)
                                                  .clamp(0.0, 2270.0);
                                              n['y'] = (n['y'] + d.delta.dy)
                                                  .clamp(0.0, 2330.0);
                                              update();
                                            }
                                          : null,
                                      child: Container(
                                        width: 124,
                                        height: 52,
                                        alignment: Alignment.center,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Color(n['color']),
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                          border: n == selected && editable
                                              ? Border.all(
                                                  color: olive,
                                                  width: 2,
                                                )
                                              : null,
                                        ),
                                        child: Text(
                                          n['title'],
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: n['color'] == 0xff895636
                                                ? Colors.white
                                                : const Color(0xff302922),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: ValueListenableBuilder(
                          valueListenable: zoom,
                          builder: (c, m, _) => TextButton(
                            onPressed: () => center(),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.center_focus_strong, size: 18),
                                Text(
                                  ' ${(m.getMaxScaleOnAxis() * 100).round()}%',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (editable) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: action('+ Thêm nhánh', add)),
              IconButton(
                onPressed: edit,
                icon: const Icon(Icons.edit_outlined),
              ),
              Expanded(
                child: action(
                  connecting == null ? 'Nối chủ đề' : 'Hủy nối',
                  () {
                    if (selected['parent'] == null) {
                      message(
                        context,
                        'Chọn nhánh con để chuyển sang chủ đề khác.',
                      );
                      return;
                    }
                    setState(
                      () => connecting = connecting == null ? selected : null,
                    );
                    if (connecting != null) {
                      message(context, 'Chọn chủ đề cha mới.');
                    }
                  },
                  soft: true,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Lines extends CustomPainter {
  _Lines(this.nodes);
  final List<Data> nodes;
  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()..color = const Color(0x30967950);
    final bounds = canvas.getLocalClipBounds();
    for (
      double x = math.max(0, (bounds.left / 18).floor() * 18);
      x < bounds.right;
      x += 18
    ) {
      for (
        double y = math.max(0, (bounds.top / 18).floor() * 18);
        y < bounds.bottom;
        y += 18
      ) {
        canvas.drawCircle(Offset(x, y), 1, brush);
      }
    }
    final index = {for (final n in nodes) n['id']: n};
    for (final n in nodes) {
      final parent = index[n['parent']];
      if (parent == null) continue;
      final double x = parent['x'] + 62,
          y = parent['y'] + 26,
          u = n['x'] + 62,
          v = n['y'] + 26;
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..cubicTo(x, (y + v) / 2, u, (y + v) / 2, u, v),
        brush
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = u < x ? olive : brown,
      );
    }
  }

  @override
  bool shouldRepaint(_Lines old) => true;
}
