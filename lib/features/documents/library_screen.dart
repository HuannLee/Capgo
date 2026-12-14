import 'package:url_launcher/url_launcher.dart';
import 'package:path/path.dart' as p;
import 'package:open_filex/open_filex.dart';
import '../../core/network/network_info.dart';
import 'data/document_sync.dart';
import 'data/records.dart';
import 'presentation/editor.dart';
import 'presentation/history.dart';
import 'presentation/import_page.dart';
import 'presentation/paper.dart';
import 'presentation/reader.dart';
import 'presentation/scanner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/di/injection_container.dart';
import '../auth/presentation/controllers/auth_controller.dart';
import 'document_store.dart';
import 'library_view.dart';

final courseLibraryRevision = Provider.autoDispose.family<Object, String>(
  (ref, id) => Object(),
);
final _online = StreamProvider.autoDispose<bool>(
  (ref) => sl<NetworkInfo>().onStatusChange,
);
Future<DocumentStore> libraryStore(String owner) async =>
    DocumentStore(await sl<AppDatabase>().database, owner);
final libraryDocuments = FutureProvider.autoDispose
    .family<List<RowData>, String>(
      (ref, id) async => (await libraryStore(id)).list(),
    );

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key, this.courseId, this.ownerId});
  final String? courseId, ownerId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(authControllerProvider.select((s) => s.user?.id));
    if (owner == null ||
        owner.isEmpty ||
        (ownerId != null && ownerId != owner)) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Đăng nhập để xem tài liệu')),
      );
    }
    return _Library(owner, courseId: courseId, key: ValueKey(owner));
  }
}

class _Library extends ConsumerStatefulWidget {
  const _Library(this.owner, {super.key, this.courseId});
  final String? courseId;
  final String owner;
  @override
  ConsumerState<_Library> createState() => _LibraryState();
}

class _LibraryState extends ConsumerState<_Library> {
  bool busy = false;

  Future<void> change(Future<void> Function(DocumentStore) action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final store = await libraryStore(widget.owner);
      if (!mounted) return;
      await action(store);
      if (mounted) {
        ref.invalidate(libraryDocuments(widget.owner));
        ref.invalidate(courseLibraryRevision(widget.owner));
        sync();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is FormatException
                  ? e.message
                  : 'Không thể lưu. Kiểm tra file và dung lượng thiết bị.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool syncing = false;
  bool retry = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) sync();
    });
  }

  Future<void> sync({bool report = false}) async {
    if (syncing) {
      retry = true;
      return;
    }
    syncing = true;
    try {
      final store = await libraryStore(widget.owner);
      final ok = await DocumentSync(store).run();
      if (mounted) {
        if (ok) ref.invalidate(libraryDocuments(widget.owner));
        if (report) {
          final pending = (await store.list()).any((e) => e['pending'] == 1);
          if (mounted) {
            message(
              context,
              ok && !pending
                  ? 'Đã đồng bộ'
                  : 'Đang chờ kết nối hoặc quyền chia sẻ từ máy chủ.',
            );
          }
        }
      }
    } catch (_) {
      if (mounted && report) {
        message(context, 'Chưa đồng bộ được. Dữ liệu trên máy vẫn được giữ.');
      }
    } finally {
      syncing = false;
      if (retry && mounted) {
        retry = false;
        sync();
      }
    }
  }

  Future<void> add(DocumentStore store) async {
    final selection = await options(context, {
      'file': 'Nhập tài liệu',
      'note': 'Tạo ghi chú',
      'mindmap': 'Tạo sơ đồ tư duy',
      'ocr': 'Quét văn bản OCR',
      'sync': 'Đồng bộ tài liệu',
    });
    if (selection == null || !mounted) return;
    if (selection == 'sync') {
      await sync(report: true);
      return;
    }
    final rows = await store.list(), courses = await store.courses();
    if (!mounted) return;
    final course = courses.where((r) => r['id'] == widget.courseId).firstOrNull;
    if (selection == 'file' || selection == 'ocr') {
      final done = await push<bool>(
        context,
        selection == 'file'
            ? ImportPage(store, rows, courses, initialCourse: course)
            : Scanner(store, rows, courses),
      );
      if (done == true && mounted) {
        message(context, 'Đã lưu vào thư viện trên máy.');
      }
    } else {
      final name = await ask(
        context,
        selection == 'note' ? 'Tiêu đề ghi chú' : 'Chủ đề trung tâm',
      );
      if (name == null || !mounted) return;
      await editDocument(context, store, {
        'id': newId(),
        'user_id': store.owner,
        'doc_type': selection,
        if (course != null) ...{
          'course_id': course['id'],
          'course_name': course['name'],
        },
        'title': name,
        'access_level': 'private',
      });
    }
  }

  Future<void> more(DocumentStore store, RowData row) async {
    final received = !personalDocument(row);
    final option = await options(context, {
      'open': 'Mở · ${row['title']}',
      if (!received) 'edit': 'Thông tin · Đổi tên · Thư mục · Quyền',
      if (['note', 'mindmap'].contains(row['doc_type']) && !received)
        'history': 'Lịch sử phiên bản',
      'sync': received
          ? 'Được chia sẻ · Chỉ đọc'
          : row['pending'] == 1
          ? 'Chờ đồng bộ · Thử lại'
          : row['published_access'] != null
          ? 'Đã chia sẻ · Đồng bộ'
          : 'Đồng bộ tài liệu',
      if (!received) 'delete': 'Xóa tài liệu',
    });
    if (option == null || !mounted) return;
    switch (option) {
      case 'open':
        await openDocument(context, store, row);
      case 'sync':
        await sync(report: true);
      case 'edit':
        final rows = await store.list(), courses = await store.courses();
        if (mounted) {
          await push<bool>(
            context,
            ImportPage(store, rows, courses, existing: row),
          );
        }
      case 'history':
        final versions = await store.history(row['id']!);
        if (!mounted) return;
        final restored = await push<RowData>(
          context,
          History(store, row, versions),
        );
        if (restored != null && mounted) {
          message(context, 'Đã khôi phục thành phiên bản mới.');
        }
      case 'delete':
        if (await confirm(
          context,
          'Xóa “${row['title']}” và lịch sử trên máy?',
          'Xóa',
        )) {
          await store.remove(row);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = libraryDocuments(widget.owner);
    ref.listen(_online, (previous, next) {
      if (next.asData?.value == true && previous?.asData?.value == false) {
        sync();
      }
    });
    return LibraryView(
      documents: ref
          .watch(provider)
          .whenData(
            (rows) => widget.courseId == null
                ? rows
                : documentsForCourse(rows, widget.owner, widget.courseId!),
          ),
      onRetry: () => ref.invalidate(provider),
      onAdd: busy ? null : () => change(add),
      onOpen: (row) => change((store) => openDocument(context, store, row)),
      onMore: (row) => change((store) => more(store, row)),
      onSave: busy ? null : (row) => change((store) => store.toggle(row)),
    );
  }
}

Future<void> openDocument(
  BuildContext context,
  DocumentStore store,
  RowData row, [
  int? start,
]) async {
  final current = await store.find(row['id']!);
  if (!context.mounted || current == null) return;
  if (['note', 'mindmap', 'ocr'].contains(current['doc_type'])) {
    await editDocument(context, store, current);
    return;
  }
  if (current['local_path'] == null && current['file_url'] is String) {
    final uri = Uri.tryParse(current['file_url'] as String);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      throw const FormatException('Liên kết không hợp lệ.');
    }
    if (!await sl<NetworkInfo>().isConnected) {
      throw const FormatException('Đang offline. Cần Internet để mở liên kết.');
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw const FormatException('Không mở được liên kết.');
    }
    return;
  }
  final file = await localFile(current);
  if (!context.mounted) return;
  if (current['doc_type'] == 'pdf') {
    await push<void>(context, Reader(store, current, start: start));
  } else if (['.jpg', '.png'].contains(p.extension(file.path).toLowerCase())) {
    await push<void>(
      context,
      Builder(
        builder: (c) => page(
          c,
          current['title'] as String,
          Center(
            child: InteractiveViewer(
              maxScale: 6,
              child: Image.file(
                file,
                errorBuilder: (_, _, _) => const Text('Không đọc được ảnh.'),
              ),
            ),
          ),
        ),
      ),
    );
  } else {
    final result = await OpenFilex.open(file.path);
    if (context.mounted && result.type != ResultType.done) {
      message(context, 'Cần ứng dụng hỗ trợ định dạng này để mở file.');
    }
  }
}

Future<void> editDocument(
  BuildContext context,
  DocumentStore store,
  RowData row,
) async {
  final courses = await store.courses(), rows = await store.list();
  if (!context.mounted) return;
  await push<void>(
    context,
    Editor(store, row, courses, rows, (r, n) async {
      try {
        await openDocument(context, store, r, n);
      } catch (_) {
        if (context.mounted) {
          message(context, 'Không mở được tài liệu liên kết.');
        }
      }
    }),
  );
}
