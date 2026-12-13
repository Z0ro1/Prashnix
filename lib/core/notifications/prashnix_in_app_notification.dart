import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_typography.dart';
import '../../features/skill_tree/presentation/components/prashnix_audio_service.dart';

/// Prashnix clean In-App Notifications and Modals.
/// Uses clear, punchy messaging and rounded 14-28px shapes.
class PrashnixToast {
  /// Shows a floating Prashnix pill toast at the top of the screen.
  static void show(
    BuildContext context, {
    required String message,
    String? title,
    IconData icon = Icons.info_rounded,
    Color accentColor = const Color(0xFF58CC02), // Prashnix Green
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _PrashnixToastWidget(
        title: title,
        message: message,
        icon: icon,
        accentColor: accentColor,
        isDark: isDark,
        onDismiss: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );

    overlay.insert(entry);

    Future.delayed(duration, () {
      if (entry.mounted) {
        entry.remove();
      }
    });
  }
}

class _PrashnixToastWidget extends StatelessWidget {
  final String? title;
  final String message;
  final IconData icon;
  final Color accentColor;
  final bool isDark;
  final VoidCallback onDismiss;

  const _PrashnixToastWidget({
    this.title,
    required this.message,
    required this.icon,
    required this.accentColor,
    required this.isDark,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 12,
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: onDismiss,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.08),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: accentColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null && title!.isNotEmpty)
                        Text(
                          title!,
                          style: TextStyle(
                            fontFamily: AppTypography.displayFont,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF1E293B),
                          ),
                        ),
                      Text(
                        message,
                        style: TextStyle(
                          fontFamily: AppTypography.bodyFont,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
              .animate()
              .fade(duration: 200.ms)
              .slideY(begin: -0.5, end: 0, curve: Curves.easeOutBack, duration: 300.ms),
        ),
      ),
    );
  }
}

/// Prashnix In-App Modal Dialog / Bottom Sheet
class PrashnixModal {
  /// Shows a clean, punchy Prashnix actionable bottom sheet
  static Future<bool?> show(
    BuildContext context, {
    required String title,
    required String message,
    required String primaryButtonText,
    String? secondaryButtonText,
    Widget? visualIcon,
    Color primaryColor = const Color(0xFF58CC02),
    VoidCallback? onPrimaryPressed,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    PrashnixAudioService.playTap();

    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF131F24) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(
              color: isDark ? const Color(0xFF2B383E) : const Color(0xFFE5E5E5),
              width: 2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Grab handle
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),

              // Visual Icon or Mascot
              if (visualIcon != null) ...[
                visualIcon,
                const SizedBox(height: 16),
              ],

              // Title
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTypography.displayFont,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),

              // Message
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTypography.bodyFont,
                  fontSize: 15,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 24),

              // Prashnix 3D Primary Button
              GestureDetector(
                onTap: () {
                  Navigator.of(ctx).pop(true);
                  onPrimaryPressed?.call();
                },
                child: Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.5),
                        offset: const Offset(0, 4),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    primaryButtonText,
                    style: const TextStyle(
                      fontFamily: AppTypography.displayFont,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              // Secondary Button (if provided)
              if (secondaryButtonText != null) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(
                    secondaryButtonText,
                    style: TextStyle(
                      fontFamily: AppTypography.displayFont,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white60 : Colors.black45,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
