import 'package:flutter/material.dart';

/// Connects two roadmap path nodes with a sleek, rounded light grey line.
class PrashnixNodeConnector extends StatelessWidget {
  final Offset startOffset;
  final Offset endOffset;
  final Color? color;
  final double strokeWidth;

  const PrashnixNodeConnector({
    super.key,
    required this.startOffset,
    required this.endOffset,
    this.color,
    this.strokeWidth = 5.0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = isDark
        ? const Color(0xFF2D3748)
        : const Color(0xFFE2E8F0); // Sleek, modern light grey

    return CustomPaint(
      painter: _NodeConnectorPainter(
        start: startOffset,
        end: endOffset,
        color: color ?? defaultColor,
        strokeWidth: strokeWidth,
      ),
    );
  }
}

class _NodeConnectorPainter extends CustomPainter {
  final Offset start;
  final Offset end;
  final Color color;
  final double strokeWidth;

  _NodeConnectorPainter({
    required this.start,
    required this.end,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawLine(start, end, paint);
  }

  @override
  bool shouldRepaint(covariant _NodeConnectorPainter oldDelegate) =>
      oldDelegate.start != start ||
      oldDelegate.end != end ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Backwards compatibility alias for PrashnixNodeConnector
class PrashnixSteppingDots extends StatelessWidget {
  final int count;
  final Offset startOffset;
  final Offset endOffset;
  final Color? color;
  final double strokeWidth;

  const PrashnixSteppingDots({
    super.key,
    this.count = 3,
    required this.startOffset,
    required this.endOffset,
    this.color,
    this.strokeWidth = 5.0,
  });

  @override
  Widget build(BuildContext context) {
    return PrashnixNodeConnector(
      startOffset: startOffset,
      endOffset: endOffset,
      color: color,
      strokeWidth: strokeWidth,
    );
  }
}
