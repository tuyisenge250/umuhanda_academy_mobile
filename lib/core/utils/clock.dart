import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef Clock = DateTime Function();

/// Replaced in tests. The phone's clock is only used for display and for
/// knowing when to stop sending an old token; the server decides access.
final clockProvider = Provider<Clock>((ref) => DateTime.now);
