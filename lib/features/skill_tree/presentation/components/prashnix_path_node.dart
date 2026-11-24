import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/prashnix_colors.dart';
import 'prashnix_audio_service.dart';

enum PrashnixNodeType {
  completedCheck,
  completedChest,
  activeStar,
  locked,
}

class PrashnixPathNode extends StatefulWidget {
  final PrashnixNodeType type;
  final double size;
  final Color? activeColor;
  final VoidCallback? onTap;

  const PrashnixPathNode({
    super.key,
    required this.type,
    this.size = 80,
    this.activeColor,
    this.onTap,
  });

  @override
  State<PrashnixPathNode> createState() => _PrashnixPathNodeState();
}

class _PrashnixPathNodeState extends State<PrashnixPathNode> {
  bool _isPressed = false;

  Color _getTopColor(bool isDark) {
    switch (widget.type) {
      case PrashnixNodeType.completedCheck:
      case PrashnixNodeType.completedChest:
        return PrashnixColors.yellow;
      case PrashnixNodeType.activeStar:
        return widget.activeColor ?? PrashnixColors.green;
      case PrashnixNodeType.locked:
        return isDark ? const Color(0xFF2B3A44) : const Color(0xFFE5E7EB);
    }
  }

  Color _getShadowColor(bool isDark) {
    switch (widget.type) {
      case PrashnixNodeType.completedCheck:
      case PrashnixNodeType.completedChest:
        return PrashnixColors.yellowShadow;
      case PrashnixNodeType.activeStar:
        if (widget.activeColor != null) {
          final hsl = HSLColor.fromColor(widget.activeColor!);
          return hsl.withLightness((hsl.lightness - 0.16).clamp(0.0, 1.0)).toColor();
        }
        return PrashnixColors.greenDarkBevel;
      case PrashnixNodeType.locked:
        return isDark ? const Color(0xFF1E2830) : const Color(0xFFCBD5E1);
    }
  }

  Widget _buildIcon(bool isDark) {
    switch (widget.type) {
      case PrashnixNodeType.completedCheck:
        return const Icon(
          Icons.check_rounded,
          color: Colors.white,
          size: 42,
          weight: 900,
        );
      case PrashnixNodeType.completedChest:
        return const Text(
          '🎁',
          style: TextStyle(fontSize: 34),
        );
      case PrashnixNodeType.activeStar:
        return const Icon(
          Icons.star_rounded,
          color: Colors.white,
          size: 46,
        );
      case PrashnixNodeType.locked:
        return Icon(
          Icons.lock_rounded,
          color: isDark ? const Color(0xFF6E828D) : const Color(0xFF94A3B8),
          size: 34,
        );
    }
  }

  void _handleTap() {
    HapticFeedback.mediumImpact();
    if (widget.type == PrashnixNodeType.activeStar) {
      PrashnixAudioService.playStarChime();
    } else if (widget.type == PrashnixNodeType.completedChest) {
      PrashnixAudioService.playGemsReward();
    } else if (widget.type == PrashnixNodeType.locked) {
      HapticFeedback.heavyImpact();
    } else {
      PrashnixAudioService.playTap();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const double bevelDepth = 8.0;
    final double currentTopOffset = _isPressed ? bevelDepth : 0.0;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        _handleTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: SizedBox(
        width: widget.size,
        height: widget.size + bevelDepth,
        child: Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            // 3D Shadow Base (Solid Bevel)
            Positioned(
              top: bevelDepth,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: _getShadowColor(isDark),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            // Tactile Top Face
            AnimatedPositioned(
              duration: const Duration(milliseconds: 60),
              curve: Curves.easeOut,
              top: currentTopOffset,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: _getTopColor(isDark),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Duolingo Iconic Top-Edge Gloss Highlight
                    if (widget.type != PrashnixNodeType.locked)
                      Positioned(
                        top: 6,
                        left: widget.size * 0.18,
                        right: widget.size * 0.18,
                        height: 14,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    // Centered Icon
                    _buildIcon(isDark),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
