import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../domain/study_deadline.dart';

class DeadlineFileStore {
  DeadlineFileStore({
    this.documentsDirectory = getApplicationDocumentsDirectory,
  });

  final Future<Directory> Function() documentsDirectory;

  Future<String> copy(SubmissionFile file) async {
    final root = await documentsDirectory();
    final folder = p.join('deadline_submissions', const Uuid().v4());
    final directory = Directory(p.join(root.path, folder));
    final extension =
        RegExp(r'\.[a-zA-Z0-9]{1,16}$').firstMatch(file.name)?.group(0) ?? '';
    final relativePath = p.join(folder, 'submission$extension');
    try {
      await directory.create(recursive: true);
      await File(file.path).copy(p.join(root.path, relativePath));
      return relativePath;
    } on FileSystemException {
      await _discard(directory);
      rethrow;
    }
  }

  Future<File> resolve(String relativePath) async {
    final root = await documentsDirectory();
    return File(p.join(root.path, relativePath));
  }

  Future<void> discard(String relativePath) async {
    try {
      await _discard((await resolve(relativePath)).parent);
    } on Exception {
      // The app directory may no longer be accessible.
    }
  }

  Future<void> _discard(Directory directory) async {
    try {
      await directory.delete(recursive: true);
    } on FileSystemException {
      // A failed cleanup must not turn a failed submit into a successful one.
    }
  }
}
