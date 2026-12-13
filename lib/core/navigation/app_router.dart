import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/screens/auth_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/terms_and_conditions_screen.dart';
import '../../features/profile/presentation/screens/privacy_policy_screen.dart';
import '../../features/profile/presentation/screens/disclaimer_screen.dart';
import '../../features/auth/presentation/screens/setup_profile_screen.dart';
import '../../features/auth/presentation/screens/update_password_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../widgets/main_navigation_screen.dart';
import '../../features/skill_tree/presentation/screens/home_screen.dart';
import '../../features/profile/presentation/screens/mistake_review_screen.dart';
import '../../features/quiz/presentation/screens/weekly_test_screen.dart';
// import '../../features/community/presentation/screens/community_screen.dart'; // Community v2
import '../../features/gamification/presentation/screens/league_screen.dart';
import '../../features/gamification/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/settings_screen.dart';
import '../../features/profile/presentation/screens/saved_questions_screen.dart';
import '../../features/profile/presentation/screens/report_question_screen.dart';
import '../../features/quiz/presentation/screens/quiz_screen.dart';
import '../../features/leaderboard/presentation/screens/timed_exam_screen.dart';
import '../../features/leaderboard/presentation/screens/test_analytics_screen.dart';
import '../../features/gamification/presentation/screens/heart_details_screen.dart';
import '../../features/onboarding/presentation/screens/walkthrough_screen.dart';
import '../config/supabase_config.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/profile/data/repositories/progress_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'rootNav');
final homeNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'homeBranchNav');
final mistakesNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'mistakesBranchNav');
final leagueNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'leagueBranchNav');
final weeklyNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'weeklyBranchNav');
final profileNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'profileBranchNav');

final branchNavigatorKeys = [
  homeNavigatorKey,
  mistakesNavigatorKey,
  leagueNavigatorKey,
  weeklyNavigatorKey,
  profileNavigatorKey,
];

// Alias for internal compatibility
final _rootNavigatorKey = rootNavigatorKey;

/// Builds a butter-smooth cubic slide-and-fade page transition (280ms, easeOutCubic)
CustomTransitionPage<void> buildSmoothSlidePage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.06, 0.0),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(
          opacity: curved,
          child: child,
        ),
      );
    },
  );
}

// ─── Router Notifier ────────────────────────────────────────────────────────
// Listens to Riverpod state and notifies GoRouter to re-evaluate redirects.
// This caches the onboarding check to avoid hitting the DB on every route push.

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;
  bool? _isOnboardedCache;
  bool? _hasSeenWalkthroughCache;
  bool _isPasswordRecovery = false;

  bool get isPasswordRecovery => _isPasswordRecovery;

  RouterNotifier(this._ref) {
    _ref.listen(authStateChangesProvider, (_, next) {
      final authState = next.asData?.value;
      if (authState?.event == AuthChangeEvent.passwordRecovery) {
        _isPasswordRecovery = true;
      } else if (authState?.event == AuthChangeEvent.signedOut ||
                 authState?.event == AuthChangeEvent.userUpdated) {
        _isPasswordRecovery = false;
      }
      _isOnboardedCache = null; // Clear cache on auth change
      _hasSeenWalkthroughCache = null;
      notifyListeners();
    });
  }

  void clearPasswordRecovery() {
    _isPasswordRecovery = false;
    notifyListeners();
  }

  Future<bool> checkHasSeenWalkthrough() async {
    if (_hasSeenWalkthroughCache != null) return _hasSeenWalkthroughCache!;
    try {
      final seen = await ProgressRepository().getLocalState('has_seen_app_walkthrough');
      _hasSeenWalkthroughCache = (seen == '1');
      return _hasSeenWalkthroughCache!;
    } catch (e) {
      return true; // Fail-safe: don't trap users
    }
  }

  void markWalkthroughSeen() {
    _hasSeenWalkthroughCache = true;
    notifyListeners();
  }

  Future<bool> checkIsOnboarded(String userId) async {
    if (_isOnboardedCache != null) return _isOnboardedCache!;

    try {
      // 1. Instant local SQLite resolution (0ms, offline-first)
      final localOnboarded = await ProgressRepository().getLocalState('is_onboarded');
      if (localOnboarded == '1') {
        _isOnboardedCache = true;
        return true;
      }

      // 2. Fallback to Supabase if local state not yet established
      final repo = AuthRepository();
      final profile = await repo.fetchUserProfile(userId);
      _isOnboardedCache = (profile != null && 
                           profile['username'] != null && 
                           profile['username'].toString().trim().isNotEmpty);
      if (_isOnboardedCache == true) {
        await ProgressRepository().saveLocalState('is_onboarded', '1');
        // Instantly restore cloud progress into SQLite on fresh app install
        await ProgressRepository().restoreProgressFromCloud();
      }
      return _isOnboardedCache!;
    } catch (e) {
      debugPrint('Error in checkIsOnboarded: $e');
      // Do not cache the error state. If there's a transient issue (e.g. expired token on startup),
      // we assume they are onboarded temporarily to avoid trapping them in the setup screen.
      // Once the token refreshes, authStateChanges will trigger a re-evaluation.
      return true;
    }
  }
  
  void forceRefresh() {
    _isOnboardedCache = null;
    _hasSeenWalkthroughCache = null;
    notifyListeners();
  }
}

// ─── Router Provider ───────────────────────────────────────────────────────

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

final routerProvider = Provider<GoRouter>((ref) {
  final routerNotifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: routerNotifier,
    redirect: (context, state) async {
      final session = SupabaseConfig.client.auth.currentSession;
      final currentPath = state.uri.path;
      final isResetCallback = state.uri.host == 'reset-callback' || currentPath == '/reset-callback';

      // ── Step 0: Password Recovery Flow ───────────────────────────────
      if (isResetCallback || routerNotifier.isPasswordRecovery || currentPath == '/update-password') {
        if (isResetCallback) {
          return '/update-password';
        }
        if (routerNotifier.isPasswordRecovery || currentPath == '/update-password') {
          if (session == null && !routerNotifier.isPasswordRecovery) {
            return '/login';
          }
          return currentPath == '/update-password' ? null : '/update-password';
        }
      }

      // Allow splash screen to display and control its own exit
      if (currentPath == '/' || currentPath == '/splash' || state.uri.host == 'splash') {
        if (currentPath == '/' || (state.uri.host == 'splash' && currentPath != '/splash')) {
          return '/splash';
        }
        return null;
      }

      // Public routes that don't require authentication
      const publicRoutes = ['/splash', '/login', '/forgot-password', '/terms', '/privacy', '/disclaimer', '/update-password'];
      final isOnPublicRoute = publicRoutes.contains(currentPath);

      // ── Step 1: Not logged in ────────────────────────────────────────
      if (session == null) {
        return isOnPublicRoute ? null : '/login';
      }

      // ── Step 2: Logged in — check onboarding ─────────────────────────
      final isOnSetupProfile = currentPath == '/setup-profile';
      
      // Use the cached checker
      final isOnboarded = await routerNotifier.checkIsOnboarded(session.user.id);

      // ── Step 3: Not onboarded — force to setup-profile (allow reading terms/privacy/disclaimer)
      if (!isOnboarded) {
        return (isOnSetupProfile || currentPath == '/terms' || currentPath == '/privacy' || currentPath == '/disclaimer') ? null : '/setup-profile';
      }

      // ── Step 4: Fully authenticated & onboarded ──────────────────────
      final hasSeenWalkthrough = await routerNotifier.checkHasSeenWalkthrough();
      if (!hasSeenWalkthrough && currentPath != '/walkthrough') {
        return '/walkthrough';
      }

      // If they're trying to visit login or setup-profile, bounce to home
      if ((isOnPublicRoute && currentPath != '/splash') || isOnSetupProfile) {
        // Allow user to remain on /update-password if they came via recovery
        if (currentPath == '/update-password' && routerNotifier.isPasswordRecovery) {
          return null;
        }
        return hasSeenWalkthrough ? '/home' : '/walkthrough';
      }

      // No redirect needed
      return null;
    },
    routes: [
      // ── Root Route ─────────────────────────────────────────────────────
      GoRoute(
        path: '/',
        redirect: (context, state) => '/splash',
      ),

      // ── Splash Screen ──────────────────────────────────────────────────
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // ── Auth Routes ────────────────────────────────────────────────────
      GoRoute(
        path: '/login',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/terms',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const TermsAndConditionsScreen(),
        ),
      ),
      GoRoute(
        path: '/privacy',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const PrivacyPolicyScreen(),
        ),
      ),
      GoRoute(
        path: '/disclaimer',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const GovernmentDisclaimerScreen(),
        ),
      ),
      GoRoute(
        path: '/update-password',
        builder: (context, state) => const UpdatePasswordScreen(),
      ),
      GoRoute(
        path: '/reset-callback',
        redirect: (context, state) => '/update-password',
      ),

      // ── Profile Setup (Post-Auth Onboarding) ──────────────────────────
      GoRoute(
        path: '/setup-profile',
        builder: (context, state) => const SetupProfileScreen(),
      ),

      // ── Legacy onboarding route (redirects to setup-profile) ──────────
      GoRoute(
        path: '/onboarding',
        redirect: (context, state) => '/setup-profile',
      ),
      GoRoute(
        path: '/leagues',
        redirect: (context, state) => '/league',
      ),

      // ── Main App Shell ─────────────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainNavigationScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: homeNavigatorKey,
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: mistakesNavigatorKey,
            routes: [
              GoRoute(
                path: '/mistakes',
                builder: (context, state) => const MistakeReviewScreen(initialTab: 1),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: leagueNavigatorKey,
            routes: [
              GoRoute(
                path: '/league',
                builder: (context, state) => const LeagueScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: weeklyNavigatorKey,
            routes: [
              GoRoute(
                path: '/weekly',
                builder: (context, state) => const WeeklyTestScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: profileNavigatorKey,
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // ── Top-Level Push Routes (Smooth 280ms cubic slide transitions) ──
      // Community v2: Temporarily commented out until v2 is introduced
      // GoRoute(
      //   path: '/community',
      //   builder: (context, state) => const CommunityScreen(),
      // ),
      GoRoute(
        path: '/edit_profile',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const EditProfileScreen(),
        ),
      ),
      GoRoute(
        path: '/hearts',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const HeartDetailsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/report_question',
        pageBuilder: (context, state) {
          final qId = state.uri.queryParameters['questionId'] ?? (state.extra as String?);
          return buildSmoothSlidePage(
            context: context,
            state: state,
            child: ReportQuestionScreen(initialQuestionId: qId),
          );
        },
      ),
      GoRoute(
        path: '/saved_questions',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const SavedQuestionsScreen(),
        ),
      ),
      GoRoute(
        path: '/quiz',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const QuizScreen(),
        ),
      ),
      GoRoute(
        path: '/timed_exam',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const TimedExamScreen(),
        ),
      ),
      GoRoute(
        path: '/test_analytics',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const TestAnalyticsScreen(),
        ),
      ),
      GoRoute(
        path: '/walkthrough',
        pageBuilder: (context, state) => buildSmoothSlidePage(
          context: context,
          state: state,
          child: const WalkthroughScreen(),
        ),
      ),
    ],
  );
});
