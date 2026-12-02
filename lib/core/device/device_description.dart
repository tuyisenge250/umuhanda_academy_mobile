import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the server is told about this phone. Deliberately small: a generic
/// name and the Android version, so the student can recognise the phone in
/// their device list. No hardware identifiers, no phone number, no location.
class DeviceDescription {
  const DeviceDescription({required this.name, required this.osVersion});

  final String name;
  final String osVersion;
}

final deviceDescriptionProvider = Provider<DeviceDescription>(
  (ref) => DeviceDescription(
    name: 'Android phone',
    osVersion: Platform.isAndroid ? Platform.operatingSystemVersion : 'unknown',
  ),
);
