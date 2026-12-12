import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/records.dart';
import '../domain/content.dart';
import '../document_store.dart';
import 'history.dart';
import 'paper.dart';
import 'rich_note.dart';
import 'mindmap.dart';

class Editor extends StatefulWidget {
  const Editor(
    this.store,
    this.row,
    this.courses,
    this.rows,
    this.open, {
    super.key,
  });
  final DocumentStore store;
  final RowData row;
  final List<RowData> courses, rows;
  final Future<void> Function(RowData, int?) open;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> with WidgetsBindingObserver {
  late RowData row;
  late Data body;
  late NoteController note;
  final title = TextEditingController();
  bool get map => row['doc_type'] == 'mindmap';
  bool get readOnly => row['remote_owner'] != null;
  Timer? timer;
  Future<bool> queue = Future.value(true);
  int revision = 0, stored = 0;
  bool failed = false, leaving = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load(widget.row);
    if (!readOnly && row['updated_at'] == null) {
      revision++;
      flush();
    }
  }

  void load(RowData input) {
    row = RowData.of(input);
    title.text = row['title'] as String;
    body = bodyOf(row);
    if (map) body['nodes'] ??= [rootNode(title.text)];
    note = NoteController(body);
  }

  void changed() {
    if (readOnly) return;
    timer?.cancel();
    setState(() {
      revision++;
      failed = false;
    });
    timer = Timer(const Duration(milliseconds: 850), flush);
  }

  Future<bool> flush() {
    timer?.cancel();
    if (readOnly || stored == revision) return queue;
    final seq = revision;
    if (!map) body.addAll(note.encode());
    row['title'] = title.text.trim().isEmpty
        ? (map ? 'Sơ đồ chưa đặt tên' : 'Ghi chú chưa đặt tên')
        : title.text.trim();
    row['body_json'] = jsonEncode(body);
    row['content_text'] = map
        ? objects(body['nodes']).map((n) => n['title']).join(' · ')
        : note.text;
    final input = RowData.of(row);
    final repository = widget.store;
    queue = queue.then((_) async {
      try {
        await repository.save(input);
        stored = seq;
        failed = false;
      } catch (_) {
        failed = true;
      }
      if (mounted) setState(() {});
      return !failed;
    });
    return queue;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) flush();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (timer?.isActive == true) flush();
    title.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> exit() async {
    if (leaving) return;
    if (!await flush() || !mounted) return;
    if (stored != revision) return;
    setState(() => leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> history() async {
    if (!await flush() || !mounted) return;
    try {
      final versions = await widget.store.history(row['id']!);
      if (!mounted) return;
      final data = await push<RowData>(
        context,
        History(widget.store, row, versions),
      );
      if (data == null || !mounted) return;
      final previous = note;
      setState(() => load(data));
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
      message(context, 'Đã khôi phục thành phiên bản mới.');
    } catch (_) {
      if (mounted) message(context, 'Không tải được lịch sử.');
    }
  }

  Future<void> classify() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: StatefulBuilder(
            builder: (ctx, refresh) =>
                Classification(row, widget.courses, widget.rows, () {
                  refresh(() {});
                  changed();
                }),
          ),
        ),
      ),
    );
  }

  Future<void> link() async {
    final files = widget.rows.where((e) => e['local_path'] != null);
    final selected = await options(context, {
      '': 'Bỏ liên kết',
      for (final file in files) file['id'] as String: file['title'] as String,
    });
    if (!mounted || selected == null) return;
    final file = files.where((r) => r['id'] == selected).firstOrNull;
    int? page;
    if (file?['doc_type'] == 'pdf') {
      final input = await ask(context, 'Trang PDF', '1');
      if (!mounted || input == null) return;
      page = int.tryParse(input);
      if (page == null || page < 1) {
        message(context, 'Số trang không hợp lệ');
        return;
      }
    }
    body.addAll({'link': selected, 'linkTitle': file?['title'], 'page': page});
    changed();
  }

  Widget _note(BuildContext c) => ListView(
    children: [
      if (!readOnly) NoteTools(note, changed),
      gap,
      TextField(
        readOnly: readOnly,
        controller: note,
        onChanged: (_) => changed(),
        minLines: 8,
        maxLines: null,
        style: const TextStyle(fontSize: 16, height: 1.55),
        decoration: inlineField('Viết ghi chú…'),
      ),
      for (final url
          in note.runs.map((e) => e['href']).whereType<String>().toSet())
        TextButton(
          onPressed: () async {
            final uri = Uri.tryParse(url);
            if (uri == null || uri.scheme != 'https' || !await launchUrl(uri)) {
              if (mounted) message(context, 'Không mở được liên kết');
            }
          },
          child: Text(url),
        ),
      if (body['linkTitle'] != null)
        TextButton(
          onPressed: () async {
            final file = await widget.store.find(body['link']);
            if (!mounted) return;
            if (file == null) {
              message(context, 'Không còn tài liệu liên kết.');
              return;
            }
            await widget.open(file, body['page']);
          },
          child: Text(
            "${body['linkTitle']}${body['page'] == null ? '' : ' · Trang ${body['page']}'}",
          ),
        ),
      if (!readOnly)
        TextButton.icon(
          onPressed: link,
          icon: const Icon(Icons.attach_file),
          label: const Text('Liên kết tài liệu'),
        ),
      Wrap(
        spacing: 6,
        children: [
          for (final tag
              in (body['tags'] as String? ?? '')
                  .split(',')
                  .where((s) => s.trim().isNotEmpty))
            Chip(label: Text('# ${tag.trim()}')),
          if (!readOnly)
            ActionChip(
              label: const Text('+ Gắn nhãn'),
              onPressed: () async {
                final tags = await ask(
                  context,
                  'Nhãn cách nhau bằng dấu phẩy',
                  body['tags'] ?? '',
                );
                if (tags != null && mounted) {
                  body['tags'] = tags;
                  changed();
                }
              },
            ),
        ],
      ),
      if (!readOnly)
        TextButton(onPressed: history, child: const Text('Lịch sử phiên bản')),
    ],
  );
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: leaving || readOnly || stored == revision,
      onPopInvokedWithResult: (did, _) {
        if (!did) exit();
      },
      child: page(
        context,
        map ? 'Sơ đồ tư duy' : 'Ghi chú',
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!map)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: readOnly ? null : classify,
                  child: Text(
                    (row['course_name'] as String? ?? 'Chọn môn học')
                        .toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            TextField(
              controller: title,
              readOnly: readOnly,
              onChanged: (_) => changed(),
              style: heading(map ? 17 : 23),
              decoration: const InputDecoration(
                hintText: 'Tiêu đề',
                isCollapsed: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
            gap,
            Expanded(
              child: map
                  ? MindMap(
                      objects(body['nodes']),
                      key: ObjectKey(body),
                      changed: readOnly ? null : changed,
                    )
                  : _note(context),
            ),
          ],
        ),
        actions: [
          if (!readOnly && map)
            IconButton(
              onPressed: history,
              tooltip: 'Lịch sử phiên bản',
              icon: const Icon(Icons.history),
            ),
          if (!readOnly)
            TextButton(
              onPressed: flush,
              child: Text(
                failed
                    ? 'Lỗi · Thử lại'
                    : stored == revision
                    ? (row['body_json'] == null ? 'Lưu' : 'Đã lưu')
                    : 'Đang lưu…',
              ),
            ),
        ],
      ),
    );
  }
}
