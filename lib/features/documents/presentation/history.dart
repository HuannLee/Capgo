import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/records.dart';
import '../document_store.dart';
import '../domain/content.dart';
import 'paper.dart';
import 'mindmap.dart';
import 'rich_note.dart';

DateTime _date(RowData row) =>
    DateTime.parse(row['created_at'] as String).toLocal();

class History extends StatelessWidget {
  const History(this.store, this.row, this.versions, {super.key});
  final DocumentStore store;
  final RowData row;
  final List<RowData> versions;
  Future<void> view(BuildContext c, RowData version) async {
    final snapshot = jsonDecode(version['content_snapshot'] as String) as Data;
    final result = await push<bool>(
      c,
      PreviewVersion({...row, ...snapshot}, version),
    );
    if (result != true || !c.mounted) return;
    try {
      final restored = {...row, ...snapshot};
      await store.save(
        restored,
        summary: 'Khôi phục phiên bản ${version['version_number']}',
      );
      if (c.mounted) Navigator.pop(c, restored);
    } catch (_) {
      if (c.mounted) {
        message(c, 'Không thể khôi phục. Bản hiện tại vẫn được giữ.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => page(
    context,
    'Lịch sử phiên bản',
    ListView(
      children: [
        panel(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row['course_name'] as String? ??
                    (row['doc_type'] == 'mindmap' ? 'SƠ ĐỒ TƯ DUY' : 'GHI CHÚ'),
                style: TextStyle(color: accent(context)),
              ),
              Text(row['title'] as String, style: heading()),
              Text('${versions.length} phiên bản'),
            ],
          ),
          warm: true,
        ),
        if (versions.isEmpty) const Text('Chưa có phiên bản đã lưu.'),
        for (int i = 0; i < versions.length; i++) ...[
          gap,
          if (i == 0 ||
              !DateUtils.isSameDay(_date(versions[i - 1]), _date(versions[i])))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                DateUtils.isSameDay(_date(versions[i]), DateTime.now())
                    ? 'Hôm nay'
                    : DateFormat('dd/MM/yyyy').format(_date(versions[i])),
                style: heading(16),
              ),
            ),
          Row(
            children: [
              Icon(
                Icons.circle,
                size: 14,
                color: i == 0 ? olive : const Color(0xffcaa581),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: panel(
                  context,
                  ListTile(
                    title: Text(
                      "${DateFormat('HH:mm').format(_date(versions[i]))} · ${i == 0 ? 'Hiện tại' : 'Phiên bản ${versions[i]['version_number']}'}",
                    ),
                    subtitle: Text(versions[i]['summary'] as String),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => view(context, versions[i]),
                  ),
                  inset: 4,
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

class PreviewVersion extends StatelessWidget {
  const PreviewVersion(this.row, this.version, {super.key});
  final RowData row, version;
  @override
  Widget build(BuildContext context) {
    final body = bodyOf(row);
    final title = row['title'] as String;
    return page(
      context,
      'Xem phiên bản',
      ListView(
        children: [
          Text(title, style: heading(23)),
          Text(
            "Phiên bản ${version['version_number']} · ${DateFormat('dd/MM/yyyy HH:mm').format(_date(version))}",
          ),
          gap,
          if (row['doc_type'] == 'mindmap')
            SizedBox(height: 390, child: MindMap(objects(body['nodes'])))
          else
            panel(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText.rich(
                    NoteController(body).buildTextSpan(
                      context: context,
                      style: const TextStyle(height: 1.55),
                      withComposing: false,
                    ),
                  ),
                  gap,
                  Text(
                    body['tags'] ?? '',
                    style: TextStyle(color: accent(context)),
                  ),
                  if (body['linkTitle'] != null) Text(body['linkTitle']),
                ],
              ),
            ),
          gap,
          panel(
            context,
            const Text(
              'Khi khôi phục, bản này sẽ được lưu thành phiên bản mới. Bạn vẫn giữ được bản cũ.',
            ),
            warm: true,
          ),
          gap,
          action('Khôi phục phiên bản này', () async {
            if (await confirm(
                  context,
                  'Khôi phục “$title” thành phiên bản mới?',
                  'Khôi phục',
                ) &&
                context.mounted) {
              Navigator.pop(context, true);
            }
          }),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Quay lại lịch sử'),
          ),
        ],
      ),
    );
  }
}
