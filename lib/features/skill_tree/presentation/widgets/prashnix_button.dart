import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PrashnixButton extends StatefulWidget {
  final Widget child;
  final Color baseColor;
  final Color shadowColor;
  final VoidCallback? onPressed;
  final double width;
  final double height;
  final double elevation;
  final bool isLocked;
  final bool isActive;
  final BoxShape shape;
  final BorderRadiusGeometry? borderRadius;

  const PrashnixButton({
    super.key,
    required this.child,
    required this.baseColor,
    required this.shadowColor,
    this.onPressed,
    this.width = 80,
    this.height = 80,
    this.elevation = 8.0,
    this.isLocked = false,
    this.isActive = false,
    this.shape = BoxShape.circle,
    this.borderRadius,
  });

  @override
  State<PrashnixButton> createState() => _PrashnixButtonState();
}

class _PrashnixButtonState extends State<PrashnixButton> {
  bool _isPressed = false;

  void _onPointerDown(PointerDownEvent event) {
    if (widget.onPressed == null || widget.isLocked) return;
    HapticFeedback.lightImpact();
    setState(() => _isPressed = true);
  }

  void _onPointerUp(PointerUpEvent event) {
    if (widget.onPressed == null || widget.isLocked) return;
    setState(() => _isPressed = false);
    widget.onPressed!();
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (widget.onPressed == null || widget.isLocked) return;
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final double currentElevation = _isPressed ? 0 : widget.elevation;
    
    // Calculate color based on state
    Color actualBaseColor = widget.baseColor;
    Color actualShadowColor = widget.shadowColor;

    Widget buttonContent = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: actualBaseColor,
        shape: widget.shape,
        borderRadius: widget.shape == BoxShape.rectangle ? widget.borderRadius : null,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1.0,
        ),
        boxShadow: [
          // The solid 3D shadow
          BoxShadow(
            color: actualShadowColor,
            offset: Offset(0, currentElevation),
            blurRadius: 0,
          ),
        ],
      ),
      child: Center(
        child: widget.isLocked 
            ? const Icon(Icons.lock_rounded, color: Colors.grey, size: 32)
            : widget.child,
      ),
    );

    return Listener(
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        margin: EdgeInsets.only(top: widget.elevation - currentElevation),
        child: buttonContent,
      ),
    );
  }
}
