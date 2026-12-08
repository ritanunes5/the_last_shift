import 'dart:math' as math;
import 'package:flutter/material.dart';

class MenuAtmosphere extends StatefulWidget {
  const MenuAtmosphere({super.key});

  @override
  State<MenuAtmosphere> createState() =>
      _MenuAtmosphereState();
}

class _MenuAtmosphereState extends State<MenuAtmosphere>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _AtmospherePainter(_controller),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _AtmospherePainter extends CustomPainter {
  _AtmospherePainter(this.animation)
      : super(repaint: animation);

  final Animation<double> animation;

  static const double imageWidth = 1672;
  static const double imageHeight = 941;

  static const List<Offset> _chicaEyes = [
    Offset(0.449, 0.369),
    Offset(0.479, 0.355),
  ];

  static const List<Offset> _bonnieEyes = [
    Offset(0.570, 0.344),
    Offset(0.599, 0.323),
  ];

  static const List<Offset> _freddyEyes = [
    Offset(0.715, 0.330),
    Offset(0.758, 0.319),
  ];

  static const List<Offset> _foxyEyes = [
    Offset(0.925, 0.319),
  ];

  double _pulse(
      double time,
      double cycles,
      double phase,
      ) {
    return (
        math.sin(
          time * math.pi * 2 * cycles + phase,
        ) + 1
    ) / 2;
  }

  double _imageScale(Size size) {
    return math.max(
      size.width / imageWidth,
      size.height / imageHeight,
    );
  }

  Offset _imagePosition(
      Offset normalized,
      Size size,
      ) {
    final scale = _imageScale(size);

    final scaledWidth = imageWidth * scale;
    final scaledHeight = imageHeight * scale;

    final offsetX = size.width - scaledWidth;
    final offsetY = (size.height - scaledHeight) / 2;

    return Offset(
      offsetX + normalized.dx * scaledWidth,
      offsetY + normalized.dy * scaledHeight,
    );
  }

  void _drawGlow(
      Canvas canvas,
      Offset center,
      double radius,
      Color color,
      double intensity,
      ) {
    final rect = Rect.fromCircle(
      center: center,
      radius: radius,
    );

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(
            alpha: intensity.clamp(0.0, 1.0).toDouble(),
          ),
          color.withValues(
            alpha: intensity * 0.35,
          ),
          color.withValues(alpha: 0),
        ],
        stops: const [
          0.0,
          0.35,
          1.0,
        ],
      ).createShader(rect);

    canvas.drawCircle(
      center,
      radius,
      paint,
    );
  }

  void _drawEyes(
      Canvas canvas,
      Size size,
      List<Offset> eyes,
      double intensity,
      Color color,
      ) {
    final radius = 30 * _imageScale(size);

    for (final eye in eyes) {
      final center = _imagePosition(
        eye,
        size,
      );

      _drawGlow(
        canvas,
        center,
        radius,
        color,
        intensity,
      );

      _drawGlow(
        canvas,
        center,
        radius * 0.30,
        const Color(0xFFFFE6A3),
        intensity * 0.75,
      );
    }
  }

  void _drawStageLights(
      Canvas canvas,
      Size size,
      double time,
      ) {
    const lights = [
      Offset(0.557, 0.15),
      Offset(0.756, 0.14),
      Offset(0.876, 0.15),
    ];

    for (var i = 0; i < lights.length; i++) {
      final pulse = _pulse(
        time,
        2.0 + i,
        i * 1.7,
      );

      final intensity = 0.015 + pulse * 0.055;

      _drawGlow(
        canvas,
        _imagePosition(lights[i], size),
        size.height * 0.30,
        const Color(0xFFFFB74D),
        intensity,
      );
    }

    final shadowIntensity =
        0.025 + _pulse(time, 3, 0.8) * 0.035;

    final shadow = Paint()
      ..color = Colors.black.withValues(
        alpha: shadowIntensity,
      );

    canvas.drawRect(
      Offset.zero & size,
      shadow,
    );
  }

  void _drawAnimatronicEyes(
      Canvas canvas,
      Size size,
      double time,
      ) {
    _drawEyes(
      canvas,
      size,
      _freddyEyes,
      0.08 + _pulse(time, 3, 0.0) * 0.40,
      const Color(0xFFFFB74D),
    );

    _drawEyes(
      canvas,
      size,
      _bonnieEyes,
      0.06 + _pulse(time, 2, 1.5) * 0.22,
      const Color(0xFFFFD180),
    );

    _drawEyes(
      canvas,
      size,
      _chicaEyes,
      0.06 + _pulse(time, 4, 3.2) * 0.20,
      const Color(0xFFFFC56D),
    );

    _drawEyes(
      canvas,
      size,
      _foxyEyes,
      0.07 + _pulse(time, 5, 2.4) * 0.25,
      const Color(0xFFFF9E5E),
    );
  }


  void _drawVhsInterference(
      Canvas canvas,
      Size size,
      double time,
      ) {
    const moments = [
      0.18,
      0.49,
      0.81,
    ];

    for (var i = 0; i < moments.length; i++) {
      final distance =
      (time - moments[i]).abs();

      if (distance >= 0.035) continue;

      final strength =
          1.0 - distance / 0.035;

      final envelope =
          strength * strength;

      final movement =
          (time - moments[i]) / 0.035;

      final y = size.height *
          (0.25 + i * 0.24 + movement * 0.06);

      final darkPaint = Paint()
        ..color = Colors.black.withValues(
          alpha: envelope * 0.22,
        );

      canvas.drawRect(
        Rect.fromLTWH(
          0,
          y,
          size.width,
          14,
        ),
        darkPaint,
      );

      final redPaint = Paint()
        ..color = const Color(0xFFFF365A)
            .withValues(
          alpha: envelope * 0.30,
        );

      final cyanPaint = Paint()
        ..color = const Color(0xFF53C8C8)
            .withValues(
          alpha: envelope * 0.24,
        );

      final whitePaint = Paint()
        ..color = Colors.white.withValues(
          alpha: envelope * 0.12,
        );

      canvas.drawRect(
        Rect.fromLTWH(
          size.width * 0.18,
          y,
          size.width * 0.82,
          2,
        ),
        redPaint,
      );

      canvas.drawRect(
        Rect.fromLTWH(
          size.width * 0.32,
          y + 4,
          size.width * 0.68,
          2,
        ),
        cyanPaint,
      );

      canvas.drawRect(
        Rect.fromLTWH(
          size.width * 0.08,
          y + 9,
          size.width * 0.60,
          1,
        ),
        whitePaint,
      );

      for (var j = 0; j < 8; j++) {
        final x = size.width *
            (0.08 + j * 0.11);

        final width = size.width *
            (0.02 + (j % 3) * 0.015);

        canvas.drawRect(
          Rect.fromLTWH(
            x,
            y + (j % 4) * 3,
            width,
            1.5,
          ),
          j.isEven ? redPaint : cyanPaint,
        );
      }
    }
  }


  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final time = animation.value;

    canvas.save();

    canvas.clipRect(
      Offset.zero & size,
    );

    _drawStageLights(
      canvas,
      size,
      time,
    );

    _drawAnimatronicEyes(
      canvas,
      size,
      time,
    );

    _drawVhsInterference(
      canvas,
      size,
      time,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(
      covariant _AtmospherePainter oldDelegate,
      ) {
    return oldDelegate.animation != animation;
  }
}
