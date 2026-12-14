import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../document_store.dart';
import '../data/records.dart';
import '../domain/content.dart';
import 'paper.dart';

class ImportPage extends StatefulWidget {
  const ImportPage(
    this.store,
    this.rows,
    this.courses, {
    this.existing,
    this.initialCourse,
    this.kind,
    this.replaceId,
    super.key,
  });
  final String? kind, replaceId;
  final DocumentStore store;
  final List<RowData> rows, courses;
  final RowData? existing, initialCourse;
  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  late final RowData data = {
    if (widget.initialCourse case final course?) ...{
      'course_id': course['id'],
      'course_name': course['name'],
    },
    ...?(widget.existing),
    'resource_kind':
        widget.kind ?? widget.existing?['resource_kind'] ?? 'local_other',
    'access_level': widget.existing?['access_level'] ?? 'private',
  };
  File? file;
  bool busy = false;
  Future<void> pick() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: formats,
        withData: false,
      );
      if (result == null) return;
      final f = result.files.single;
      if (f.path == null) {
        throw const FormatException('Hãy chọn file có trên máy.');
      }
      final source = File(f.path!);
      final size = await source.length();
      validateDocument(f.name, size);
      if (!mounted) return;
      setState(() {
        file = source;
        data['title'] = f.name;
        data['size_bytes'] = size;
      });
    } catch (e) {
      if (mounted) {
        message(
          context,
          e is FormatException ? e.message : 'Không đọc được file đã chọn.',
        );
      }
    }
  }

  Future<void> save() async {
    final title = data['title'] as String?;
    if (title == null || title.trim().isEmpty) {
      message(context, 'Chọn file và nhập tên trước khi lưu.');
      return;
    }
    setState(() => busy = true);
    try {
      final names = widget.rows
          .where((r) => r['id'] != data['id'])
          .map((r) => r['title'] as String);
      final name = uniqueTitle(title.trim(), names);
      if (name != title &&
          !await confirm(context, 'Tên đã có. Lưu thành “$name”?', 'Lưu')) {
        return;
      }
      data['title'] = name;
      String? replaceId = widget.replaceId;
      if (replaceId == null &&
          data['resource_kind'] == 'local_syllabus' &&
          data['course_id'] != null) {
        final previous = widget.rows
            .where(
              (r) =>
                  r['course_id'] == data['course_id'] &&
                  r['resource_kind'] == 'local_syllabus' &&
                  r['id'] != data['id'],
            )
            .firstOrNull;
        if (previous != null) {
          if (!mounted ||
              !await confirm(
                context,
                'Thay đề cương hiện tại? Bản cũ vẫn ở thư viện.',
                'Thay thế',
              )) {
            return;
          }
          replaceId = previous['id'] as String;
        }
      }
      if (widget.existing == null) {
        final course = widget.courses
            .where((r) => r['id'] == data['course_id'])
            .firstOrNull;
        await widget.store.add(
          file!,
          name,
          course,
          data['folder_name'] as String? ?? '',
          data['access_level'] as String,
          kind: data['resource_kind'] as String?,
          replaceId: replaceId,
        );
      } else {
        await widget.store.save(data, replaceId: replaceId);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        message(
          context,
          e is FormatException
              ? e.message
              : 'Không lưu được. Kiểm tra dung lượng và file nguồn.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.existing != null;
    final title = data['title'] as String?;
    final size = data['size_bytes'] as int?;
    final ext = title == null ? '' : p.extension(title);
    return page(
      context,
      edit ? 'Quản lý tài liệu' : 'Thêm tài liệu',
      AbsorbPointer(
        absorbing: busy,
        child: ListView(
          children: [
            panel(
              context,
              Row(
                children: [
                  if (title != null) ...[
                    panel(
                      context,
                      Text(
                        ext.isEmpty ? 'Tệp' : ext.substring(1).toUpperCase(),
                        style: TextStyle(
                          color: accent(context),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      inset: 9,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title ?? 'PDF, DOCX, PPTX, JPG, PNG',
                          style: heading(15),
                        ),
                        Text(
                          size == null
                              ? 'Tối đa 50 MB'
                              : '${(size / 1048576).toStringAsFixed(2)} MB',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if (!edit)
                    TextButton(
                      onPressed: pick,
                      child: Text(title == null ? 'Chọn file' : 'Đổi tệp'),
                    )
                  else
                    IconButton(
                      tooltip: 'Đổi tên',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () async {
                        final isFile = data['local_path'] != null;
                        final name = await ask(
                          context,
                          'Đổi tên',
                          isFile ? p.basenameWithoutExtension(title!) : title!,
                        );
                        if (name == null || !context.mounted) return;
                        if (name.contains(RegExp(r'[/\\]'))) {
                          message(
                            context,
                            'Tên không được chứa dấu phân cách thư mục.',
                          );
                          return;
                        }
                        setState(
                          () => data['title'] = isFile ? '$name$ext' : name,
                        );
                      },
                    ),
                ],
              ),
              warm: true,
            ),
            gap,
            if (widget.kind != null)
              ListTile(
                title: Text(data['course_name'] as String),
                subtitle: Text(courseKinds[widget.kind]!),
              )
            else ...[
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: data['resource_kind'] as String?,
                decoration: const InputDecoration(labelText: 'Loại tài liệu'),
                items: [
                  for (final e in courseKinds.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() => data['resource_kind'] = v),
              ),
              Classification(
                data,
                widget.courses,
                widget.rows,
                () => setState(() {}),
              ),
            ],
            gap,
            Text('Quyền truy cập', style: heading(17)),
            gap,
            panel(
              context,
              Column(
                children: [
                  for (final e in accessLabels.entries)
                    ListTile(
                      title: Text(e.value),
                      onTap: () => setState(() => data['access_level'] = e.key),
                      trailing: Icon(
                        data['access_level'] == e.key
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                        color: data['access_level'] == e.key
                            ? olive
                            : Colors.grey,
                      ),
                    ),
                ],
              ),
              inset: 0,
            ),
            gap,
            Text(
              data['pending'] == 1
                  ? 'Đang chờ đồng bộ. Quyền trên máy chủ có thể chưa thay đổi.'
                  : data['published_access'] != null
                  ? 'Đã chia sẻ · ${accessLabels[data['published_access']]}'
                  : 'File lưu trên máy. Quyền chia sẻ chỉ có hiệu lực khi máy chủ xác nhận.',
              style: const TextStyle(fontSize: 13),
            ),
            gap,
            if (busy)
              const LinearProgressIndicator()
            else
              action(edit ? 'Lưu thay đổi' : 'Lưu vào thư viện', save),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
      ],
    );
  }
}
