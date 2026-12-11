import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umuhanda_academy/features/landing/hero_illustration.dart';

import '../support/pump_app.dart';

const _english = {'locale': 'en'};

void main() {
  test('every moment of the animation can be drawn', () {
    final time = ValueNotifier<double>(0);
    addTearDown(time.dispose);
    final painter = HeroPainter(time: time, passedLabel: 'Réussi !');

    for (var step = 0; step <= 1300; step++) {
      time.value = step / 50;
      final recorder = ui.PictureRecorder();
      painter.paint(Canvas(recorder), const Size(320, 320));
      recorder.endRecording().dispose();
    }
  });

  test('any shape of space can be drawn into', () {
    final time = ValueNotifier<double>(HeroIllustration.stillTime);
    addTearDown(time.dispose);
    final painter = HeroPainter(time: time, passedLabel: 'Watsinze!');

    for (final size in const [Size(400, 140), Size(140, 400), Size(1, 1)]) {
      final recorder = ui.PictureRecorder();
      painter.paint(Canvas(recorder), size);
      recorder.endRecording().dispose();
    }
  });

  testWidgets('sits between the headline and the two choices', (tester) async {
    await pumpApp(tester, saved: _english);

    final picture = tester.getRect(
      find
          .descendant(
            of: find.byType(HeroIllustration),
            matching: find.byType(CustomPaint),
          )
          .first,
    );
    expect(
      picture.top,
      greaterThan(tester.getBottomLeft(find.textContaining('20 questions')).dy),
    );
    expect(
      picture.bottom,
      lessThan(tester.getTopLeft(find.byKey(const Key('landingLearn'))).dy),
    );
    expect(picture.width, lessThanOrEqualTo(420));
    expect(picture.height, greaterThanOrEqualTo(96));
  });

  testWidgets('stands still when the phone asks for less motion', (
    tester,
  ) async {
    await pumpApp(tester, saved: _english);

    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('moves, and stops drawing once the visitor goes on', (tester) async {
    await pumpApp(tester, saved: _english, animations: true);
    expect(find.byType(HeroIllustration), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isTrue);

    await tester.tap(landingBrowse);
    await pumpFrames(tester);
    await tester.tap(tab('Account'));
    await pumpFrames(tester);
    expect(find.byType(HeroIllustration), findsNothing);

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });
}
