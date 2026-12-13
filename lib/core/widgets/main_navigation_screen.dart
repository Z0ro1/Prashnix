import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:app_links/app_links.dart';
import '../../features/profile/presentation/providers/settings_provider.dart';
import '../../features/gamification/presentation/providers/streak_provider.dart';
import '../../features/gamification/presentation/providers/heart_economy_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_strings.dart';
import '../state/user_state.dart';
import '../../features/skill_tree/data/repositories/sync_service.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';
import '../navigation/app_router.dart';
import '../../features/skill_tree/presentation/components/prashnix_audio_service.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainNavigationScreen({
    super.key,
    required this.navigationShell,
  });

  @override
  ConsumerState<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserProfile();
    _initHomeWidgetListener();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(heartEconomyProvider.notifier).checkAndApplyRegeneration();
      ref.read(streakProvider.notifier).reconcileStreak();
    }
  }

  void _initHomeWidgetListener() {
    final appLinks = AppLinks();
    appLinks.getInitialLink().then((Uri? uri) {
      if (uri != null && (uri.scheme == 'prashnix' || uri.toString().contains('start_lesson'))) {
        widget.navigationShell.goBranch(0);
      }
    });

    appLinks.uriLinkStream.listen((Uri? uri) {
      if (uri != null && (uri.scheme == 'prashnix' || uri.toString().contains('start_lesson'))) {
        widget.navigationShell.goBranch(0);
      }
    });
  }

  Future<void> _loadUserProfile() async {
    try {
      await ref.read(userStoreProvider.notifier).refreshProfile();
      ref.read(streakProvider);
      // Sync progress from cloud to SQLite in background without interrupting initial render
      await SyncService().pullProgress();
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = ref.watch(appStringsProvider);
    
    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      extendBody: true, // Crucial for floating nav bar
      body: widget.navigationShell,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131F24) : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isDark ? const Color(0xFF283B46) : const Color(0xFFE5E5E5),
                width: 2.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(Icons.home_rounded, s.navHome, 0, context),
                _buildNavItem(Icons.auto_stories_rounded, s.navMistakes, 1, context),
                _buildNavItem(Icons.emoji_events_rounded, s.navLeague, 2, context),
                _buildNavItem(Icons.assignment_turned_in_rounded, s.navWeeklyTest, 3, context),
                _buildNavItem(Icons.person_rounded, s.navProfile, 4, context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData iconData, String label, int index, BuildContext context) {
    final isSelected = widget.navigationShell.currentIndex == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final color = isSelected 
        ? AppColors.green 
        : (isDark ? const Color(0xFF8B9D9F) : const Color(0xFFAFAFAF));

    return GestureDetector(
      onTap: () {
        if (ref.read(settingsProvider).hapticsEnabled) {
          HapticFeedback.selectionClick();
        }
        PrashnixAudioService.playTap();

        // 1. Pop any modal bottom sheets or dialogs on the root navigator
        final rootNav = rootNavigatorKey.currentState;
        if (rootNav != null && rootNav.canPop()) {
          rootNav.pop();
        }

        // 2. Pop all pushed child routes in ALL branch navigators so no tab is trapped on a sub-screen
        for (final key in branchNavigatorKeys) {
          final branchNav = key.currentState;
          while (branchNav != null && branchNav.canPop()) {
            branchNav.pop();
          }
        }

        // 3. Switch branch to target index and reset to initialLocation
        widget.navigationShell.goBranch(
          index,
          initialLocation: true,
        );
      },
      behavior: HitTestBehavior.opaque,
      child: Tooltip(
        message: label,
        preferBelow: false,
        verticalOffset: 24,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 48,
          height: 48,
          decoration: isSelected
              ? BoxDecoration(
                  color: AppColors.green.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.green.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                )
              : null,
          child: Center(
            child: Icon(iconData, size: 26, color: color)
                .animate(target: isSelected ? 1 : 0)
                .scale(begin: const Offset(1, 1), end: const Offset(1.12, 1.12), duration: 200.ms, curve: Curves.easeOutBack),
          ),
        ),
      ),
    );
  }
}
