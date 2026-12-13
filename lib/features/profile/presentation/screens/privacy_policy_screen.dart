import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../skill_tree/presentation/theme/prashnix_colors.dart';
import '../../../skill_tree/presentation/theme/prashnix_text_styles.dart';

class PrivacyPolicyScreen extends ConsumerWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : const Color(0xFFF8FAFC);
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary;
    final mutedColor = isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary;
    final borderColor = isDark ? AppColors.borderDark : PrashnixColors.border;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          s.privacyTitle,
          style: TextStyle(
            fontFamily: PrashnixTextStyles.displayFont,
            fontWeight: FontWeight.w900,
            fontSize: 20,
            color: textColor,
          ),
        ),
        backgroundColor: cardBg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor, size: 20),
          tooltip: s.back,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.home_rounded, color: textColor, size: 24),
            tooltip: s.homeTooltip,
            onPressed: () => context.go('/home'),
          ),
        ],
        shape: Border(
          bottom: BorderSide(color: borderColor, width: 1.5),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF3B82F6).withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_user_rounded, color: Color(0xFF3B82F6), size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Last Updated: November 2026',
                    style: TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF2563EB),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Your privacy is fundamentally important to us at Prashnix. This Privacy Policy outlines how Crexst Technologies collects, uses, protects, and handles your personal information across the Prashnix mobile application.',
              style: AppTypography.bodyMedium.copyWith(color: textColor, height: 1.6),
            ),
            const SizedBox(height: 24),

            _buildSectionCard(
              context: context,
              icon: Icons.person_search_rounded,
              iconColor: const Color(0xFF58CC02),
              title: '1. Information We Collect',
              content:
                  'We only collect information necessary to provide an engaging, personalized exam preparation experience:\n\n'
                  '• Account & Profile Information: When registering via Email or Google Sign-In, we store your email address, chosen username, selected cadet avatar, and target Maharashtra police district.\n'
                  '• Learning & Gamification Activity: Progress across curriculum nodes, daily quiz accuracy, mistake logs, weekly test scores, XP points, and streak flame records.\n'
                  '• Technical & Crash Diagnostics: Device model, operating system version, and anonymized stack traces collected during unforeseen app crashes to maintain system stability.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildSectionCard(
              context: context,
              icon: Icons.hub_rounded,
              iconColor: const Color(0xFF1CB0F6),
              title: '2. Third-Party Services & Integrations',
              content:
                  'Prashnix integrates industry-standard third-party SDKs to provide reliable cloud and learning services:\n\n'
                  '• Supabase (PostgreSQL & Auth): Manages encrypted authentication sessions and secure cloud progress synchronization.\n'
                  '• Google Sign-In (OAuth 2.0): Allows fast 1-tap authentication using your verified Google profile.\n'
                  '• Firebase Crashlytics (Google LLC): Collects crash and error telemetry strictly to identify and resolve stability issues.\n'
                  '• Google AdMob (Google LLC): Displays non-intrusive rewarded and interstitial advertisements. AdMob may utilize anonymous mobile advertising identifiers (such as Google Advertising ID / GAID) in accordance with Google Play Developer policies.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildSectionCard(
              context: context,
              icon: Icons.security_rounded,
              iconColor: const Color(0xFFFF9600),
              title: '3. Data Security & Storage',
              content:
                  'We employ rigorous technical safeguards to protect your data:\n\n'
                  '• Zero Plain-Text Passwords: Passwords are cryptographically salted and hashed using industry-standard protocols.\n'
                  '• Row-Level Security (RLS): All database tables enforce strict PostgreSQL Row-Level Security policies to ensure users can only access authorized data.\n'
                  '• Transport Layer Encryption: All data transferred between your mobile device and our cloud servers is encrypted via HTTPS / TLS 1.3.\n'
                  '• Offline-First Architecture: Your active curriculum progress is stored locally in SQLite with WAL mode and only synchronized when online.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildSectionCard(
              context: context,
              icon: Icons.delete_sweep_rounded,
              iconColor: const Color(0xFFFF4B4B),
              title: '4. Account & Data Deletion',
              content:
                  'You maintain full ownership of your data. You may request complete account deletion at any time:\n\n'
                  '• Direct In-App Deletion: Navigate to Profile → Settings → Account → Delete Account. Confirming this action permanently purges your user profile, study history, XP, and streak records from our servers.\n'
                  '• Web / Email Request: You can email support@crexst.com with your registered email to request complete data erasure within 48 hours.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildSectionCard(
              context: context,
              icon: Icons.escalator_warning_rounded,
              iconColor: const Color(0xFF8B5CF6),
              title: '5. Age & Children’s Privacy',
              content:
                  'Prashnix is designed for competitive exam aspirants, police recruitment candidates, and adult learners preparing for Maharashtra State examinations. The app is not directed at children under 13 years of age. We do not knowingly collect personal information from children.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildSectionCard(
              context: context,
              icon: Icons.contact_support_rounded,
              iconColor: const Color(0xFF059669),
              title: '6. Contact & Grievance Officer',
              content:
                  'If you have questions, concerns, or requests regarding this Privacy Policy or your personal information, please contact us:\n\n'
                  '• Entity: Crexst Technologies\n'
                  '• App: Prashnix\n'
                  '• Email: support@crexst.com\n'
                  '• Website: https://crexst.com',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 28),

            // Quick Navigation to Home or Back
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor, width: 1.5),
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () => context.go('/home'),
                      icon: const Icon(Icons.home_rounded, color: Colors.white, size: 20),
                      label: Text(
                        s.goToHomeScreen,
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF58CC02),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                      icon: Icon(Icons.arrow_back_rounded, color: textColor, size: 18),
                      label: Text(
                        s.backToPreviousScreen,
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: textColor,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: borderColor, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String content,
    required Color cardBg,
    required Color borderColor,
    required Color textColor,
    required Color mutedColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            content,
            style: AppTypography.bodySmall.copyWith(
              color: mutedColor,
              height: 1.6,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}
