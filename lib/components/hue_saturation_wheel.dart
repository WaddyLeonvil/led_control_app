import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A round color picker: the angle picks the hue and the distance from the
/// center picks the saturation (white in the middle, full color at the rim).
class HueSaturationWheel extends StatelessWidget {
  const HueSaturationWheel({
    super.key,
    required this.hue,
    required this.saturation,
    required this.onChanged,
    this.onChangeEnd,
    this.maxDiameter = 300,
  });

  /// 0-360 degrees.
  final double hue;

  /// 0-1.
  final double saturation;

  /// Called with (hue, saturation) while the user touches or drags.
  final void Function(double hue, double saturation)? onChanged;
  final VoidCallback? onChangeEnd;
  final double maxDiameter;

  static const double _thumbSize = 28;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final diameter = math.min(constraints.maxWidth, maxDiameter);
        final radius = diameter / 2;
        final thumbColor = HSVColor.fromAHSV(1, hue, saturation, 1).toColor();
        final angle = hue * math.pi / 180;
        final thumbOffset = Offset(
          radius + math.cos(angle) * saturation * radius - _thumbSize / 2,
          radius + math.sin(angle) * saturation * radius - _thumbSize / 2,
        );

        void handle(Offset position) {
          final callback = onChanged;
          if (callback == null) return;
          final dx = position.dx - radius;
          final dy = position.dy - radius;
          // Screen y points down, so atan2 runs clockwise from 3 o'clock,
          // the same direction the SweepGradient paints.
          var degrees = math.atan2(dy, dx) * 180 / math.pi;
          if (degrees < 0) degrees += 360;
          final distance = math.sqrt(dx * dx + dy * dy);
          callback(degrees, (distance / radius).clamp(0.0, 1.0));
        }

        return Center(
          child: Opacity(
            opacity: onChanged == null ? 0.5 : 1,
            child: RawGestureDetector(
              gestures: {
                _ImmediatePanGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                        _ImmediatePanGestureRecognizer>(
                  _ImmediatePanGestureRecognizer.new,
                  (recognizer) {
                    recognizer
                      ..dragStartBehavior = DragStartBehavior.down
                      ..onDown = ((details) => handle(details.localPosition))
                      ..onStart = ((details) => handle(details.localPosition))
                      ..onUpdate = ((details) => handle(details.localPosition))
                      ..onEnd = ((_) => onChangeEnd?.call())
                      ..onCancel = (() => onChangeEnd?.call());
                  },
                ),
              },
              child: SizedBox.square(
                dimension: diameter,
                child: Stack(
                  children: [
                    const Positioned.fill(child: _WheelDisc()),
                    Positioned(
                      left: thumbOffset.dx,
                      top: thumbOffset.dy,
                      child: Container(
                        width: _thumbSize,
                        height: _thumbSize,
                        decoration: BoxDecoration(
                          color: thumbColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Color(0x55000000), blurRadius: 4),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The disc itself: a hue sweep with a white-to-clear radial fade on top.
/// Fading white over the full hue linearly by radius gives exactly the HSV
/// color at that saturation.
class _WheelDisc extends StatelessWidget {
  const _WheelDisc();

  static const _hues = [
    Color(0xFFFF0000),
    Color(0xFFFFFF00),
    Color(0xFF00FF00),
    Color(0xFF00FFFF),
    Color(0xFF0000FF),
    Color(0xFFFF00FF),
    Color(0xFFFF0000),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(colors: _hues),
      ),
      foregroundDecoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [Colors.white, Color(0x00FFFFFF)],
        ),
      ),
    );
  }
}

/// Claims the touch as soon as it lands, so dragging on the wheel never
/// scrolls the page instead.
class _ImmediatePanGestureRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
