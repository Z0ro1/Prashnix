import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/prashnix_colors.dart';
import '../theme/prashnix_text_styles.dart';

class PrashnixFloatingTooltip extends StatelessWidget {
  final String text;
  final Color? textColor;
  final VoidCallback? onTap;

  const PrashnixFloatingTooltip({
    super.key,
    this.text = 'Start Practice',
    this.textColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final themeColor = textColor ?? PrashnixColors.green;

    final content = GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: themeColor, width: 2.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  offset: const Offset(0, 4),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: themeColor,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: PrashnixColors.yellow.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded, size: 14, color: PrashnixColors.yellowShadow),
                      SizedBox(width: 2),
                      Text(
                        '+15 XP',
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: PrashnixColors.yellowShadow,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Downward Pointer Arrow
          CustomPaint(
            size: const Size(14, 7),
            painter: _TooltipArrowPainter(color: Colors.white, borderColor: themeColor),
          ),
        ],
      ),
    );

    // Floating bobbing motion to feel alive and inviting
    return content
        .animate(onPlay: (controller) => controller.repeat(reverse: true))
        .moveY(begin: 0, end: -4, duration: 1200.ms, curve: Curves.easeInOut);
  }
}

class _TooltipArrowPainter extends CustomPainter {
  final Color color;
  final Color borderColor;

  _TooltipArrowPainter({required this.color, required this.borderColor});

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();

    canvas.drawPath(path, fillPaint);

    final borderPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);

    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _TooltipArrowPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.borderColor != borderColor;
}
