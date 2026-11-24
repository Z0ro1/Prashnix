import 'package:flutter/material.dart';

/// Clean, high-performance vector XP Lightning Bolt icon matching the exact reference icon.
/// Built with native CustomPainter for instant 0-IO GPU rendering and crisp sub-pixel antialiasing.
class XpLightningIcon extends StatelessWidget {
  final double size;
  final bool hasShadow;

  const XpLightningIcon({
    super.key,
    this.size = 20,
    this.hasShadow = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size(size, size),
        painter: _XpLightningPainter(hasShadow: hasShadow),
      ),
    );
  }
}

class _XpLightningPainter extends CustomPainter {
  final bool hasShadow;

  const _XpLightningPainter({this.hasShadow = false});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final sx = w / 315.0;
    final sy = h / 322.0;

    final path = Path()
      ..moveTo(147.0 * sx, 12.0 * sy)
      ..lineTo(236.0 * sx, 12.0 * sy)
      ..quadraticBezierTo(243.0 * sx, 12.0 * sy, 242.0 * sx, 19.0 * sy)
      ..lineTo(181.0 * sx, 144.5 * sy)
      ..lineTo(237.0 * sx, 145.0 * sy)
      ..quadraticBezierTo(245.0 * sx, 145.0 * sy, 243.0 * sx, 154.0 * sy)
      ..lineTo(117.0 * sx, 310.0 * sy)
      ..quadraticBezierTo(114.0 * sx, 314.0 * sy, 114.0 * sx, 310.0 * sy)
      ..lineTo(152.0 * sx, 185.0 * sy)
      ..lineTo(98.0 * sx, 184.5 * sy)
      ..quadraticBezierTo(90.0 * sx, 184.5 * sy, 92.0 * sx, 175.0 * sy)
      ..lineTo(140.0 * sx, 19.0 * sy)
      ..quadraticBezierTo(140.0 * sx, 12.0 * sy, 147.0 * sx, 12.0 * sy)
      ..close();

    final fillPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _XpLightningPainter oldDelegate) =>
      oldDelegate.hasShadow != hasShadow;
}
