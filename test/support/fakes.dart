import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:umuhanda_academy/core/storage/session_store.dart';

class MemorySessionStore implements SessionStore {
  MemorySessionStore([this.session]);

  StoredSession? session;
  String install = 'test-installation-0123456789abcdef';

  @override
  Future<StoredSession?> read() async => session;

  @override
  Future<void> write(StoredSession value) async => session = value;

  @override
  Future<void> clear() async => session = null;

  @override
  Future<String> installationId() async => install;

  /// The access token, for tests that only care whether someone is signed in.
  String? get token => session?.accessToken;
}

/// Answers every request locally and records what was about to be sent.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions options) respond;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(Object? body, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
