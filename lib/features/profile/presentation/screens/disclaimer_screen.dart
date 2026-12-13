import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../skill_tree/presentation/theme/prashnix_colors.dart';
import '../../../skill_tree/presentation/theme/prashnix_text_styles.dart';

class GovernmentDisclaimerScreen extends ConsumerWidget {
  const GovernmentDisclaimerScreen({super.key});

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
          s.disclaimerScreenTitle,
          style: TextStyle(
            fontFamily: PrashnixTextStyles.displayFont,
            fontWeight: FontWeight.w900,
            fontSize: 18,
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
            // Prominent Alert Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFF87171), width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.gavel_rounded, color: Color(0xFFDC2626), size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'NON-GOVERNMENT AFFILIATION NOTICE',
                          style: TextStyle(
                            fontFamily: PrashnixTextStyles.displayFont,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            letterSpacing: 0.8,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Prashnix is an independent private educational platform developed by Crexst Technologies. '
                    'Prashnix is NOT an official government application and is NOT affiliated with, endorsed by, '
                    'authorized by, or representing the Maharashtra Police, MPSC (Maharashtra Public Service Commission), '
                    'or the Government of Maharashtra.',
                    style: TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 13.5,
                      height: 1.6,
                      color: Color(0xFF7F1D1D),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            _buildCard(
              context: context,
              icon: Icons.source_rounded,
              iconColor: const Color(0xFF1CB0F6),
              title: 'Sources of Exam & Educational Information',
              content:
                  'All previous year question papers (PYQ), syllabus outlines, marking schemes, and recruitment criteria featured in Prashnix are compiled strictly from publicly accessible official notifications issued by official state portals:\n\n'
                  '• Maharashtra Police Recruitment Portal: https://mahapolice.gov.in\n'
                  '• Maharashtra Public Service Commission (MPSC): https://mpsc.gov.in\n'
                  '• Maharashtra State Government Notifications: https://maharashtra.gov.in\n\n'
                  'Candidates are strongly advised to always consult the official government portals for formal recruitment updates, hall ticket releases, and final answer keys.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildCard(
              context: context,
              icon: Icons.menu_book_rounded,
              iconColor: const Color(0xFF58CC02),
              title: 'Educational Purpose Only',
              content:
                  'The questions, simulated mock tests, explanations, and scoring algorithms within Prashnix are intended exclusively for self-study and practice. '
                  'Scoring well within the app does not guarantee selection in the official physical or written tests conducted by state recruitment boards.',
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              mutedColor: mutedColor,
            ),

            const SizedBox(height: 16),

            _buildCard(
              context: context,
              icon: Icons.flag_rounded,
              iconColor: const Color(0xFFFF9600),
              title: 'Academic Content Corrections',
              content:
                  'Our editorial team continuously reviews syllabus changes. If you discover an ambiguous question, typo, or outdated answer key, you can report it directly using the in-app "Report a Question" tool in Settings. All valid reports are verified by subject matter experts.',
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

  Widget _buildCard({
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
