import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'component_error_boundary.dart';

class GlobalErrorBoundary extends StatefulWidget {
  final Widget child;

  const GlobalErrorBoundary({super.key, required this.child});

  @override
  State<GlobalErrorBoundary> createState() => _GlobalErrorBoundaryState();
}

class _GlobalErrorBoundaryState extends State<GlobalErrorBoundary> {
  FlutterErrorDetails? _errorDetails;

  @override
  void initState() {
    super.initState();
    _setupErrorCatchers();
  }

  void _setupErrorCatchers() {
    // 1. Intercept UI Build/Layout errors safely
    ErrorWidget.builder = (FlutterErrorDetails details) {
      return SafeErrorFallbackWidget(details: details);
    };

    // 2. Intercept unhandled asynchronous platform errors
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('[GlobalErrorBoundary] Intercepted async error: $error\n$stack');
      return true; // Handled, prevent app crash
    };

    // 3. Intercept Flutter framework errors
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      originalOnError?.call(details);

      // Do not crash or replace screen for non-fatal layout warnings, overflow, or mouse trackers
      if (details.silent) return;
      final message = details.exceptionAsString();
      if (message.contains('ListTile background color') ||
          message.contains('overflowed by') ||
          message.contains('mouse_tracker') ||
          message.contains('RenderFlex') ||
          message.contains('A Timer is still pending')) {
        return;
      }

      // Only trigger full-screen fatal fallback if the error is truly unrecoverable
      // (e.g. root MaterialApp widget tree failure)
      if (details.stack != null && details.stack.toString().contains('runApp')) {
        if (mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _errorDetails = details;
              });
            }
          });
        }
      }
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_errorDetails != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFF0F1115),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 80, color: AppColors.accentRed),
                  const SizedBox(height: 24),
                  const Text(
                    'Oops! Something went wrong.',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'We encountered an unexpected error. Please restart the app.',
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryMint,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    ),
                    onPressed: () {
                      // Restart logic or clear error
                      setState(() {
                        _errorDetails = null;
                      });
                    },
                    child: const Text('RELOAD APP', style: TextStyle(color: Color(0xFF0F1115), fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return widget.child;
  }
}
