import 'package:flutter/material.dart';
import '../theme/prashnix_colors.dart';

/// Connects two roadmap path nodes with a tactile, 3D beveled road and stepping stones.
class PrashnixNodeConnector extends StatelessWidget {
  final Offset startOffset;
  final Offset endOffset;
  final Color? color;
  final double strokeWidth;
  final bool isCompleted;

  const PrashnixNodeConnector({
    super.key,
    required this.startOffset,
    required this.endOffset,
    this.color,
    this.strokeWidth = 9.0,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final defaultPathColor = isDark
        ? const Color(0xFF283B46)
        : const Color(0xFFCBD5E1);
    final defaultShadowColor = isDark
        ? const Color(0xFF1B2830)
        : const Color(0xFF94A3B8);

    return CustomPaint(
      painter: _NodeConnectorPainter(
        start: startOffset,
        end: endOffset,
        pathColor: color ?? defaultPathColor,
        shadowColor: defaultShadowColor,
        strokeWidth: strokeWidth,
        isCompleted: isCompleted,
        isDark: isDark,
      ),
    );
  }
}

class _NodeConnectorPainter extends CustomPainter {
  final Offset start;
  final Offset end;
  final Color pathColor;
  final Color shadowColor;
  final double strokeWidth;
  final bool isCompleted;
  final bool isDark;

  _NodeConnectorPainter({
    required this.start,
    required this.end,
    required this.pathColor,
    required this.shadowColor,
    required this.strokeWidth,
    required this.isCompleted,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw 3D Under-Shadow Stroke
    final shadowPaint = Paint()
      ..color = shadowColor
      ..strokeWidth = strokeWidth + 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final shadowStart = Offset(start.dx, start.dy + 3.0);
    final shadowEnd = Offset(end.dx, end.dy + 3.0);
    canvas.drawLine(shadowStart, shadowEnd, shadowPaint);

    // 2. Draw Main Road Path Stroke
    final roadPaint = Paint()
      ..color = pathColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawLine(start, end, roadPaint);

    // 3. Draw 3 Playful Stepping Stone Dots along the path
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = (dx * dx + dy * dy);

    if (dist > 1600) { // dist > 40px
      const fractions = [0.28, 0.50, 0.72];
      const dotRadius = 6.0;

      final dotShadowPaint = Paint()
        ..color = isCompleted 
            ? PrashnixColors.yellowShadow 
            : (isDark ? const Color(0xFF1B2830) : const Color(0xFFCBD5E1))
        ..style = PaintingStyle.fill;

      final dotTopPaint = Paint()
        ..color = isCompleted
            ? PrashnixColors.yellow
            : (isDark ? const Color(0xFF384E5C) : const Color(0xFFF1F5F9))
        ..style = PaintingStyle.fill;

      for (final f in fractions) {
        final cx = start.dx + dx * f;
        final cy = start.dy + dy * f;

        // Shadow disc
        canvas.drawCircle(Offset(cx, cy + 2.0), dotRadius, dotShadowPaint);
        // Top disc
        canvas.drawCircle(Offset(cx, cy), dotRadius, dotTopPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NodeConnectorPainter oldDelegate) =>
      oldDelegate.start != start ||
      oldDelegate.end != end ||
      oldDelegate.pathColor != pathColor ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.isCompleted != isCompleted;
}

/// Backwards compatibility alias for PrashnixNodeConnector
class PrashnixSteppingDots extends StatelessWidget {
  final int count;
  final Offset startOffset;
  final Offset endOffset;
  final Color? color;
  final double strokeWidth;
  final bool isCompleted;

  const PrashnixSteppingDots({
    super.key,
    this.count = 3,
    required this.startOffset,
    required this.endOffset,
    this.color,
    this.strokeWidth = 9.0,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    return PrashnixNodeConnector(
      startOffset: startOffset,
      endOffset: endOffset,
      color: color,
      strokeWidth: strokeWidth,
      isCompleted: isCompleted,
    );
  }
}
