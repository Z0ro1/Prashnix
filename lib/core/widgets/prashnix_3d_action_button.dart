import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Shared tactile 3D docked action button used above the floating navigation bar.
class Prashnix3DActionButton extends StatefulWidget {
  final VoidCallback onTap;
  final String text;
  final IconData icon;

  const Prashnix3DActionButton({
    super.key,
    required this.onTap,
    required this.text,
    required this.icon,
  });

  @override
  State<Prashnix3DActionButton> createState() => _Prashnix3DActionButtonState();
}

class _Prashnix3DActionButtonState extends State<Prashnix3DActionButton> {
  bool _isPressed = false;
  static const double _bevel = 4.0;
  static const double _height = 54.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topOffset = _isPressed ? _bevel : 0.0;

    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: SizedBox(
          height: _height + _bevel,
          child: Stack(
            children: [
              // Bottom 3D shadow bevel
              Positioned(
                top: _bevel,
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.greenDarkBevel,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              // Top interactive face
              AnimatedPositioned(
                duration: const Duration(milliseconds: 60),
                top: topOffset,
                left: 0,
                right: 0,
                bottom: _bevel - topOffset,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.green,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(widget.icon, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.text,
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
