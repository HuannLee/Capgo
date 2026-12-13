import 'package:flutter/material.dart';
import '../domain/content.dart';
import 'paper.dart';

class NoteController extends TextEditingController {
  NoteController(Data body)
    : runs = objects(body['runs']).map((e) => Data.of(e)).toList(),
      super(text: body['text'] ?? '');
  List<Data> runs;
  final Set<String> active = {};
  @override
  set value(TextEditingValue next) {
    final before = text, after = next.text;
    if (before != after) {
      int left = 0, right = 0;
      while (left < before.length &&
          left < after.length &&
          before.codeUnitAt(left) == after.codeUnitAt(left)) {
        left++;
      }
      while (right < before.length - left &&
          right < after.length - left &&
          before.codeUnitAt(before.length - right - 1) ==
              after.codeUnitAt(after.length - right - 1)) {
        right++;
      }
      final delta = after.length - before.length;
      final oldEnd = before.length - right, newEnd = after.length - right;
      for (final r in runs) {
        final int start = r['a'], end = r['b'];
        r['a'] = start <= left
            ? start
            : start >= oldEnd
            ? start + delta
            : left;
        r['b'] = end <= left
            ? end
            : end >= oldEnd
            ? end + delta
            : newEnd;
      }
      runs.removeWhere((r) => r['a'] >= r['b']);
      if (newEnd > left) {
        for (final type in active) {
          runs.add({'a': left, 'b': newEnd, 'type': type});
        }
      }
    }
    super.value = next;
  }

  void toggle(String type, {String? href}) {
    final sel = selection;
    if (!sel.isValid || sel.isCollapsed) {
      if (href != null) {
        final at = sel.isValid ? sel.start : text.length;
        value = TextEditingValue(
          text: text.replaceRange(at, at, href),
          selection: TextSelection(
            baseOffset: at,
            extentOffset: at + href.length,
          ),
        );
        toggle(type, href: href);
        return;
      }
      if (!active.add(type)) active.remove(type);
    } else {
      final from = sel.start, to = sel.end;
      final overlaps = runs
          .where((r) => r['type'] == type && r['a'] < to && r['b'] > from)
          .toList();
      final remove = overlaps.any((r) => r['a'] <= from && r['b'] >= to);
      for (final r in overlaps) {
        runs.remove(r);
        if (r['a'] < from) runs.add({...r, 'b': from});
        if (r['b'] > to) runs.add({...r, 'a': to});
      }
      if (!remove || href != null) {
        runs.add({'a': from, 'b': to, 'type': type, 'href': ?href});
      }
    }
    notifyListeners();
  }

  void list(bool numbered) {
    final sel = selection;
    final start = sel.isValid ? sel.start : text.length;
    final from = start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
    final stop = sel.isValid ? sel.end : text.length;
    final points = [
      from,
      for (int i = from; i < stop; i++)
        if (text[i] == '\n') i + 1,
    ];
    int offset = 0;
    for (int i = 0; i < points.length; i++) {
      final at = points[i] + offset;
      final prefix = numbered ? '${i + 1}. ' : '• ';
      value = TextEditingValue(
        text: text.replaceRange(at, at, prefix),
        selection: TextSelection.collapsed(offset: at + prefix.length),
      );
      offset += prefix.length;
    }
  }

  Data encode() => {'text': text, 'runs': runs};
  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final cuts = {
      0,
      text.length,
      for (final r in runs) ...[r['a'] as int, r['b'] as int],
    }.where((i) => i >= 0 && i <= text.length).toList()..sort();
    final spans = <TextSpan>[];
    for (int i = 1; i < cuts.length; i++) {
      final a = cuts[i - 1], b = cuts[i];
      final types = runs
          .where((r) => r['a'] <= a && r['b'] >= b)
          .map((r) => r['type'])
          .toSet();
      spans.add(
        TextSpan(
          text: text.substring(a, b),
          style: TextStyle(
            fontWeight: types.contains('b') ? FontWeight.bold : null,
            fontStyle: types.contains('i') ? FontStyle.italic : null,
            decoration: types.contains('u') || types.contains('link')
                ? TextDecoration.underline
                : null,
            color: types.contains('link') ? accent(context) : null,
          ),
        ),
      );
    }
    return TextSpan(style: style, children: spans);
  }
}

class NoteTools extends StatelessWidget {
  const NoteTools(this.controller, this.changed, {super.key});
  final NoteController controller;
  final VoidCallback changed;
  @override
  Widget build(BuildContext context) => panel(
    context,
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (key, icon) in [
            ('b', Icons.format_bold),
            ('i', Icons.format_italic),
            ('u', Icons.format_underline),
            ('bullet', Icons.format_list_bulleted),
            ('number', Icons.format_list_numbered),
          ])
            IconButton(
              icon: Icon(icon),
              color: controller.active.contains(key) ? accent(context) : null,
              onPressed: () {
                if (key.length == 1) {
                  controller.toggle(key);
                } else {
                  controller.list(key == 'number');
                }
                changed();
              },
            ),
          TextButton(
            onPressed: () async {
              final url = await ask(context, 'Liên kết HTTPS', 'https://');
              if (url == null || !context.mounted) return;
              final uri = Uri.tryParse(url);
              if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
                message(context, 'Cần địa chỉ HTTPS hợp lệ');
                return;
              }
              controller.toggle('link', href: url);
              changed();
            },
            child: const Text('Liên kết'),
          ),
        ],
      ),
    ),
    inset: 0,
  );
}
