import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:path_parsing/path_parsing.dart';

import '../../l10n/app_localizations.dart';

/// The animated picture on the first screen: a learner's car on the road,
/// signs, an exam sheet and a trophy.
///
/// It is `design/hero_illustration.svg` redrawn on a canvas, because Flutter's
/// SVG packages ignore the file's CSS animations. The coordinates, colours and
/// timings are the file's; change both together. It keeps its own colours,
/// like the logo.
///
/// It fills the space it is given, drawing the square picture as large as fits
/// in the middle. It stands still when the phone asks for reduced motion, and
/// stops drawing while it is not visible.
class HeroIllustration extends StatefulWidget {
  const HeroIllustration({super.key});

  /// The moment shown when motion is off: every tick and the score are visible.
  static const double stillTime = 2.5;

  @override
  State<HeroIllustration> createState() => _HeroIllustrationState();
}

class _HeroIllustrationState extends State<HeroIllustration>
    with SingleTickerProviderStateMixin {
  /// Seconds since the animation started.
  final ValueNotifier<double> _time = ValueNotifier(HeroIllustration.stillTime);
  late final Ticker _ticker = createTicker(
    (elapsed) =>
        _time.value = elapsed.inMicroseconds / Duration.microsecondsPerSecond,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
      _time.value = HeroIllustration.stillTime;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Decoration only, so screen readers skip it.
    return ExcludeSemantics(
      // Keeps each animation frame from repainting the whole page.
      child: RepaintBoundary(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: CustomPaint(
              size: Size.infinite,
              painter: HeroPainter(
                time: _time,
                passedLabel: '${AppLocalizations.of(context).passed}!',
                fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HeroPainter extends CustomPainter {
  HeroPainter({required this.time, required this.passedLabel, this.fontFamily})
    : super(repaint: time);

  final ValueNotifier<double> time;

  /// The word on the badge under the trophy.
  final String passedLabel;
  final String? fontFamily;

  static const _white = Color(0xFFFFFFFF);
  static const _sky = Color(0xFFDBEAFE);
  static const _road = Color(0xFF0F172A);
  static const _pole = Color(0xFF64748B);
  static const _red = Color(0xFFDC2626);
  static const _orange = Color(0xFFF97316);
  static const _blue = Color(0xFF1B55A5);
  static const _yellow = Color(0xFFFACC15);
  static const _amber = Color(0xFFD97706);
  static const _green = Color(0xFF16A34A);
  static const _grey = Color(0xFFCBD5E1);
  static const _carDark = Color(0xFFC2410C);

  static const _cup = 'M62 52 H122 V80 Q122 112 92 118 Q62 112 62 80 Z';

  /// Confetti: x, width, height, corner, colour, duration and delay.
  static const List<(double, double, double, double, Color, double, double)>
  _confetti = [
    (40, 10, 5, 1.5, _orange, 5.5, -1),
    (150, 8, 8, 4, _blue, 6.5, -3),
    (230, 10, 5, 1.5, Color(0xFF22C55E), 5, -2),
    (300, 7, 7, 1.5, _yellow, 6, -4.5),
    (372, 10, 5, 1.5, _red, 5.8, -0.5),
    (460, 8, 8, 4, _orange, 6.8, -2.5),
    (100, 7, 7, 1.5, _yellow, 7, -5),
    (420, 10, 5, 1.5, _blue, 5.2, -3.8),
    (190, 8, 8, 4, _red, 6.2, -1.8),
  ];

  static final Map<String, Path> _paths = {};

  static Path _path(String data) => _paths.putIfAbsent(data, () {
    final proxy = _PathBuilder();
    writeSvgPathDataToPath(data, proxy);
    return proxy.path;
  });

  /// How far through one repetition an animation is, or null before its delay.
  static double? _phase(double t, double duration, [double delay = 0]) {
    final local = t - delay;
    return local < 0 ? null : (local % duration) / duration;
  }

  /// A value along CSS-style keyframes, eased between each pair.
  static double _keyframes(
    double progress,
    List<(double, double)> frames, [
    Curve curve = Curves.easeInOut,
  ]) {
    for (var i = 1; i < frames.length; i++) {
      final (end, to) = frames[i];
      if (progress > end) continue;
      final (start, from) = frames[i - 1];
      final span = end - start;
      final eased = curve.transform(
        span == 0 ? 1 : ((progress - start) / span).clamp(0.0, 1.0),
      );
      return from + (to - from) * eased;
    }
    return frames.last.$2;
  }

  /// Forwards, then backwards: CSS `alternate`.
  static double _alternate(double t, double duration) {
    final cycle = (t % (2 * duration)) / duration;
    return Curves.easeInOut.transform(cycle <= 1 ? cycle : 2 - cycle);
  }

  static Paint _fill(Color color) => Paint()..color = color;

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  static void _box(
    Canvas canvas,
    double x,
    double y,
    double width,
    double height,
    double corner,
    Color color,
  ) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, width, height),
      Radius.circular(corner),
    ),
    _fill(color),
  );

  static void _shadow(Canvas canvas, Path shape) => canvas.drawPath(
    shape.shift(const Offset(0, 6)),
    Paint()
      ..color = _road.withValues(alpha: 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
  );

  /// Turns and scales about [origin], inside a saved canvas state.
  static void _around(
    Canvas canvas,
    Offset origin, {
    double degrees = 0,
    double scale = 1,
    required VoidCallback draw,
  }) {
    canvas
      ..save()
      ..translate(origin.dx, origin.dy)
      ..rotate(degrees * math.pi / 180)
      ..scale(scale)
      ..translate(-origin.dx, -origin.dy);
    draw();
    canvas.restore();
  }

  /// SVG text: [x] is the middle or the end, [y] the baseline.
  void _text(
    Canvas canvas,
    String words,
    double x,
    double y, {
    required double size,
    required Color color,
    FontWeight weight = FontWeight.w800,
    bool alignEnd = false,
    double? maxWidth,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: words,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: size,
          fontWeight: weight,
          color: color,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final baseline = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    // A longer translation shrinks to stay inside its badge.
    final shrink = maxWidth == null || painter.width <= maxWidth
        ? 1.0
        : maxWidth / painter.width;
    canvas
      ..save()
      ..translate(x, y)
      ..scale(shrink);
    painter.paint(
      canvas,
      Offset(alignEnd ? -painter.width : -painter.width / 2, -baseline),
    );
    canvas.restore();
    painter.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    // The picture is square: as large as fits, in the middle.
    final side = math.min(size.width, size.height);
    canvas
      ..save()
      ..translate((size.width - side) / 2, (size.height - side) / 2)
      ..scale(side / 512)
      ..clipRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 512, 512),
          const Radius.circular(112),
        ),
      )
      ..drawRect(const Rect.fromLTWH(0, 0, 512, 512), _fill(_white))
      ..drawPath(
        _path('M0 300 Q130 262 256 280 T512 286 V512 H0 Z'),
        _fill(_sky),
      );
    _paintConfetti(canvas, t);
    _paintRoad(canvas, t);
    _paintSigns(canvas, t);
    _paintTrophy(canvas, t);
    _paintSparkles(canvas, t);
    _paintExamSheet(canvas, t);
    _paintCar(canvas, t);
    canvas.restore();
  }

  void _paintConfetti(Canvas canvas, double t) {
    for (final (x, w, h, corner, color, duration, delay) in _confetti) {
      final p = _phase(t, duration, delay)!;
      canvas
        ..save()
        ..translate(x, -60 + 620 * p)
        ..rotate(540 * p * math.pi / 180);
      _box(canvas, 0, 0, w, h, corner, color.withValues(alpha: 0.95));
      canvas.restore();
    }
  }

  void _paintRoad(Canvas canvas, double t) {
    final edge = _fill(_white.withValues(alpha: 0.18));
    canvas
      ..drawPath(_path('M70 512 L230 282 H282 L442 512 Z'), _fill(_road))
      ..drawPath(_path('M70 512 L230 282 H238 L92 512 Z'), edge)
      ..drawPath(_path('M420 512 L274 282 H282 L442 512 Z'), edge);

    // Dashes of 18 with gaps of 26, moving towards the viewer.
    final shift = 44 * _phase(t, 0.9)!;
    final line = _stroke(_white.withValues(alpha: 0.8), 7);
    for (var start = 290 + shift - 44; start < 512; start += 44) {
      final from = math.max(start, 290.0);
      final to = math.min(start + 18, 512.0);
      if (to > from) {
        canvas.drawLine(Offset(256, from), Offset(256, to), line);
      }
    }
  }

  void _paintSigns(Canvas canvas, double t) {
    double wobble(double delay) {
      final p = _phase(t, 3, delay);
      return p == null
          ? 0
          : _keyframes(p, const [
              (0, 0),
              (0.8, 0),
              (0.85, -5),
              (0.9, 4),
              (0.95, -2),
              (1, 0),
            ]);
    }

    _around(
      canvas,
      const Offset(70, 400),
      degrees: wobble(0),
      draw: () {
        _box(canvas, 66, 270, 8, 130, 3, _pole);
        final triangle = _path('M70 206 L112 278 L28 278 Z');
        _shadow(canvas, triangle);
        canvas
          ..drawPath(triangle, _fill(_white))
          ..drawPath(triangle, _stroke(_red, 10))
          ..drawLine(
            const Offset(70, 230),
            const Offset(70, 254),
            _stroke(_road, 7),
          )
          ..drawCircle(const Offset(70, 266), 4.5, _fill(_road));
      },
    );

    _around(
      canvas,
      const Offset(442, 400),
      degrees: wobble(1.5),
      draw: () {
        _box(canvas, 438, 268, 8, 132, 3, _pole);
        const centre = Offset(442, 236);
        _shadow(
          canvas,
          Path()..addOval(Rect.fromCircle(center: centre, radius: 43)),
        );
        canvas
          ..drawCircle(centre, 38, _fill(_white))
          ..drawCircle(centre, 38, _stroke(_red, 10));
        _text(canvas, '40', 442, 248, size: 32, color: _road);
      },
    );
  }

  void _paintTrophy(Canvas canvas, double t) {
    // Eight rays drawn as one shape, so their overlap is not darker.
    final rays = Path();
    final ray = _path('M92 86 L80 10 H104 Z');
    for (var i = 0; i < 8; i++) {
      final turn = Matrix4.identity()
        ..translateByDouble(92, 86, 0, 1)
        ..rotateZ(i * math.pi / 4)
        ..translateByDouble(-92, -86, 0, 1);
      rays.addPath(ray, Offset.zero, matrix4: turn.storage);
    }
    _around(
      canvas,
      const Offset(92, 86),
      degrees: 360 * _phase(t, 12)!,
      draw: () => canvas.drawPath(
        rays,
        _fill(const Color(0xFFFDE68A).withValues(alpha: 0.55)),
      ),
    );

    final p = _phase(t, 2.2)!;
    final lift = _keyframes(p, const [(0, 0), (0.5, -6), (1, 0)]);
    final tilt = _keyframes(p, const [(0, -3), (0.5, 3), (1, -3)]);
    canvas
      ..save()
      ..translate(0, lift);
    _around(
      canvas,
      const Offset(92, 150),
      degrees: tilt,
      draw: () {
        final cup = _path(_cup);
        _shadow(
          canvas,
          Path()
            ..addPath(cup, Offset.zero)
            ..addRect(const Rect.fromLTWH(64, 130, 56, 20)),
        );
        final handle = _stroke(_amber, 7);
        canvas
          ..drawPath(_path('M64 60 H48 Q42 60 42 68 Q42 92 70 96'), handle)
          ..drawPath(
            _path('M120 60 H136 Q142 60 142 68 Q142 92 114 96'),
            handle,
          )
          ..drawPath(
            cup,
            Paint()
              ..shader = ui.Gradient.linear(
                const Offset(62, 52),
                const Offset(122, 118),
                const [Color(0xFFFDE047), _yellow, _amber],
                const [0, 0.55, 1],
              ),
          );
        _paintShine(canvas, t, cup);
        canvas.drawPath(
          _path(
            'M92 66 l5 10 11 1.5 -8 7.5 2 11 -10 -5.5 -10 5.5 2 -11 '
            '-8 -7.5 11 -1.5 z',
          ),
          _fill(_white.withValues(alpha: 0.9)),
        );
        _box(canvas, 85, 116, 14, 16, 0, _amber);
        _box(canvas, 70, 130, 44, 10, 3, _yellow);
        _box(canvas, 64, 138, 56, 12, 4, const Color(0xFF1B3C6E));
      },
    );
    canvas.restore();

    _box(canvas, 40, 158, 104, 28, 14, _orange);
    _text(canvas, passedLabel, 92, 177, size: 14, color: _white, maxWidth: 92);
  }

  /// A band of light crossing the cup.
  void _paintShine(Canvas canvas, double t, Path cup) {
    final x = _keyframes(_phase(t, 2.6)!, const [
      (0, -70),
      (0.4, -70),
      (0.75, 90),
      (1, 90),
    ]);
    const band = Rect.fromLTWH(60, 44, 22, 80);
    canvas
      ..save()
      ..clipPath(cup)
      ..translate(60 + x, 44)
      ..skew(math.tan(-20 * math.pi / 180), 0)
      ..translate(-60, -44)
      ..drawRect(
        band,
        Paint()
          ..shader = ui.Gradient.linear(
            band.centerLeft,
            band.centerRight,
            [
              _white.withValues(alpha: 0),
              _white.withValues(alpha: 0.85),
              _white.withValues(alpha: 0),
            ],
            const [0, 0.5, 1],
          ),
      )
      ..restore();
  }

  void _paintSparkles(Canvas canvas, double t) {
    for (final (data, delay, color) in const [
      ('M30 40 l3 8 8 3 -8 3 -3 8 -3 -8 -8 -3 8 -3 z', 0.0, _yellow),
      (
        'M158 28 l2.5 6.5 6.5 2.5 -6.5 2.5 -2.5 6.5 -2.5 -6.5 -6.5 -2.5 '
            '6.5 -2.5 z',
        0.5,
        _yellow,
      ),
      ('M160 128 l2 5 5 2 -5 2 -2 5 -2 -5 -5 -2 5 -2 z', 1.0, _yellow),
      ('M470 120 l3 8 8 3 -8 3 -3 8 -3 -8 -8 -3 8 -3 z', 0.25, _orange),
    ]) {
      final p = _phase(t, 1.6, delay);
      final scale = p == null
          ? 1.0
          : _keyframes(p, const [(0, 0.3), (0.5, 1), (1, 0.3)]);
      final opacity = p == null
          ? 1.0
          : _keyframes(p, const [(0, 0.2), (0.5, 1), (1, 0.2)]);
      final star = _path(data);
      _around(
        canvas,
        star.getBounds().center,
        scale: scale,
        draw: () =>
            canvas.drawPath(star, _fill(color.withValues(alpha: opacity))),
      );
    }
  }

  void _paintExamSheet(Canvas canvas, double t) {
    _around(
      canvas,
      const Offset(256, 150),
      degrees: -6,
      draw: () {
        final sheet = RRect.fromRectAndRadius(
          const Rect.fromLTWH(186, 70, 140, 170),
          const Radius.circular(14),
        );
        _shadow(canvas, Path()..addRRect(sheet));
        canvas
          ..drawRRect(sheet, _fill(_white))
          ..drawRRect(sheet, _stroke(_sky, 3));
        _box(canvas, 226, 60, 60, 22, 8, const Color(0xFF94A3B8));

        // Three answers, ticked one after another.
        for (final (i, lineWidth) in const [70.0, 56.0, 64.0].indexed) {
          final y = 104.0 + 38 * i;
          _box(canvas, 204, y, 24, 24, 6, const Color(0xFFDCFCE7));
          _box(canvas, 238, y + 6, lineWidth, 10, 5, _grey);
          final p = _phase(t, 4, 0.35 * i);
          final drawn = p == null
              ? 0.0
              : 26 -
                    _keyframes(p, const [
                      (0, 26),
                      (0.08, 26),
                      (0.22, 0),
                      (0.88, 0),
                      (1, 26),
                    ], Curves.easeOut);
          if (drawn <= 0) continue;
          final tick = _path('M209 116 l5 5 10-11').shift(Offset(0, 38.0 * i));
          for (final metric in tick.computeMetrics()) {
            canvas.drawPath(
              metric.extractPath(0, math.min(drawn, metric.length)),
              _stroke(_green, 4),
            );
          }
        }

        final p = _phase(t, 4)!;
        final opacity = _keyframes(p, const [
          (0, 0),
          (0.3, 0),
          (0.38, 1),
          (0.44, 1),
          (0.88, 1),
          (1, 0),
        ], Curves.easeOut);
        if (opacity <= 0) return;
        final scale = _keyframes(p, const [
          (0, 0.4),
          (0.3, 0.4),
          (0.38, 1.2),
          (0.44, 1),
          (1, 1),
        ], Curves.easeOut);
        _around(
          canvas,
          const Offset(283, 222),
          scale: scale,
          draw: () => _text(
            canvas,
            '20/20',
            306,
            228,
            size: 18,
            color: _blue.withValues(alpha: opacity),
            alignEnd: true,
          ),
        );
      },
    );

    // Graduation cap.
    _around(
      canvas,
      const Offset(330, 78),
      degrees: 14,
      draw: () {
        final top = _path('M330 46 L382 70 L330 94 L278 70 Z');
        final band = _path('M300 82 V102 Q330 118 360 102 V82 L330 96 Z');
        _shadow(
          canvas,
          Path()
            ..addPath(top, Offset.zero)
            ..addPath(band, Offset.zero),
        );
        canvas
          ..drawPath(top, _fill(_road))
          ..drawPath(band, _fill(const Color(0xFF1E293B)));
        _around(
          canvas,
          const Offset(372, 75),
          degrees: -12 + 24 * _alternate(t, 1.8),
          draw: () => canvas
            ..drawLine(
              const Offset(372, 75),
              const Offset(372, 104),
              _stroke(_orange, 4),
            )
            ..drawCircle(const Offset(372, 108), 6, _fill(_orange)),
        );
      },
    );
  }

  void _paintCar(Canvas canvas, double t) {
    canvas
      ..drawOval(
        Rect.fromCenter(center: const Offset(256, 492), width: 236, height: 24),
        _fill(const Color(0xFF000000).withValues(alpha: 0.35)),
      )
      ..save()
      ..translate(0, -4 * _alternate(t, 0.6));

    const tyre = Color(0xFF111827);
    _box(canvas, 160, 440, 40, 54, 9, tyre);
    _box(canvas, 312, 440, 40, 54, 9, tyre);

    final mirror = _fill(const Color(0xFFEA580C));
    canvas
      ..drawPath(
        _path('M168 372 h-22 a6 6 0 0 0 -6 6 v8 a6 6 0 0 0 6 6 h24 z'),
        mirror,
      )
      ..drawPath(
        _path('M344 372 h22 a6 6 0 0 1 6 6 v8 a6 6 0 0 1 -6 6 h-24 z'),
        mirror,
      );

    Paint paintwork(Path shape) {
      final bounds = shape.getBounds();
      return Paint()
        ..shader = ui.Gradient.linear(
          bounds.topCenter,
          bounds.bottomCenter,
          const [Color(0xFFFB923C), Color(0xFFEA580C)],
        );
    }

    final roof = _path(
      'M182 392 L198 336 Q202 322 218 322 H294 Q310 322 314 336 L330 392 Z',
    );
    final body = _path(
      'M152 404 Q152 384 172 384 H340 Q360 384 360 404 V448 Q360 462 346 462 '
      'H166 Q152 462 152 448 Z',
    );
    canvas
      ..drawPath(roof, paintwork(roof))
      ..drawPath(
        _path(
          'M196 388 L208 344 Q211 334 222 334 H290 Q301 334 304 344 '
          'L316 388 Z',
        ),
        _fill(const Color(0xFF1E3A5F)),
      )
      ..drawPath(
        _path('M214 386 L232 338 H252 L234 386 Z'),
        _fill(_white.withValues(alpha: 0.25)),
      )
      ..drawPath(body, paintwork(body))
      ..drawLine(
        const Offset(166, 400),
        const Offset(346, 400),
        _stroke(_carDark, 3),
      );

    // Brake lights.
    final glow = _keyframes(_phase(t, 2.4)!, const [
      (0, 1),
      (0.7, 1),
      (0.8, 0.45),
      (0.9, 0.45),
      (1, 1),
    ]);
    final lamp = _fill(_red.withValues(alpha: glow));
    canvas
      ..drawPath(_path('M160 408 H210 V428 H166 Q160 428 160 422 Z'), lamp)
      ..drawPath(_path('M352 408 H302 V428 H346 Q352 428 352 422 Z'), lamp);
    final lens = const Color(0xFFFCA5A5).withValues(alpha: glow);
    _box(canvas, 166, 412, 20, 8, 3, lens);
    _box(canvas, 326, 412, 20, 8, 3, lens);

    // The learner's plate.
    _box(canvas, 222, 410, 68, 28, 5, _white);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(222, 410, 68, 28),
        const Radius.circular(5),
      ),
      _stroke(_carDark, 2),
    );
    _text(
      canvas,
      'L',
      256,
      432,
      size: 22,
      color: _red,
      weight: FontWeight.w900,
    );
    _box(canvas, 152, 446, 208, 20, 8, const Color(0xFF1F2937));
    _box(canvas, 240, 452, 32, 6, 3, const Color(0xFF475569));
    _box(canvas, 320, 462, 16, 8, 3, const Color(0xFF94A3B8));
    canvas.restore();
  }

  @override
  bool shouldRepaint(HeroPainter old) =>
      old.passedLabel != passedLabel || old.fontFamily != fontFamily;
}

/// Turns SVG path data into a Flutter [Path].
class _PathBuilder extends PathProxy {
  final Path path = Path();

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void close() => path.close();
}
