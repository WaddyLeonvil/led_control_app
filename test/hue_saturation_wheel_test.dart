import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:led_control_app/components/hue_saturation_wheel.dart';

void main() {
  testWidgets('touch position maps to hue and saturation', (tester) async {
    double? hue;
    double? saturation;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 200,
          child: HueSaturationWheel(
            hue: 0,
            saturation: 0,
            maxDiameter: 200,
            onChanged: (h, s) {
              hue = h;
              saturation = s;
            },
          ),
        ),
      ),
    ));

    final wheel = tester.getRect(find.byType(SizedBox).last);
    final center = wheel.center;

    // Right edge: hue 0 (red), full saturation.
    await tester.tapAt(center + const Offset(99, 0));
    expect(hue, closeTo(0, 1));
    expect(saturation, closeTo(0.99, 0.01));

    // Straight down, halfway out: hue 90 (screen y points down).
    await tester.tapAt(center + const Offset(0, 50));
    expect(hue, closeTo(90, 1));
    expect(saturation, closeTo(0.5, 0.01));

    // Left, beyond the rim: hue 180, saturation clamps to 1.
    await tester.tapAt(center + const Offset(-99, 0));
    expect(hue, closeTo(180, 1));

    // Dragging updates continuously.
    await tester.dragFrom(center, const Offset(0, -60));
    expect(hue, closeTo(270, 1));
    expect(saturation, closeTo(0.6, 0.05));
  });

  testWidgets('dragging on the wheel does not scroll the page', (tester) async {
    double? hue;
    final scroll = ScrollController();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(
          controller: scroll,
          children: [
            HueSaturationWheel(
              hue: 0,
              saturation: 0,
              maxDiameter: 200,
              onChanged: (h, s) => hue = h,
            ),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    ));

    final center = tester.getCenter(find.byType(HueSaturationWheel));
    await tester.dragFrom(center, const Offset(0, -80));
    await tester.pumpAndSettle();

    expect(scroll.offset, 0);
    expect(hue, closeTo(270, 1));
  });
}
