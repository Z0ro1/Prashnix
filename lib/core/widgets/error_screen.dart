import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'custom_button.dart';

class ErrorScreen extends StatelessWidget {
  final String title;
  final String message;
  final String recommendation;
  final VoidCallback onRetry;
  final VoidCallback? onSecondaryAction;
  final String? secondaryActionText;

  const ErrorScreen({
    super.key,
    required this.title,
    required this.message,
    required this.recommendation,
    required this.onRetry,
    this.onSecondaryAction,
    this.secondaryActionText,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1115),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(),
              // Error Icon
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  color: AppColors.error,
                  size: 64,
                ),
              ),
              const SizedBox(height: 32),
              // Title
              Text(
                title,
                style: AppTypography.headlineMedium.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              // Message
              Text(
                message,
                style: AppTypography.bodyLarge.copyWith(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              // Recommendation Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_outline_rounded, color: AppColors.skyBlue, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        recommendation,
                        style: AppTypography.bodyMedium.copyWith(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Actions
              CustomButton(
                text: AppStrings.fromCode(Localizations.maybeLocaleOf(context)?.languageCode ?? 'mr').tryAgain,
                variant: ButtonVariant.primaryMint,
                onPressed: onRetry,
              ),
              if (onSecondaryAction != null && secondaryActionText != null) ...[
                const SizedBox(height: 12),
                CustomButton(
                  text: secondaryActionText!,
                  variant: ButtonVariant.outline,
                  onPressed: onSecondaryAction,
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
