import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';

/// A lightweight, crash-proof Error Boundary for major widgets and UI sections.
/// If a component fails during build or render, it displays a graceful fallback card
/// with a retry option instead of crashing or white-screening the entire app.
class ComponentErrorBoundary extends StatefulWidget {
  final Widget? child;
  final Widget Function(BuildContext context)? builder;
  final Widget Function(BuildContext context, Object error, VoidCallback retry)? fallbackBuilder;
  final String? componentName;
  final VoidCallback? onRetry;
  final double? height;
  final EdgeInsetsGeometry? padding;

  const ComponentErrorBoundary({
    super.key,
    this.child,
    this.builder,
    this.fallbackBuilder,
    this.componentName,
    this.onRetry,
    this.height,
    this.padding,
  }) : assert(child != null || builder != null, 'Either child or builder must be provided');

  @override
  State<ComponentErrorBoundary> createState() => _ComponentErrorBoundaryState();
}

class _ComponentErrorBoundaryState extends State<ComponentErrorBoundary> {
  Object? _error;

  void _retry() {
    setState(() {
      _error = null;
    });
    widget.onRetry?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      if (widget.fallbackBuilder != null) {
        return widget.fallbackBuilder!(context, _error!, _retry);
      }
      return _buildDefaultFallback(context);
    }

    try {
      if (widget.builder != null) {
        return widget.builder!(context);
      }
      return widget.child!;
    } catch (e, stackTrace) {
      debugPrint('[ComponentErrorBoundary] Caught error in ${widget.componentName ?? "component"}: $e\n$stackTrace');
      if (widget.fallbackBuilder != null) {
        return widget.fallbackBuilder!(context, e, _retry);
      }
      return _buildDefaultFallback(context, error: e);
    }
  }

  Widget _buildDefaultFallback(BuildContext context, {Object? error}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark ? Colors.white10 : Colors.black12;
    final textColor = isDark ? Colors.white70 : Colors.black87;
    final langCode = Localizations.maybeLocaleOf(context)?.languageCode ?? 'mr';
    final s = AppStrings.fromCode(langCode);

    return Container(
      height: widget.height,
      padding: widget.padding ?? const EdgeInsets.all(16.0),
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: borderColor),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.refresh_rounded,
              size: 32,
              color: AppColors.accentRed,
            ),
            const SizedBox(height: 8),
            Text(
              s.componentErrorTitle(widget.componentName),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _retry,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryMint.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primaryMint),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.refresh, size: 16, color: AppColors.primaryMint),
                    const SizedBox(width: 6),
                    Text(
                      s.tryAgain,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryMint,
                      ),
                    ),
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

/// Fallback widget used globally by ErrorWidget.builder to replace red/grey screens
class SafeErrorFallbackWidget extends StatelessWidget {
  final FlutterErrorDetails details;

  const SafeErrorFallbackWidget({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) {
      debugPrint('[SafeErrorFallbackWidget] Build error intercepted: ${details.exceptionAsString()}');
    }
    final langCode = Localizations.maybeLocaleOf(context)?.languageCode ?? 'mr';
    final s = AppStrings.fromCode(langCode);

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded, size: 28, color: AppColors.accentRed),
              const SizedBox(height: 6),
              Text(
                s.fallbackLoadingError,
                style: const TextStyle(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              if (kDebugMode) ...[
                const SizedBox(height: 4),
                Text(
                  details.exceptionAsString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: Colors.white38),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
