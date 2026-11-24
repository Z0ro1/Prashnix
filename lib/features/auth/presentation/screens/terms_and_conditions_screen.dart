import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../skill_tree/presentation/theme/prashnix_colors.dart';
import '../../../skill_tree/presentation/theme/prashnix_text_styles.dart';

class TermsAndConditionsScreen extends StatelessWidget {
  const TermsAndConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
          'Terms & Conditions',
          style: TextStyle(
            fontFamily: PrashnixTextStyles.dinNext,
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
          onPressed: () => Navigator.of(context).pop(),
        ),
        shape: Border(
          bottom: BorderSide(color: borderColor, width: 1.5),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.gavel_rounded, color: Color(0xFF10B981), size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Effective Date: November 2026',
                    style: TextStyle(
                      fontFamily: PrashnixTextStyles.dinNext,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF047857),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Welcome to Prashnix. By accessing or using the Prashnix mobile application, you agree to be bound by these Terms and Conditions. Please review them carefully before using our platform.',
              style: AppTypography.bodyMedium.copyWith(color: textColor, height: 1.6),
            ),
            const SizedBox(height: 24),

            _buildSection(
              icon: Icons.check_circle_outline_rounded,
              iconColor: const Color(0xFF58CC02),
              title: '1. User Account & Eligibility',
              content:
                  '• You are responsible for safeguarding your login credentials (email, password, or Google account).\n'
                  '• You agree to provide accurate registration details (district, username, avatar).\n'
                  '• One person may maintain only one active account. Account sharing or automated bot interactions are strictly prohibited.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildSection(
              icon: Icons.sports_esports_rounded,
              iconColor: const Color(0xFFFF9600),
              title: '2. Fair Play & Gamification Integrity',
              content:
                  'Prashnix incorporates a competitive XP leaderboard and streak system:\n\n'
                  '• System Clock Tampering: Manipulating your device clock to artificially bypass heart regeneration, streak rules, or league timers is considered cheating.\n'
                  '• Exploits & Scripts: Exploiting bugs, packet injection, or using automation scripts to accumulate XP is grounds for immediate leaderboard disqualification and account suspension.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildSection(
              icon: Icons.copyright_rounded,
              iconColor: const Color(0xFF1CB0F6),
              title: '3. Intellectual Property Rights',
              content:
                  '• All UI designs, mascot artwork (Inspector Shinde), audio soundscapes, software algorithms, and curriculum structuring are the exclusive property of Crexst Technologies.\n'
                  '• Public examination questions and past papers remain in the public domain; however, all curated pedagogical explanations, mnemonics, and test sequences are protected under copyright laws.\n'
                  '• You may not scrape, reverse engineer, or redistribute our question bank without explicit written consent.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildSection(
              icon: Icons.monetization_on_rounded,
              iconColor: const Color(0xFFEAB308),
              title: '4. Advertisements & Third-Party Content',
              content:
                  'Prashnix may display advertisements served via Google AdMob (such as optional rewarded ads for heart refills). We do not endorse or assume liability for third-party products, services, or websites linked within ads.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildSection(
              icon: Icons.balance_rounded,
              iconColor: const Color(0xFF8B5CF6),
              title: '5. Limitation of Liability',
              content:
                  'Prashnix is provided on an "as is" and "as available" basis without warranties of any kind. Crexst Technologies is not responsible for candidates’ official exam results, physical test outcomes, or government recruitment schedule alterations.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildSection(
              icon: Icons.location_city_rounded,
              iconColor: const Color(0xFF6B7280),
              title: '6. Jurisdiction & Governing Law',
              content:
                  'These Terms are governed by and construed in accordance with the laws of India. Any disputes arising in connection with Prashnix shall be subject to the exclusive jurisdiction of the competent courts in Maharashtra, India.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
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
                    fontFamily: PrashnixTextStyles.dinNext,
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
