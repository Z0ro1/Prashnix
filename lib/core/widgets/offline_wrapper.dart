import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';

class OfflineWrapper extends ConsumerStatefulWidget {
  final Widget child;

  const OfflineWrapper({super.key, required this.child});

  @override
  ConsumerState<OfflineWrapper> createState() => _OfflineWrapperState();
}

class _OfflineWrapperState extends ConsumerState<OfflineWrapper> {
  bool _isOffline = false;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _checkInitialConnectivity();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(_updateConnectionStatus);
  }

  Future<void> _checkInitialConnectivity() async {
    final result = await Connectivity().checkConnectivity();
    _updateConnectionStatus(result);
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    // If it only contains 'none', or if the list is empty, device is offline.
    final isOffline = results.isEmpty || (results.length == 1 && results.first == ConnectivityResult.none);
    if (mounted && _isOffline != isOffline) {
      setState(() {
        _isOffline = isOffline;
      });
    }
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);

    return Stack(
      children: [
        widget.child,
        if (_isOffline)
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              child: Container(
                color: AppColors.background.withValues(alpha: 0.97), // Slight transparency to show app underneath
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Grounded Static Icon (No autonomous looping pulses)
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.error.withValues(alpha: 0.25), width: 1.5),
                          ),
                          child: const Icon(
                            Icons.wifi_off_rounded,
                            color: AppColors.error,
                            size: 36,
                          ),
                        ),
                        const SizedBox(height: 32),
                        
                        // Clear Message
                        Text(
                          s.noInternetTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ).animate().slideY(begin: 0.1, end: 0, duration: 300.ms, curve: Curves.easeOut).fadeIn(),
                        
                        const SizedBox(height: 16),
                        
                        Text(
                          s.noInternetDesc,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.45,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary,
                          ),
                        ).animate().slideY(begin: 0.1, end: 0, duration: 300.ms, curve: Curves.easeOut).fadeIn(delay: 100.ms),
                        
                        const SizedBox(height: 32),
                        
                        // Waiting Indicator
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                s.waitingForConnection,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(delay: 200.ms),
                      ],
                    ),
                  ),
                ),
              ),
            ).animate().fadeIn(duration: 300.ms),
          ),
      ],
    );
  }
}
