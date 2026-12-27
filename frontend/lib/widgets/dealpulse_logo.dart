import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Bespoke Linear / Revolut Fintech Glass emblem for DealPulse JO.
/// Uses pure vector Skia geometry so it stays razor-sharp at every size.
class DealPulseLogo extends StatelessWidget {
  final double size;
  final double borderRadius;
  final bool showBackground;

  const DealPulseLogo({
    super.key,
    this.size = 34,
    this.borderRadius = 10,
    this.showBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: DealPulseLogoPainter(
          borderRadiusRatio: borderRadius / size,
          showBackground: showBackground,
        ),
      ),
    );
  }
}

class DealPulseLogoPainter extends CustomPainter {
  /// Corner radius as a fraction of width (0.0 = square/full-bleed for maskable icons,
  /// ~0.26 = modern iOS/Android squircle tile).
  final double borderRadiusRatio;
  final bool showBackground;
  final bool monochrome;

  const DealPulseLogoPainter({
    this.borderRadiusRatio = 0.26,
    this.showBackground = true,
    this.monochrome = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final scale = s / 108.0;

    canvas.save();
    canvas.scale(scale, scale);

    final rect = const Rect.fromLTWH(0, 0, 108, 108);
    final radius = 108.0 * borderRadiusRatio;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    if (showBackground) {
      canvas.save();
      if (radius > 0) {
        canvas.clipRRect(rrect);
      }

      // 1. Deep Obsidian base gradient
      final bgPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF101726),
            Color(0xFF070A12),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, bgPaint);

      // 2. Ambient top-left emerald glow
      final emeraldGlow = Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.72, -0.78),
          radius: 1.15,
          colors: [
            Color(0x5210B981),
            Color(0x1610B981),
            Color(0x0010B981),
          ],
          stops: [0.0, 0.45, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, emeraldGlow);

      // 3. Ambient bottom-right cyan glow
      final cyanGlow = Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.78, 0.80),
          radius: 1.05,
          colors: [
            Color(0x3D38BDF8),
            Color(0x0038BDF8),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, cyanGlow);

      // 4. Subtle fintech precision radar ring
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0x14FFFFFF);
      canvas.drawCircle(const Offset(54, 54), 39.5, ringPaint);

      // 5. Glassy top-edge diagonal sheen
      final sheenPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x18FFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: [0.0, 0.48],
        ).createShader(rect);
      canvas.drawRect(rect, sheenPaint);

      canvas.restore();

      // 6. Specular 1px glass rim
      if (radius > 0) {
        final rimRect = rrect.deflate(0.9);
        final rimPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0x4AFFFFFF),
              Color(0x1AFFFFFF),
              Color(0x2810B981),
            ],
          ).createShader(rect);
        canvas.drawRRect(rimRect, rimPaint);
      }
    }

    // === FOREGROUND EMBLEM (fits cleanly inside 23..85 adaptive safe zone) ===

    // 1. Sleek Geometric "D" Price-Shield Frame (clean upper-right opening for the live pulse)
    final dUpperPath = Path()
      ..moveTo(32, 44.5)
      ..lineTo(32, 31.5)
      ..quadraticBezierTo(32, 27, 36.5, 27)
      ..lineTo(52.5, 27)
      ..cubicTo(62.5, 27, 69.5, 30.2, 73.2, 35.8);

    final dLowerPath = Path()
      ..moveTo(76.4, 61.5)
      ..cubicTo(74.2, 72.5, 65.5, 81, 52.5, 81)
      ..lineTo(36.5, 81)
      ..quadraticBezierTo(32, 81, 32, 76.5)
      ..lineTo(32, 64);

    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = monochrome
          ? null
          : const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFD5DFEE),
              ],
            ).createShader(const Rect.fromLTWH(26, 24, 56, 60))
      ..color = Colors.white;

    canvas.drawPath(dUpperPath, framePaint);
    canvas.drawPath(dLowerPath, framePaint);

    // 2. Electric Live Pulse Wave slicing across the center and rising out the opening
    final pulsePath = Path()
      ..moveTo(24.0, 55.0)
      ..lineTo(37.8, 55.0)
      ..lineTo(44.8, 41.5)
      ..lineTo(52.8, 66.0)
      ..lineTo(61.5, 48.0)
      ..lineTo(69.2, 53.5)
      ..lineTo(79.5, 43.2);

    if (!monochrome) {
      // Soft emerald bloom behind pulse
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0x8810B981)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5);
      canvas.drawPath(pulsePath, glowPaint);
    }

    final pulsePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = monochrome
          ? null
          : const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF34D399),
                Color(0xFF10B981),
                Color(0xFF38BDF8),
              ],
            ).createShader(const Rect.fromLTWH(22, 38, 62, 32))
      ..color = Colors.white;

    canvas.drawPath(pulsePath, pulsePaint);

    // 3. Luminous Live Pulse Beacon Dot at the tip
    const tip = Offset(80.5, 42.2);
    if (!monochrome) {
      canvas.drawCircle(
        tip,
        8.5,
        Paint()
          ..color = const Color(0x5534D399)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawCircle(
      tip,
      4.8,
      Paint()..color = monochrome ? Colors.white : const Color(0xFF6EE7B7),
    );
    if (!monochrome) {
      canvas.drawCircle(
        tip,
        2.2,
        Paint()..color = Colors.white,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant DealPulseLogoPainter oldDelegate) {
    return oldDelegate.borderRadiusRatio != borderRadiusRatio ||
        oldDelegate.showBackground != showBackground ||
        oldDelegate.monochrome != monochrome;
  }
}
