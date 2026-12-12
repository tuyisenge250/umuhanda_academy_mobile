// Makes the Android launcher icons, the launch-screen logo and the store icon from
// assets/images/logo_mark.png, drawn exactly as the logo is (no new design).
//
// Run it from the project folder when the logo changes:
//   flutter test tool/make_launcher_icons.dart
// It is a "test" only because that is how Flutter's image drawing is used outside an app.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _res = 'android/app/src/main/res';
const _white = ui.Color(0xFFFFFFFF);

/// Android's density buckets and their scale against mdpi.
const _densities = <String, double>{
  'mdpi': 1,
  'hdpi': 1.5,
  'xhdpi': 2,
  'xxhdpi': 3,
  'xxxhdpi': 4,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('make launcher icons', () async {
    final bytes = File('assets/images/logo_mark.png').readAsBytesSync();
    final codec = await ui.instantiateImageCodec(bytes);
    final logo = (await codec.getNextFrame()).image;

    for (final entry in _densities.entries) {
      final scale = entry.value;
      // Older phones (and any phone that cannot draw adaptive icons): the whole square.
      await _write(
        '$_res/mipmap-${entry.key}/ic_launcher.png',
        logo,
        size: 48 * scale,
        logoWidth: 48 * scale * 0.72,
        background: _white,
      );
      // Adaptive icon (Android 8 and later): a 108 dp layer; the phone cuts a shape out of the middle,
      // so the logo stays inside the 66 dp that every shape shows.
      await _write(
        '$_res/mipmap-${entry.key}/ic_launcher_foreground.png',
        logo,
        size: 108 * scale,
        logoWidth: 54 * scale,
      );
      // Shown on the launch screen of phones before Android 12 (later ones show the icon).
      await _write(
        '$_res/drawable-${entry.key}/launch_logo.png',
        logo,
        size: 160 * scale,
        logoWidth: 160 * scale,
        height: 160 * scale * logo.height / logo.width,
      );
    }
    // The picture the store listing asks for (512 x 512).
    await _write(
      'docs/store/play-icon-512.png',
      logo,
      size: 512,
      logoWidth: 512 * 0.72,
      background: _white,
    );
  });
}

Future<void> _write(
  String path,
  ui.Image logo, {
  required double size,
  required double logoWidth,
  double? height,
  ui.Color? background,
}) async {
  final width = size.round();
  final high = (height ?? size).round();
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  if (background != null) {
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), high.toDouble()),
      ui.Paint()..color = background,
    );
  }
  final logoHeight = logoWidth * logo.height / logo.width;
  canvas.drawImageRect(
    logo,
    ui.Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
    ui.Rect.fromLTWH(
      (width - logoWidth) / 2,
      (high - logoHeight) / 2,
      logoWidth,
      logoHeight,
    ),
    ui.Paint()
      ..isAntiAlias = true
      ..filterQuality = ui.FilterQuality.medium,
  );
  final image = await recorder.endRecording().toImage(width, high);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}
