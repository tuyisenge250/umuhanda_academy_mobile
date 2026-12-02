import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/database/local_store.dart';
import '../../core/network/api_client.dart';
import 'lesson_detail_repository.dart';

/// Saves lesson PDFs on the phone for reading without internet.
///
/// Only what the server showed this student for an unlocked lesson is offered,
/// so only authorised files are ever saved. Files are kept per student, and
/// removing one deletes the file itself, not only the list entry.
class LessonFilesService {
  LessonFilesService({
    required this.api,
    required this.store,
    Future<Directory> Function()? directory,
  }) : _directory = directory ?? _defaultDirectory;

  final ApiClient api;
  final LocalStore store;
  final Future<Directory> Function() _directory;

  static Future<Directory> _defaultDirectory() async => Directory(
    '${(await getApplicationDocumentsDirectory()).path}/lesson_files',
  );

  String _safeName(String id) => id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  Future<void> download(String userId, LessonFile file) async {
    final dir = Directory('${(await _directory()).path}/${_safeName(userId)}');
    await dir.create(recursive: true);
    final path = '${dir.path}/${_safeName(file.id)}.pdf';
    await api.download(file.url, path);
    await store.saveFile(
      userId: userId,
      resourceId: file.id,
      title: file.title,
      localPath: path,
      bytes: await File(path).length(),
    );
  }

  /// The saved copy, if it is still on the phone.
  Future<DownloadedFile?> saved(String userId, String fileId) async {
    final row = await store.file(userId, fileId);
    if (row == null) return null;
    if (await File(row.localPath).exists()) return row;
    await store.deleteFile(userId, fileId); // the file went missing: forget it
    return null;
  }

  Future<void> remove(String userId, String fileId) async {
    final row = await store.file(userId, fileId);
    if (row != null) {
      final file = File(row.localPath);
      if (await file.exists()) await file.delete();
    }
    await store.deleteFile(userId, fileId);
  }

  /// Returns false when no app can open the file.
  Future<bool> open(String path) async {
    final result = await OpenFilex.open(path);
    return result.type == ResultType.done;
  }
}

final lessonFilesServiceProvider = Provider<LessonFilesService>(
  (ref) => LessonFilesService(
    api: ref.watch(apiClientProvider),
    store: ref.watch(localStoreProvider),
  ),
);
