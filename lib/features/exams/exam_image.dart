import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/database/local_store.dart';
import '../../core/network/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../authentication/auth_controller.dart';

/// Pictures for exam questions, saved on the phone so an offline exam still
/// has its road signs. Questions are drawn from the server, so only the
/// pictures of exams the student was issued are fetched.
class ExamImageStore {
  ExamImageStore({
    required this.api,
    required this.store,
    Future<Directory> Function()? directory,
  }) : _directory = directory ?? _defaultDirectory;

  final ApiClient api;
  final LocalStore store;
  final Future<Directory> Function() _directory;

  static Future<Directory> _defaultDirectory() async => Directory(
    '${(await getApplicationDocumentsDirectory()).path}/exam_images',
  );

  /// The same address always gives the same id (String.hashCode is not stable
  /// between runs, so this is a fixed 64-bit FNV-1a hash).
  static String idFor(String url) {
    var hash = 0xcbf29ce484222325;
    for (final unit in url.codeUnits) {
      hash = ((hash ^ unit) * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
    }
    return 'img:${hash.toRadixString(16)}';
  }

  Future<File?> localFile(String userId, String url) async {
    final row = await store.file(userId, idFor(url));
    if (row == null) return null;
    final file = File(row.localPath);
    return await file.exists() ? file : null;
  }

  /// Best effort: a picture that cannot be fetched now simply loads from the
  /// network later.
  Future<void> prefetch(String userId, Iterable<String> urls) async {
    final dir = await _directory();
    await dir.create(recursive: true);
    for (final url in urls.toSet()) {
      try {
        if (await localFile(userId, url) != null) continue;
        final id = idFor(url);
        final path = '${dir.path}/${id.substring(4)}';
        await api.download(url, path);
        await store.saveFile(
          userId: userId,
          resourceId: id,
          title: 'exam picture',
          localPath: path,
          bytes: await File(path).length(),
        );
      } catch (_) {
        // Keep going with the others.
      }
    }
  }
}

final examImageStoreProvider = Provider<ExamImageStore>(
  (ref) => ExamImageStore(
    api: ref.watch(apiClientProvider),
    store: ref.watch(localStoreProvider),
  ),
);

/// A question's picture: the saved copy if there is one, otherwise the network.
class ExamImage extends ConsumerWidget {
  const ExamImage(this.url, {super.key});

  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final userId = ref.watch(currentUserIdProvider);
    final failed = Semantics(
      label: l10n.examImageUnavailable,
      child: Center(child: Text(l10n.examImageUnavailable)),
    );
    Widget network() => Image.network(
      url,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => failed,
    );
    if (userId == null) return network();
    return FutureBuilder<File?>(
      future: ref.read(examImageStoreProvider).localFile(userId, url),
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file == null) return network();
        return Image.file(file, fit: BoxFit.contain, errorBuilder: (_, _, _) => failed);
      },
    );
  }
}
