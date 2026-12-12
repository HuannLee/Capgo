import 'package:flutter/material.dart';
import '../document_store.dart';

const brown = Color(0xff895636),
    olive = Color(0xff61734d),
    cream = Color(0xfff9f6ef),
    tan = Color(0xffeddfc8);
const gap = SizedBox(height: 16);
bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
Color accent(BuildContext c) => dark(c) ? const Color(0xffedbb94) : brown;
Color sheet(BuildContext c) =>
    dark(c) ? const Color(0xff332f2a) : const Color(0xfffffefb);
TextStyle heading([double size = 19]) =>
    TextStyle(fontSize: size, fontWeight: FontWeight.w700);
void message(BuildContext c, String text) {
  if (c.mounted) {
    ScaffoldMessenger.of(c)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }
}

Future<T?> push<T>(BuildContext c, Widget page) =>
    Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => page));

Widget panel(
  BuildContext c,
  Widget child, {
  bool warm = false,
  double inset = 15,
}) => Material(
  color: warm ? (dark(c) ? const Color(0xff503d30) : tan) : sheet(c),
  borderRadius: BorderRadius.circular(17),
  clipBehavior: Clip.antiAlias,
  child: Padding(padding: EdgeInsets.all(inset), child: child),
);

InputDecoration inlineField(String hint) => InputDecoration(
  hintText: hint,
  filled: false,
  isCollapsed: true,
  contentPadding: EdgeInsets.zero,
  border: InputBorder.none,
  focusedBorder: InputBorder.none,
  enabledBorder: InputBorder.none,
);

Widget action(String title, VoidCallback? tap, {bool soft = false}) =>
    FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: soft ? tan : brown,
        foregroundColor: soft ? brown : Colors.white,
        minimumSize: const Size(40, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      onPressed: tap,
      child: Text(title, textAlign: TextAlign.center),
    );

Widget page(
  BuildContext c,
  String title,
  Widget body, {
  List<Widget> actions = const [],
}) => Scaffold(
  backgroundColor: dark(c) ? const Color(0xff211e1a) : cream,
  appBar: AppBar(
    leading: BackButton(color: accent(c)),
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
    titleSpacing: 0,
    title: Text(title, style: heading(), overflow: TextOverflow.ellipsis),
    actions: [
      for (final item in actions)
        TextButtonTheme(
          data: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: accent(c)),
          ),
          child: item,
        ),
    ],
  ),
  body: SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
      child: body,
    ),
  ),
);

Future<String?> ask(BuildContext c, String label, [String initial = '']) async {
  var value = initial;
  return showDialog<String>(
    context: c,
    builder: (d) => AlertDialog(
      scrollable: true,
      title: Text(label),
      content: TextFormField(
        initialValue: value,
        autofocus: true,
        maxLines: null,
        onChanged: (s) => value = s,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Hủy')),
        TextButton(
          onPressed: () {
            if (value.trim().isNotEmpty) Navigator.pop(d, value.trim());
          },
          child: const Text('Xong'),
        ),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext c, String title, String button) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(button),
          ),
        ],
      ),
    ) ??
    false;

Future<String?> options(BuildContext c, Map<String, String> choices) =>
    showModalBottomSheet<String>(
      context: c,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: sheet(c),
      builder: (d) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final e in choices.entries)
              ListTile(
                title: Text(e.value),
                trailing: Icon(Icons.chevron_right, color: accent(c)),
                onTap: () => Navigator.pop(d, e.key),
              ),
          ],
        ),
      ),
    );

class Classification extends StatelessWidget {
  const Classification(
    this.row,
    this.courses,
    this.rows,
    this.changed, {
    super.key,
  });
  final RowData row;
  final List<RowData> courses, rows;
  final VoidCallback changed;
  @override
  Widget build(BuildContext context) {
    final folders = rows
        .map((r) => r['folder_name'])
        .whereType<String>()
        .toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Môn học', style: heading(14)),
        const SizedBox(height: 6),
        panel(
          context,
          ListTile(
            title: Text(row['course_name'] as String? ?? 'Chọn môn học'),
            trailing: Icon(Icons.expand_more, color: accent(context)),
            onTap: () async {
              final id = await options(context, {
                '': 'Không gắn môn',
                for (final r in courses)
                  r['id'] as String: "${r['code']} · ${r['name']}",
              });
              if (id == null || !context.mounted) return;
              row['course_id'] = id.isEmpty ? null : id;
              row['course_name'] = courses
                  .where((r) => r['id'] == id)
                  .firstOrNull?['name'];
              changed();
            },
          ),
          inset: 0,
        ),
        gap,
        Text('Thư mục', style: heading(14)),
        const SizedBox(height: 6),
        panel(
          context,
          ListTile(
            title: Text(row['folder_name'] as String? ?? 'Chọn thư mục'),
            trailing: Icon(Icons.expand_more, color: accent(context)),
            onTap: () async {
              final id = await options(context, {
                '': 'Không gắn thư mục',
                'new': '+ Tạo thư mục',
                for (final f in folders) 'folder:$f': f,
              });
              if (id == null || !context.mounted) return;
              final value = id == 'new'
                  ? await ask(context, 'Tên thư mục')
                  : id.replaceFirst('folder:', '');
              if (value == null || !context.mounted) return;
              row['folder_name'] = value.isEmpty ? null : value;
              changed();
            },
          ),
          inset: 0,
        ),
      ],
    );
  }
}
