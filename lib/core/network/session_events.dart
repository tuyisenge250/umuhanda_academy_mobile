import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Announces that the session can no longer be used. It is a stream so that
/// the network layer does not depend on the authentication feature.
final sessionExpiredEventsProvider = Provider<StreamController<void>>((ref) {
  final controller = StreamController<void>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});
