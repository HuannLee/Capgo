import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import '../../../core/ai/ocr_service.dart';
import '../document_store.dart';
import '../domain/content.dart';
import '../data/export.dart';
import '../data/records.dart';
import 'paper.dart';
import 'reader.dart';

class Review extends StatefulWidget {
  const Review(
    this.store,
    this.rows,
    this.courses,
    this.file,
    this.result, {
    super.key,
  });
  final DocumentStore store;
  final List<RowData> rows, courses;
  final File file;
  final OcrResult result;
  @override
  State<Review> createState() => _ReviewState();
}

class _ReviewState extends State<Review> {
  late final controller = TextEditingController(
    text: cleanText(widget.result.fullText),
  );
  final name = TextEditingController();
  final RowData meta = {};
  bool busy = false;
  @override
  void dispose() {
    controller.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> save(String mode) async {
    final text = cleanText(controller.text);
    final title = name.text.trim();
    if (text.isEmpty || title.isEmpty || title.contains(RegExp(r'[/\\]'))) {
      message(context, 'Nhập tên hợp lệ và văn bản trước khi lưu.');
      return;
    }
    setState(() => busy = true);
    try {
      final fileName = uniqueTitle(
        mode == 'note' ? title : '$title.pdf',
        widget.rows.map((r) => r['title'] as String),
      );
      if (mode == 'note') {
        await widget.store.save({
          ...meta,
          'id': newId(),
          'user_id': widget.store.owner,
          'doc_type': 'note',
          'access_level': 'private',
          'title': fileName,
          'content_text': text,
          'body_json': jsonEncode({'text': text}),
          'ocr_latency_ms': widget.result.latencyMs,
        });
      } else {
        final bytes = await exportText(title, text);
        if (mode == 'share') {
          await Printing.sharePdf(bytes: bytes, filename: fileName);
          return;
        }
        final tmp = File(
          '${(await getTemporaryDirectory()).path}/${newId()}.pdf',
        );
        try {
          await tmp.writeAsBytes(bytes);
          final id = await widget.store.add(
            tmp,
            fileName,
            widget.courses
                .where((e) => e['id'] == meta['course_id'])
                .firstOrNull,
            meta['folder_name'] as String? ?? '',
            'private',
          );
          await widget.store.patch(id, {
            'ocr_latency_ms': widget.result.latencyMs,
            'content_text': text,
          });
          final pdf = await widget.store.find(id);
          if (mounted && pdf != null) {
            await push<void>(context, Reader(widget.store, pdf));
          }
        } finally {
          if (await tmp.exists()) await tmp.delete();
        }
      }
      if (mounted) Navigator.pop(context, 'done');
    } catch (e) {
      if (mounted) {
        message(
          context,
          e is FormatException
              ? e.message
              : 'Không thể lưu hoặc xuất file. Kiểm tra dung lượng và độ dài văn bản.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => page(
    context,
    'Kiểm tra văn bản',
    AbsorbPointer(
      absorbing: busy,
      child: ListView(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: ColoredBox(
              color: const Color(0xff494539),
              child: Image.file(
                widget.file,
                height: 155,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Text('Ảnh không còn trên máy'),
              ),
            ),
          ),
          gap,
          Row(
            children: [
              Expanded(child: Text('Văn bản nhận dạng', style: heading(16))),
              Chip(label: Text('${widget.result.latencyMs} ms')),
            ],
          ),
          if (widget.result.fullText.trim().isEmpty)
            const Text(
              'Không tìm thấy chữ. Hãy chọn ảnh khác hoặc nhập thủ công.',
            ),
          panel(
            context,
            Column(
              children: [
                TextField(
                  controller: controller,
                  minLines: 5,
                  maxLines: 10,
                  decoration: inlineField('Chạm để chỉnh sửa'),
                ),
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, 'gallery'),
                      child: const Text('Chọn ảnh khác'),
                    ),
                    TextButton(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: controller.text),
                        );
                        if (context.mounted) message(context, 'Đã sao chép');
                      },
                      child: const Text('Sao chép'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          gap,
          TextField(
            controller: name,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Tên tài liệu'),
          ),
          Classification(
            meta,
            widget.courses,
            widget.rows,
            () => setState(() {}),
          ),
          gap,
          if (busy)
            const LinearProgressIndicator()
          else ...[
            Row(
              children: [
                Expanded(
                  child: action('Xuất PDF', () => save('pdf'), soft: true),
                ),
                IconButton(
                  tooltip: 'Chia sẻ PDF',
                  onPressed: () => save('share'),
                  icon: const Icon(Icons.share_outlined),
                ),
              ],
            ),
            gap,
            action('Lưu ghi chú vào thư viện', () => save('note')),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context, 'scan'),
        child: const Text('Quét lại'),
      ),
    ],
  );
}
