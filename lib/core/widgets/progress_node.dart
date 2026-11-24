import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum NodeState { active, completed, locked }

class ProgressNode extends StatefulWidget {
  final NodeState state;
  final VoidCallback? onTap;
  final double size;

  const ProgressNode({
    super.key,
    required this.state,
    this.onTap,
    this.size = 60.0,
  });

  @override
  State<ProgressNode> createState() => _ProgressNodeState();
}

class _ProgressNodeState extends State<ProgressNode> {
  @override
  Widget build(BuildContext context) {
    final isLocked = widget.state == NodeState.locked;
    return GestureDetector(
      onTap: widget.state != NodeState.locked ? widget.onTap : null,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isLocked ? AppColors.surfaceDimLight : AppColors.surfaceLight,
          border: Border.all(
            color: _getBorderColor(),
            width: 2.5,
          ),
          boxShadow: [
            // 3D Bottom Shadow
            BoxShadow(
              color: _getShadowColor(),
              blurRadius: 0,
              offset: const Offset(0, 4),
            ),
            // Soft ambient shadow
            const BoxShadow(
              color: Color(0x14000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: _getIcon(),
        ),
      ),
    );
  }

  Color _getBorderColor() {
    switch (widget.state) {
      case NodeState.active:
      case NodeState.completed:
        return AppColors.primaryMint;
      case NodeState.locked:
        return AppColors.borderLight;
    }
  }

  Color _getShadowColor() {
    switch (widget.state) {
      case NodeState.active:
      case NodeState.completed:
        return AppColors.primaryGreenDark;
      case NodeState.locked:
        return AppColors.borderLight;
    }
  }

  Widget _getIcon() {
    switch (widget.state) {
      case NodeState.active:
        return const Icon(Icons.star_rounded, color: AppColors.accentAmber, size: 28);
      case NodeState.completed:
        return const Icon(Icons.check_rounded, color: AppColors.primaryMint, size: 28);
      case NodeState.locked:
        return const Icon(Icons.lock_rounded, color: AppColors.textSecondary, size: 24);
    }
  }
}
