import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/state/user_state.dart';
import '../../../skill_tree/presentation/providers/skill_tree_provider.dart';
import '../../../profile/data/repositories/progress_repository.dart';
import '../../../../core/l10n/app_strings.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _progressController;
  bool _isMarathi = true;
  String _statusText = '';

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
    final savedLang = (await ProgressRepository().getLocalState('app_language')) ?? 'mr';
    final s = AppStrings.fromCode(savedLang);
    if (mounted) {
      setState(() {
        _isMarathi = s.isMarathi;
        _statusText = s.splashStarting;
      });
    }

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
      setState(() => _statusText = s.splashLoadingData);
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
      setState(() => _statusText = s.splashReady);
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
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          // ── Center Content ──────────────────────────────────────────────
          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),

                  // ── Character Mascot Card ─────────────────────────────
                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  )
                      .animate()
                      .fade(duration: 400.ms)
                      .scale(
                        begin: const Offset(0.9, 0.9),
                        end: const Offset(1.0, 1.0),
                        curve: Curves.easeOut,
                        duration: 500.ms,
                      ),

                  const SizedBox(height: 32),

                  // ── App Brand Title ──────────────────────────────────────
                  const Text(
                    'Prashnix',
                    style: TextStyle(
                      fontFamily: AppTypography.displayFont,
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                      color: Colors.white,
                    ),
                  )
                      .animate()
                      .fade(delay: 200.ms, duration: 400.ms)
                      .slideY(begin: 0.2, end: 0, curve: Curves.easeOut),

                  const SizedBox(height: 12),

                  // ── Khaki Motto Badge ────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_police_outlined,
                          color: Color(0xFFF59E0B),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AppStrings(isMarathi: _isMarathi).splashSubtitle,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: const Color(0xFFE2E8F0),
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fade(delay: 300.ms, duration: 400.ms)
                      .slideY(begin: 0.2, end: 0, curve: Curves.easeOut),

                  const Spacer(flex: 4),

                  // ── Clean Status Progress Bar ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 48),
                    child: Column(
                      children: [
                        Container(
                          width: 220,
                          height: 6,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: AnimatedBuilder(
                            animation: _progressController,
                            builder: (context, _) {
                              return FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: CurvedAnimation(
                                  parent: _progressController,
                                  curve: Curves.easeOut,
                                ).value,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.green,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            _statusText,
                            key: ValueKey(_statusText),
                            style: AppTextStyles.caption.copyWith(
                              color: Colors.white60,
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.2,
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
