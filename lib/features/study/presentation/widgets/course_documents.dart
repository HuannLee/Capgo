import 'assignment_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../documents/document_store.dart';
import '../../../documents/library_screen.dart';
import '../../../documents/presentation/import_page.dart';
import '../../../documents/presentation/paper.dart'
    show ask, confirm, message, options;
import '../../domain/study_course.dart';

class CourseDocuments extends ConsumerStatefulWidget {
  const CourseDocuments({
    super.key,
    required this.owner,
    required this.course,
    required this.kind,
    required this.label,
    required this.link,
    required this.legacy,
  });
  final String owner, label;
  final StudyCourse course;
  final CourseResourceKind kind;
  final Widget Function(String, String) link;
  final List<Widget> legacy;
  @override
  ConsumerState<CourseDocuments> createState() => _CourseDocumentsState();
}

class _CourseDocumentsState extends ConsumerState<CourseDocuments> {
  bool busy = false;
  String get keyName => 'local_${widget.kind.name}';
  String get course => widget.course.id;
  bool get active =>
      mounted && ref.read(authControllerProvider).user?.id == widget.owner;
  List<StudyCourseResource> get items =>
      widget.course.resources.where((r) => r.kind == widget.kind).toList();
  Future<void> run(String action, [StudyCourseResource? item]) async {
    if (busy || !active) return;
    setState(() => busy = true);
    try {
      String? source;
      if (action == 'add') {
        source = await options(context, {
          'file': 'Chọn file từ thiết bị',
          'library': 'Chọn từ thư viện tài liệu TV2-06',
          'url': 'Thêm đường dẫn HTTP/HTTPS',
        });
        if (!mounted || !active || source == null) return;
      }
      final owner = widget.owner;
      final store = await libraryStore(owner);
      final rows = await store.list();
      if (!mounted || !active) return;
      if (action == 'add') {
        final old =
            item ??
            (widget.kind == CourseResourceKind.syllabus
                ? items.where((r) => r.personal).firstOrNull
                : null);
        if (old != null &&
            !await confirm(
              context,
              'Thay “${old.title}”? Bản cũ vẫn ở thư viện.',
              'Thay thế',
            )) {
          return;
        }
        if (!mounted || !active) return;
        if (old == null &&
            widget.legacy.isNotEmpty &&
            !await confirm(
              context,
              'Dùng đề cương cá nhân làm bản chính? Bản gốc vẫn được giữ.',
              'Đồng ý',
            )) {
          return;
        }
        if (!mounted || !active) return;
        final courseRow = {'id': course, 'name': widget.course.name};
        if (source == 'file') {
          final saved = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => ImportPage(
                store,
                rows,
                [courseRow],
                initialCourse: courseRow,
                kind: keyName,
                replaceId: old?.id,
              ),
            ),
          );
          if (saved != true) return;
        } else if (source == 'library') {
          final available = rows.where(
            (r) =>
                personalDocument(r) &&
                !(r['course_id'] == course && r['resource_kind'] == keyName),
          );
          if (available.isEmpty) {
            throw const FormatException(
              'Không có tài liệu cá nhân khác để liên kết.',
            );
          }
          final id = await options(context, {
            for (final r in available)
              r['id'] as String: [
                r['title'],
                r['course_name'],
              ].whereType<String>().join(' · '),
          });
          if (!mounted || !active || id == null) return;
          final row = available.singleWhere((r) => r['id'] == id);
          if (row['course_id'] != null &&
              !await confirm(
                context,
                'Chuyển “${row['title']}” khỏi môn hoặc danh mục hiện tại?',
                'Chuyển',
              )) {
            return;
          }
          if (!mounted || !active) return;
          await store.linkResource(row, course, keyName, replaceId: old?.id);
        } else {
          final name = await ask(context, 'Tên tài liệu');
          if (!mounted || !active || name == null) return;
          final url = await ask(context, 'Đường dẫn HTTP/HTTPS');
          if (!mounted || !active || url == null) return;
          await store.addLink(course, keyName, name, url, replaceId: old?.id);
        }
      } else {
        final row = rows.singleWhere(
          (r) =>
              r['id'] == item!.id &&
              r['course_id'] == course &&
              r['resource_kind'] == keyName,
        );
        if (action == 'open') {
          await openDocument(context, store, row);
        } else if (action == 'rename') {
          final ext = row['local_path'] == null
              ? ''
              : p.extension(row['local_path'] as String);
          final title = await ask(
            context,
            'Tên tài liệu',
            ext.isEmpty ? item!.title : p.basenameWithoutExtension(item!.title),
          );
          if (!mounted || !active || title == null) return;
          if (title.trim().isEmpty || title.contains(RegExp(r'[/\\]'))) {
            throw const FormatException('Tên tài liệu không hợp lệ.');
          }
          await store.linkResource(
            row,
            course,
            keyName,
            title:
                '${title.trim()}${title.toLowerCase().endsWith(ext) ? '' : ext}',
          );
        } else if (action == 'remove') {
          if (!await confirm(
                context,
                'Gỡ khỏi môn? Tài liệu vẫn ở thư viện.',
                'Gỡ',
              ) ||
              !active) {
            return;
          }
          await store.linkResource(row, null, null);
        }
      }
      if (active) {
        ref.invalidate(libraryDocuments(owner));
        ref.invalidate(courseLibraryRevision(owner));
      }
    } catch (e) {
      if (mounted) {
        message(
          context,
          e is FormatException
              ? e.message
              : 'Không thể xử lý tài liệu. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = items;
    final replace =
        widget.kind == CourseResourceKind.syllabus &&
        list.any((r) => r.personal);
    final title = switch (widget.kind) {
      CourseResourceKind.slide => 'Slide bài giảng',
      CourseResourceKind.reference => 'Tài liệu tham khảo',
      _ => widget.label,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: heading)),
            Tooltip(
              message: 'Thêm ${widget.label}',
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: context.coffee,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                onPressed: busy ? null : () => run('add'),
                icon: Icon(replace ? Icons.edit_outlined : Icons.add, size: 17),
                label: Text(replace ? 'Thay thế' : 'Thêm'),
              ),
            ),
          ],
        ),
        if (list.isEmpty && widget.legacy.isEmpty)
          Text('Chưa có ${widget.label}.'),
        if (list.isNotEmpty && widget.legacy.isNotEmpty)
          const Text('Đề cương gốc'),
        ...widget.legacy,
        for (final r in list) ...[
          if (r.personal)
            StudyFileRow(
              r.title,
              source: r.url,
              meta: r.url?.isNotEmpty == true ? null : 'Thư viện cá nhân',
              onTap: busy ? null : () => run('open', r),
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz),
                enabled: !busy,
                onSelected: (a) => run(a, r),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Đổi tên')),
                  PopupMenuItem(value: 'add', child: Text('Thay thế')),
                  PopupMenuItem(value: 'remove', child: Text('Gỡ khỏi môn')),
                ],
              ),
            )
          else ...[
            if (r.url?.isNotEmpty ?? false)
              widget.link(r.title, r.url!)
            else
              StudyFileRow(r.title, meta: 'Tài liệu môn học'),
            if (r.content?.isNotEmpty ?? false) Text(r.content!),
          ],
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}
