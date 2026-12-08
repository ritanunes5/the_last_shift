import 'dart:ui';
import 'package:flame/components.dart';

class LightingOverlay extends Component {
  LightingOverlay({
    required this.roomSize,
    required this.guardPosition,
    this.emergencyLightPositions,
  }) : super(priority: 19000);

  final Vector2 Function() roomSize;
  final Vector2? Function() guardPosition;
  final List<Offset> Function()? emergencyLightPositions;

  bool emergencyLightsOn = true;
  bool flashlightOn = false;

  static const double flashlightRadius = 0.67;
  static const double emergencyLightRadius = 0.62;

  static const List<Offset> defaultEmergencyLights = [
    Offset(0.20, 0.40),
    Offset(0.50, 0.45),
    Offset(0.80, 0.40),
  ];

  void setEmergencyLights(bool enabled) {
    emergencyLightsOn = enabled;
  }

  void setFlashlight(bool enabled) {
    flashlightOn = enabled;
  }

  void toggleFlashlight() {
    flashlightOn = !flashlightOn;
  }

  void reset() {
    emergencyLightsOn = true;
    flashlightOn = false;
  }

  @override
  void render(Canvas canvas) {
    final dimensions = roomSize();

    if (dimensions.x <= 0 || dimensions.y <= 0) {
      return;
    }

    final bounds = Rect.fromLTWH(
      0,
      0,
      dimensions.x,
      dimensions.y,
    );

    final darkness = emergencyLightsOn
        ? const Color(0x80000000)
        : const Color(0xB0000000);

    final position = guardPosition();

    final hasFlashlight =
        flashlightOn && position != null;

    final lightCenter = position != null
        ? Offset(position.x, position.y)
        : Offset.zero;

    final radius =
        dimensions.y * flashlightRadius;

    canvas.saveLayer(bounds, Paint());

    if (hasFlashlight) {
      final shadowPaint = Paint()
        ..shader = Gradient.radial(
          lightCenter,
          radius,
          [
            const Color(0x00000000),
            const Color(0x00000000),
            const Color(0x18000000),
            const Color(0x80000000),
            darkness,
          ],
          [
            0.0,
            0.28,
            0.55,
            0.82,
            1.0,
          ],
        );

      canvas.drawRect(bounds, shadowPaint);
    } else {
      canvas.drawRect(
        bounds,
        Paint()..color = darkness,
      );
    }

    if (emergencyLightsOn) {
      final lights = emergencyLightPositions?.call()
          ?? defaultEmergencyLights;

      for (final light in lights) {
        final center = Offset(
          dimensions.x * light.dx,
          dimensions.y * light.dy,
        );

        final emergencyRadius =
            dimensions.y * emergencyLightRadius;

        final emergencyPaint = Paint()
          ..blendMode = BlendMode.dstOut
          ..shader = Gradient.radial(
            center,
            emergencyRadius,
            [
              const Color(0x88000000),
              const Color(0x70000000),
              const Color(0x35000000),
              const Color(0x00000000),
            ],
            [
              0.0,
              0.25,
              0.60,
              1.0,
            ],
          );

        canvas.drawRect(
          bounds,
          emergencyPaint,
        );
      }
    }

    canvas.restore();

    if (hasFlashlight) {
      final glowPaint = Paint()
        ..blendMode = BlendMode.screen
        ..shader = Gradient.radial(
          lightCenter,
          radius * 0.85,
          [
            const Color(0x30FFE6BA),
            const Color(0x20FFE6BA),
            const Color(0x0AFFE6BA),
            const Color(0x00FFE6BA),
          ],
          [
            0.0,
            0.30,
            0.65,
            1.0,
          ],
        );

      canvas.drawRect(
        bounds,
        glowPaint,
      );
    }
  }
}
