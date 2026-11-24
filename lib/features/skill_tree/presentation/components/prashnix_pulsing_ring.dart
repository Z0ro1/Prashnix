import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/prashnix_colors.dart';

class PrashnixPulsingRing extends StatelessWidget {
  final double size;
  final Widget child;
  final Color? pulseColor;
  final int totalLessons;
  final int completedLessons;
  final double? progress;
  final Color? progressColor;
  final Color? trackColor;
  final double strokeWidth;

  const PrashnixPulsingRing({
    super.key,
    required this.size,
    required this.child,
    this.pulseColor,
    this.totalLessons = 4,
    this.completedLessons = 0,
    this.progress,
    this.progressColor,
    this.trackColor,
    this.strokeWidth = 7.0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final arcProgressColor = progressColor ?? PrashnixColors.yellow;
    final arcTrackColor = trackColor ??
        (isDark ? const Color(0xFF283B46) : const Color(0xFFE2E8F0));

    final safeTotalLessons = math.max(1, totalLessons);
    final targetCompleted = progress != null && completedLessons == 0
        ? (progress! * safeTotalLessons).clamp(0.0, safeTotalLessons.toDouble())
        : completedLessons.clamp(0, safeTotalLessons).toDouble();

    final outerDimension = size + 16.0;

    return SizedBox(
      width: outerDimension,
      height: outerDimension,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Segmented Circular Progress Ring
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: targetCompleted),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOut,
            builder: (context, animatedCompleted, _) {
              return CustomPaint(
                size: Size(size, size),
                painter: _SegmentedProgressRingPainter(
                  totalLessons: safeTotalLessons,
                  completedLessons: animatedCompleted,
                  trackColor: arcTrackColor,
                  progressColor: arcProgressColor,
                  strokeWidth: strokeWidth,
                ),
              );
            },
          ),
          // The Center Node Button
          child,
        ],
      ),
    );
  }
}

class _SegmentedProgressRingPainter extends CustomPainter {
  final int totalLessons;
  final double completedLessons;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  const _SegmentedProgressRingPainter({
    required this.totalLessons,
    required this.completedLessons,
    required this.trackColor,
    required this.progressColor,
    this.strokeWidth = 7.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (totalLessons <= 1) {
      canvas.drawCircle(center, radius, trackPaint);

      if (completedLessons > 0.0) {
        final sweep = 2 * math.pi * completedLessons.clamp(0.0, 1.0);
        canvas.drawArc(
          rect,
          -math.pi / 2,
          sweep,
          false,
          progressPaint,
        );
      }
      return;
    }

    final slotAngle = (2 * math.pi) / totalLessons;
    const desiredVisibleGap = 9.0;
    final desiredGapAngle = (desiredVisibleGap + strokeWidth) / radius;

    final gapAngle = desiredGapAngle.clamp(0.12, slotAngle * 0.40);
    final segmentSweep = slotAngle - gapAngle;
    final baseStartAngle = -math.pi / 2 + (gapAngle / 2);

    for (int i = 0; i < totalLessons; i++) {
      final startAngle = baseStartAngle + (i * slotAngle);

      canvas.drawArc(
        rect,
        startAngle,
        segmentSweep,
        false,
        trackPaint,
      );

      if (completedLessons > i) {
        final fillRatio = (completedLessons - i).clamp(0.0, 1.0);
        if (fillRatio > 0.001) {
          final progressSweep = segmentSweep * fillRatio;
          canvas.drawArc(
            rect,
            startAngle,
            progressSweep,
            false,
            progressPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SegmentedProgressRingPainter oldDelegate) {
    return oldDelegate.totalLessons != totalLessons ||
        oldDelegate.completedLessons != completedLessons ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
