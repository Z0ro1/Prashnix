import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/state/user_state.dart';
import '../../../skill_tree/presentation/providers/skill_tree_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _progressController;
  String _statusText = 'सत्र सुरू करत आहे...';

  @override
  void initState() {
    super.initState();

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _startInitializationFlow();
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  Future<void> _startInitializationFlow() async {
    // Stage 1: Initial startup cadence & authentication verification
    await _progressController.animateTo(
      0.25,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
    if (!mounted) return;

    Session? session;
    try {
      session = SupabaseConfig.client.auth.currentSession;
    } catch (_) {
      session = null;
    }
    final routerNotifier = ref.read(routerNotifierProvider);

    // Deep link password recovery check
    if (routerNotifier.isPasswordRecovery) {
      await _progressController.animateTo(1.0, duration: const Duration(milliseconds: 150));
      if (mounted) context.go('/update-password');
      return;
    }

    // Unauthenticated user -> proceed straight to login
    if (session == null) {
      await _progressController.animateTo(1.0, duration: const Duration(milliseconds: 150));
      if (mounted) context.go('/login');
      return;
    }

    // Onboarding check
    bool isOnboarded = false;
    try {
      isOnboarded = await routerNotifier.checkIsOnboarded(session.user.id);
    } catch (e) {
      debugPrint('Error checking onboarding: $e');
      isOnboarded = true; // Fallback to avoid trapping
    }

    if (!mounted) return;

    if (!isOnboarded) {
      await _progressController.animateTo(1.0, duration: const Duration(milliseconds: 150));
      if (mounted) context.go('/setup-profile');
      return;
    }

    // Stage 2: Authenticated & Onboarded -> Pre-warm HomeScreen data on Splash Screen!
    if (mounted) {
      setState(() => _statusText = 'अभ्यासक्रम व प्रगती लोड होत आहे...');
    }

    // Smoothly animate progress towards 85% while loading server data
    _progressController.animateTo(
      0.85,
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOut,
    );

    try {
      // Parallel fetch: Pre-warm SkillTree curriculum + User profile & streak stats
      await Future.wait([
        ref.read(skillTreeProvider.future),
        ref.read(userStoreProvider.notifier).refreshProfile(),
      ]).timeout(
        const Duration(milliseconds: 3500),
        onTimeout: () {
          debugPrint('Splash pre-warm timeout reached; proceeding with local cached state');
          return [];
        },
      );
    } catch (e) {
      debugPrint('Error pre-warming home data in splash: $e');
    }

    if (!mounted) return;

    // Stage 3: Complete progress and transition cleanly into Home
    if (mounted) {
      setState(() => _statusText = 'तयार आहे! सुरू करत आहोत...');
    }
    await _progressController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
    await Future.delayed(const Duration(milliseconds: 120));

    if (mounted) {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090D14),
      body: Stack(
        children: [
          // ── Ambient Background Glows ─────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).size.height * 0.25,
            left: -80,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryGreen.withValues(alpha: 0.15),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: MediaQuery.of(context).size.height * 0.2,
            right: -60,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFB800).withValues(alpha: 0.10),
                ),
              ),
            ),
          ),

          // ── Center Content ──────────────────────────────────────────────
          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),

                  // ── Character Mascot Card (Non-circular, squircle hero entrance)
                  Container(
                    width: 165,
                    height: 165,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(36),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryGreen.withValues(alpha: 0.22),
                          blurRadius: 32,
                          spreadRadius: 2,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(36),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15),
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(36),
                        ),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  )
                      // Hero spring-scale entrance
                      .animate()
                      .fade(duration: 400.ms)
                      .scale(
                        begin: const Offset(0.65, 0.65),
                        end: const Offset(1.0, 1.0),
                        curve: Curves.easeOutBack,
                        duration: 850.ms,
                      )
                      .slideY(
                        begin: 0.2,
                        end: 0,
                        curve: Curves.easeOutCubic,
                        duration: 750.ms,
                      )
                      // Shimmer highlight across the badge and cap
                      .shimmer(
                        delay: 750.ms,
                        duration: 1100.ms,
                        color: Colors.white.withValues(alpha: 0.28),
                      ),

                  const SizedBox(height: 32),

                  // ── App Brand Title ──────────────────────────────────────
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Colors.white, Color(0xFFE2E8F0)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ).createShader(bounds),
                    child: Text(
                      'PRASHNIX',
                      style: AppTextStyles.h1.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.8,
                        color: Colors.white,
                      ),
                    ),
                  )
                      .animate()
                      .fade(delay: 350.ms, duration: 600.ms)
                      .slideY(begin: 0.3, end: 0, curve: Curves.easeOutQuart),

                  const SizedBox(height: 12),

                  // ── Khaki Motto Badge ────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFFFB800).withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_police_rounded,
                          color: Color(0xFFFFB800),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'महाराष्ट्र पोलीस भरती परीक्षा',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: const Color(0xFFE2E8F0),
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fade(delay: 500.ms, duration: 550.ms)
                      .slideY(begin: 0.3, end: 0, curve: Curves.easeOutQuart),

                  const Spacer(flex: 4),

                  // ── Minimalist Neon Charging Bar (No circle animation!) ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 48),
                    child: Column(
                      children: [
                        Container(
                          width: 220,
                          height: 6,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: AnimatedBuilder(
                            animation: _progressController,
                            builder: (context, _) {
                              return FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: CurvedAnimation(
                                  parent: _progressController,
                                  curve: Curves.easeInOutCubic,
                                ).value,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF38EF7D),
                                        AppColors.primaryGreen,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primaryGreen.withValues(alpha: 0.6),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            _statusText,
                            key: ValueKey(_statusText),
                            style: AppTextStyles.caption.copyWith(
                              color: Colors.white54,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fade(delay: 600.ms, duration: 500.ms),

                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
