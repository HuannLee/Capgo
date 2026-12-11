import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/network_info.dart';
import '../data/deadline_file_store.dart';
import '../domain/study_deadline.dart';

enum StudyOpenResult { opened, offline, missing, failed }

class StudyFileActions {
  StudyFileActions(this._files, this._network, {this.openLocal = _openLocal});

  final DeadlineFileStore _files;
  final NetworkInfo _network;
  final Future<StudyOpenResult> Function(String path) openLocal;

  Future<SubmissionFile?> pickSubmission() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null) return null;
    final file = result.files.single;
    final path = file.path;
    if (path == null) throw const FileSystemException('Missing file path');
    return SubmissionFile(name: file.name, path: path);
  }

  Future<StudyOpenResult> openInstructorFile(
    String? cachedPath,
    String? url,
  ) async {
    if (cachedPath != null && await File(cachedPath).exists()) {
      return openLocal(cachedPath);
    }
    if (url == null || url.trim().isEmpty) return StudyOpenResult.missing;
    return openLink(url);
  }

  Future<StudyOpenResult> openSubmission(String relativePath) async {
    final file = await _files.resolve(relativePath);
    if (!await file.exists()) return StudyOpenResult.missing;
    return openLocal(file.path);
  }

  Future<StudyOpenResult> openLink(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !['https', 'http'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      return StudyOpenResult.failed;
    }
    if (!await _network.isConnected) return StudyOpenResult.offline;
    return await launchUrl(uri, mode: LaunchMode.externalApplication)
        ? StudyOpenResult.opened
        : StudyOpenResult.failed;
  }

  static Future<StudyOpenResult> _openLocal(String path) async {
    final result = await OpenFilex.open(path);
    return result.type == ResultType.done
        ? StudyOpenResult.opened
        : StudyOpenResult.failed;
  }
}
