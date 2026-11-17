import 'package:flutter/material.dart';

/// Fundo da pizzaria desenhado em código (asset próprio).
class PizzeriaBackground extends StatelessWidget {
  final Widget child;
  const PizzeriaBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const CustomPaint(painter: _PizzeriaPainter()),
        child,
      ],
    );
  }
}

class _PizzeriaPainter extends CustomPainter {
  const _PizzeriaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wallBottom = h * 0.62;
    final tile = h * 0.035;

    // Parede
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, wallBottom),
      Paint()..color = const Color(0xFF111B2A),
    );

    // Tijolos
    final brickLine = Paint()
      ..color = const Color(0xFF1A283D)
      ..strokeWidth = 1.5;
    int row = 0;
    for (double y = 0; y < wallBottom * 0.8; y += tile) {
      canvas.drawLine(Offset(0, y), Offset(w, y), brickLine);
      final offset = row.isEven ? 0.0 : tile * 1.5;
      for (double x = offset; x < w; x += tile * 3) {
        canvas.drawLine(Offset(x, y), Offset(x, y + tile), brickLine);
      }
      row++;
    }

    // Faixa axadrezada
    final bandTop = wallBottom * 0.8;
    final dark = Paint()..color = const Color(0xFF0B1220);
    final light = Paint()..color = const Color(0xFF263447);
    int col = 0;
    for (double x = 0; x < w; x += tile) {
      for (int r = 0; r < 2; r++) {
        final top = bandTop + r * (wallBottom - bandTop) / 2;
        canvas.drawRect(
          Rect.fromLTWH(x, top, tile, (wallBottom - bandTop) / 2),
          (col + r).isEven ? dark : light,
        );
      }
      col++;
    }

    // Chão
    canvas.drawRect(
      Rect.fromLTWH(0, wallBottom, w, h - wallBottom),
      Paint()..color = const Color(0xFF1B2733),
    );
    final floorLine = Paint()
      ..color = const Color(0xFF111B26)
      ..strokeWidth = 2;
    for (double y = wallBottom; y < h; y += tile * 2) {
      canvas.drawLine(Offset(0, y), Offset(w, y), floorLine);
    }
    for (double x = 0; x < w; x += tile * 3) {
      canvas.drawLine(Offset(x, wallBottom), Offset(x, h), floorLine);
    }

    // Porta vermelha
    final doorRect = Rect.fromLTWH(w * 0.06, h * 0.14, w * 0.22, h * 0.52);
    canvas.drawRect(doorRect, Paint()..color = const Color(0xFF5A1A1A));
    canvas.drawRect(
      Rect.fromLTWH(doorRect.left + doorRect.width * 0.2,
          doorRect.top + doorRect.height * 0.1,
          doorRect.width * 0.6, doorRect.height * 0.3),
      Paint()..color = const Color(0xFF2B3A4F),
    );

    // Luzes de teto com cone de luz
    for (final fx in [0.35, 0.85]) {
      final cx = w * fx;
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, h * 0.015), width: w * 0.22, height: h * 0.012),
        Paint()..color = const Color(0xFFE8EEF5),
      );
      final cone = Path()
        ..moveTo(cx - w * 0.1, h * 0.02)
        ..lineTo(cx + w * 0.1, h * 0.02)
        ..lineTo(cx + w * 0.3, h * 0.75)
        ..lineTo(cx - w * 0.3, h * 0.75)
        ..close();
      canvas.drawPath(
        cone,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF9FB6D0).withValues(alpha: 0.22),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(cx - w * 0.3, 0, w * 0.6, h * 0.75)),
      );
    }

    // Vinheta escura
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.95,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.75)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}