import 'dart:math';

final _random = Random.secure();

/// A random id for things the phone creates and the server must apply once
/// (an exam start, an offline operation). 128 bits from a secure generator.
String newOperationId() =>
    List.generate(32, (_) => _random.nextInt(16).toRadixString(16)).join();
