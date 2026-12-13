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

final _online = StreamProvider.autoDispose<bool>(
  (ref) => sl<NetworkInfo>().onStatusChange,
);
Future<DocumentStore> _store(String owner) async =>
    DocumentStore(await sl<AppDatabase>().database, owner);
final _documents = FutureProvider.autoDispose.family<List<RowData>, String>(
  (ref, id) async => (await _store(id)).list(),
);

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(authControllerProvider.select((s) => s.user?.id));
    if (owner == null || owner.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Đăng nhập để xem tài liệu')),
      );
    }
    return _Library(owner, key: ValueKey(owner));
  }
}

class _Library extends ConsumerStatefulWidget {
  const _Library(this.owner, {super.key});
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
      final store = await _store(widget.owner);
      if (!mounted) return;
      await action(store);
      if (mounted) {
        ref.invalidate(_documents(widget.owner));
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
      final store = await _store(widget.owner);
      final ok = await DocumentSync(store).run();
      if (mounted) {
        if (ok) ref.invalidate(_documents(widget.owner));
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

  Future<void> open(DocumentStore store, RowData row, [int? start]) async {
    final current = await store.find(row['id']!);
    if (!mounted || current == null) return;
    if (['note', 'mindmap', 'ocr'].contains(current['doc_type'])) {
      await editor(store, current);
      return;
    }
    final file = await localFile(current);
    if (!mounted) return;
    if (current['doc_type'] == 'pdf') {
      await push<void>(context, Reader(store, current, start: start));
    } else if ([
      '.jpg',
      '.png',
    ].contains(p.extension(file.path).toLowerCase())) {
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
      if (mounted && result.type != ResultType.done) {
        message(context, 'Cần ứng dụng hỗ trợ định dạng này để mở file.');
      }
    }
  }

  Future<void> editor(DocumentStore store, RowData row) async {
    final courses = await store.courses(), rows = await store.list();
    if (!mounted) return;
    await push<void>(
      context,
      Editor(store, row, courses, rows, (r, n) async {
        try {
          await open(store, r, n);
        } catch (_) {
          if (mounted) message(context, 'Không mở được tài liệu liên kết.');
        }
      }),
    );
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
    if (selection == 'file' || selection == 'ocr') {
      final done = await push<bool>(
        context,
        selection == 'file'
            ? ImportPage(store, rows, courses)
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
      await editor(store, {
        'id': newId(),
        'user_id': store.owner,
        'doc_type': selection,
        'title': name,
        'access_level': 'private',
      });
    }
  }

  Future<void> more(DocumentStore store, RowData row) async {
    final received = row['remote_owner'] != null;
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
        await open(store, row);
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
    final provider = _documents(widget.owner);
    ref.listen(_online, (previous, next) {
      if (next.asData?.value == true && previous?.asData?.value == false) {
        sync();
      }
    });
    return LibraryView(
      documents: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      onAdd: busy ? null : () => change(add),
      onOpen: (row) => change((store) => open(store, row)),
      onMore: (row) => change((store) => more(store, row)),
      onSave: busy ? null : (row) => change((store) => store.toggle(row)),
    );
  }
}
