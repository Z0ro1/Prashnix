import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/settings_provider.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/state/user_state.dart';
import '../../data/repositories/progress_repository.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import 'package:prashnix/features/skill_tree/data/repositories/sync_service.dart';
import 'package:prashnix/features/skill_tree/presentation/providers/skill_tree_provider.dart';
import '../../../../core/services/crashlytics_service.dart';
import '../../../../core/l10n/app_strings.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final s = ref.watch(appStringsProvider);
    
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(s.settingsTitle, style: AppTypography.headlineMedium.copyWith(color: textColor)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textColor),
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
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle(s.preferencesSection, context).animate().fade().slideX(),
              const SizedBox(height: 12),
              _buildSettingsCard(
                context,
                children: [
                  _buildSwitchTile(
                    s.darkMode, 
                    Icons.dark_mode_rounded, 
                    settings.darkMode, 
                    (val) => notifier.toggleDarkMode(val),
                    context,
                  ),
                  _buildDivider(context),
                  _buildSwitchTile(
                    s.soundEffects, 
                    Icons.volume_up_rounded, 
                    settings.soundEnabled, 
                    (val) => notifier.toggleSound(val),
                    context,
                  ),
                  _buildDivider(context),
                  _buildSwitchTile(
                    s.hapticFeedback, 
                    Icons.vibration_rounded, 
                    settings.hapticsEnabled, 
                    (val) => notifier.toggleHaptics(val),
                    context,
                  ),
                  _buildDivider(context),
                  _buildListTile(
                    s.appLanguageTitle,
                    Icons.translate_rounded,
                    textColor,
                    context,
                    subtitle: s.appLanguageSubtitle,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      final newLang = settings.appLanguage == 'mr' ? 'en' : 'mr';
                      notifier.setAppLanguage(newLang);
                    },
                  ),
                ],
              ).animate().fade(delay: 100.ms).slideY(begin: 0.1),
              
              const SizedBox(height: 32),
              
              _buildSectionTitle(s.notificationsSection, context).animate().fade(delay: 200.ms).slideX(),
              const SizedBox(height: 12),
              _buildSettingsCard(
                context,
                children: [
                  _buildSwitchTile(
                    s.dailyReminders, 
                    Icons.notifications_active_rounded, 
                    settings.notificationsEnabled, 
                    (val) => notifier.toggleNotifications(val),
                    context,
                  ),
                ],
              ).animate().fade(delay: 300.ms).slideY(begin: 0.1),
              
              const SizedBox(height: 32),
              
              _buildSectionTitle(s.cloudBackupSection, context).animate().fade(delay: 350.ms).slideX(),
              const SizedBox(height: 12),
              _buildSettingsCard(
                context,
                children: [
                  _buildListTile(
                    s.backupProgressTitle,
                    Icons.cloud_upload_rounded,
                    AppColors.primaryGreen,
                    context,
                    subtitle: s.backupProgressSubtitle,
                    onTap: () async {
                      HapticFeedback.mediumImpact();
                      final scaffold = ScaffoldMessenger.of(context);
                      final success = await ProgressRepository().syncAllLocalProgressToCloud();
                      scaffold.showSnackBar(
                        SnackBar(
                          content: Text(success
                              ? s.backupSuccessSnack
                              : s.cloudSyncUpdated),
                          backgroundColor: const Color(0xFF10B981),
                        ),
                      );
                    },
                  ),
                  _buildDivider(context),
                  _buildListTile(
                    s.restoreProgressTitle,
                    Icons.cloud_download_rounded,
                    AppColors.blue,
                    context,
                    subtitle: s.restoreProgressSubtitle,
                    onTap: () async {
                      HapticFeedback.mediumImpact();
                      final scaffold = ScaffoldMessenger.of(context);
                      final success = await ProgressRepository().restoreProgressFromCloud();
                      await SyncService().pullProgress();
                      ref.invalidate(skillTreeProvider);
                      await ref.read(userStoreProvider.notifier).refreshProfile();
                      scaffold.showSnackBar(
                        SnackBar(
                          content: Text(success
                              ? s.restoreSuccessSnack
                              : s.progressUpToDate),
                          backgroundColor: const Color(0xFF3B82F6),
                        ),
                      );
                    },
                  ),
                ],
              ).animate().fade(delay: 400.ms).slideY(begin: 0.1),

              const SizedBox(height: 32),
              
              _buildSectionTitle(s.supportSection, context).animate().fade(delay: 450.ms).slideX(),
              const SizedBox(height: 12),
              _buildSettingsCard(
                context,
                children: [
                  _buildListTile(
                    s.reportQuestionTitle,
                    Icons.flag_rounded,
                    AppColors.red,
                    context,
                    subtitle: s.reportQuestionSubtitle,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.push('/report_question');
                    },
                  ),
                  _buildDivider(context),
                  _buildListTile(
                    s.reportBugTitle,
                    Icons.bug_report_rounded,
                    textColor,
                    context,
                    subtitle: s.reportBugSubtitle,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      _showBugReportFeedbackSheet(context, s);
                    },
                  ),
                  _buildDivider(context),
                  _buildListTile(
                    s.helpCenterTitle,
                    Icons.help_outline_rounded,
                    textColor,
                    context,
                    subtitle: s.helpCenterSubtitle,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      _showHelpCenterModal(context, s);
                    },
                  ),
                  _buildDivider(context),
                  _buildListTile(
                    s.appTourTitle,
                    Icons.explore_rounded,
                    const Color(0xFF58CC02),
                    context,
                    subtitle: s.appTourSubtitle,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.push('/walkthrough');
                    },
                  ),
                  _buildDivider(context),
                  _buildListTile(
                    s.testCrashlyticsTitle,
                    Icons.bug_report_outlined,
                    AppColors.orange,
                    context,
                    subtitle: s.testCrashlyticsSubtitle,
                    onTap: () {
                      HapticFeedback.heavyImpact();
                      _showTestCrashConfirmationDialog(context, s);
                    },
                  ),
                ],
              ).animate().fade(delay: 500.ms).slideY(begin: 0.1),
              
              const SizedBox(height: 32),

              _buildSectionTitle(s.legalSection, context).animate().fade(delay: 520.ms).slideX(),
              const SizedBox(height: 12),
              _buildSettingsCard(
                context,
                children: [
                  _buildListTile(
                    s.disclaimerTitle,
                    Icons.gavel_rounded,
                    const Color(0xFFEF4444),
                    context,
                    subtitle: s.disclaimerSubtitle,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.push('/disclaimer');
                    },
                  ),
                  _buildDivider(context),
                  _buildListTile(
                    s.privacyTitle,
                    Icons.security_rounded,
                    const Color(0xFF3B82F6),
                    context,
                    subtitle: s.privacySubtitle,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.push('/privacy');
                    },
                  ),
                  _buildDivider(context),
                  _buildListTile(
                    s.termsTitle,
                    Icons.description_rounded,
                    const Color(0xFF10B981),
                    context,
                    subtitle: s.termsSubtitle,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.push('/terms');
                    },
                  ),
                  _buildDivider(context),
                  _buildListTile(
                    s.licensesTitle,
                    Icons.code_rounded,
                    const Color(0xFF8B5CF6),
                    context,
                    subtitle: s.licensesSubtitle,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      showLicensePage(
                        context: context,
                        applicationName: 'Prashnix',
                        applicationVersion: '1.0.0',
                        applicationLegalese: '© 2026 Crexst Technologies',
                      );
                    },
                  ),
                ],
              ).animate().fade(delay: 540.ms).slideY(begin: 0.1),
              
              const SizedBox(height: 32),
              
              _buildSectionTitle(s.accountSection, context).animate().fade(delay: 550.ms).slideX(),
              const SizedBox(height: 12),
              _buildSettingsCard(
                context,
                children: [
                  _buildListTile(
                    s.logOut,
                    Icons.logout_rounded,
                    AppColors.warning,
                    context,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      _showLogoutConfirmationDialog(context, s);
                    },
                  ),
                  _buildDivider(context),
                  _buildListTile(s.deleteAccount, Icons.delete_forever_rounded, AppColors.error, context, onTap: () {
                    _showDeleteAccountDialog(context, ref, s);
                  }),
                ],
              ).animate().fade(delay: 700.ms).slideY(begin: 0.1),

              const SizedBox(height: 48),
              
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded, color: AppColors.primaryGreenDark, size: 20),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        s.poweredBy,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMedium.copyWith(
                          color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fade(delay: 800.ms),
              
              const SizedBox(height: 100), // Padding for floating nav bar
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsCard(BuildContext context, {required List<Widget> children}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.softCardShadow,
      ),
      child: Material(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: children,
        ),
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 1,
      color: isDark ? AppColors.borderDark : AppColors.borderLight,
      margin: const EdgeInsets.symmetric(horizontal: 16),
    );
  }

  Widget _buildSectionTitle(String title, BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: AppTypography.labelLarge.copyWith(
        color: AppColors.textMutedLight,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildSwitchTile(String title, IconData icon, bool value, ValueChanged<bool> onChanged, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.waterBlue.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.waterBlue, size: 24),
      ),
      title: Text(title, style: AppTypography.bodyLarge.copyWith(color: textColor, fontWeight: FontWeight.w600)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppColors.surfaceLight,
        activeTrackColor: AppColors.primaryGreen,
        inactiveThumbColor: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
        inactiveTrackColor: isDark ? AppColors.borderDark : AppColors.borderLight,
      ),
    );
  }

  Widget _buildListTile(
    String title,
    IconData icon,
    Color contentColor,
    BuildContext context, {
    required VoidCallback onTap,
    String? subtitle,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: contentColor.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: contentColor, size: 24),
      ),
      title: Text(title, style: AppTypography.bodyLarge.copyWith(color: contentColor, fontWeight: FontWeight.w600)),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: AppTypography.labelSmall.copyWith(
                color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
              ),
            )
          : null,
      trailing: Icon(Icons.chevron_right_rounded, color: isDark ? AppColors.borderDark : AppColors.borderLight),
      onTap: onTap,
    );
  }

  void _showDeleteAccountDialog(BuildContext context, WidgetRef ref, AppStrings s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.transparent,
        contentPadding: EdgeInsets.zero,
        content: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppColors.softCardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 48),
              ),
              const SizedBox(height: 24),
              Text(s.deleteAccountConfirmTitle, style: AppTypography.headlineMedium.copyWith(color: textColor, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text(
                s.deleteAccountConfirmDesc,
                style: AppTypography.bodyMedium.copyWith(color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(s.cancelCaps, style: AppTypography.labelLarge.copyWith(color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);

                        // Show deleting indicator overlay
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (loadingCtx) => PopScope(
                            canPop: false,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: bgColor,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const CircularProgressIndicator(color: AppColors.error),
                                    const SizedBox(height: 16),
                                    Text(s.deletingAccount, style: AppTypography.bodyMedium.copyWith(color: textColor)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );

                        try {
                          // Clear local database tables
                          await ProgressRepository().clearAllLocalUserData();
                          await ProgressRepository().saveLocalState('is_onboarded', '0');

                          // Execute server-side cascade account deletion and signout
                          await ref.read(authRepositoryProvider).deleteAccount();

                          if (context.mounted) {
                            Navigator.of(context, rootNavigator: true).pop(); // dismiss loading dialog
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  s.accountDeletedSnack,
                                  style: AppTypography.bodyMedium.copyWith(color: Colors.white),
                                ),
                                backgroundColor: AppColors.error,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            Navigator.of(context, rootNavigator: true).pop(); // dismiss loading dialog
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  s.failedToDeleteAccount(e),
                                  style: AppTypography.bodyMedium.copyWith(color: Colors.white),
                                ),
                                backgroundColor: AppColors.error,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            );
                          }
                        }
                      },
                      child: Text(s.deleteCaps, style: AppTypography.labelLarge.copyWith(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogoutConfirmationDialog(BuildContext context, AppStrings s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.transparent,
        contentPadding: EdgeInsets.zero,
        content: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppColors.softCardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.logout_rounded, color: AppColors.warning, size: 40),
              ),
              const SizedBox(height: 20),
              Text(s.logoutConfirmTitle, style: AppTypography.headlineMedium.copyWith(color: textColor, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text(
                s.logoutConfirmDesc,
                style: AppTypography.bodyMedium.copyWith(color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(s.cancelCaps, style: AppTypography.labelLarge.copyWith(color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.warning,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await ProgressRepository().saveLocalState('is_onboarded', '0');
                        await SupabaseConfig.client.auth.signOut();
                      },
                      child: Text(s.logOutCaps, style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTestCrashConfirmationDialog(BuildContext context, AppStrings s) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.orange, size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text(s.testCrashlyticsHeading, style: const TextStyle(fontWeight: FontWeight.bold))),
          ],
        ),
        content: Text(
          s.testCrashlyticsBody,
          style: const TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          OutlinedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await CrashlyticsService().testNonFatalError();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(s.nonFatalRecordedSnack),
                    backgroundColor: const Color(0xFF58CC02),
                  ),
                );
              }
            },
            child: Text(s.logNonFatal),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              CrashlyticsService().testCrash();
            },
            child: Text(s.forceCrash),
          ),
        ],
      ),
    );
  }

  void _showBugReportFeedbackSheet(BuildContext context, AppStrings s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final mutedColor = isDark ? Colors.white70 : const Color(0xFF64748B);

    final textController = TextEditingController();
    const enCategories = ['UI Bug', 'Question / Content', 'App Crash', 'Performance', 'Feature Idea'];
    final categories = s.bugCategories;
    int selectedCategoryIdx = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: AppColors.softCardShadow,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white24 : Colors.black12,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.skyBlue.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.bug_report_rounded, color: AppColors.skyBlue, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.bugSheetTitle,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.bugSheetSubtitle,
                                style: TextStyle(fontSize: 12, color: mutedColor),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      s.categoryLabel,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textColor),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(categories.length, (idx) {
                        final cat = categories[idx];
                        final isSelected = idx == selectedCategoryIdx;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          onSelected: (val) {
                            if (val) setSheetState(() => selectedCategoryIdx = idx);
                          },
                          selectedColor: AppColors.skyBlue.withValues(alpha: 0.25),
                          backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? AppColors.skyBlue : textColor,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      s.descriptionLabel,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textColor),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: textController,
                      maxLines: 4,
                      maxLength: 500,
                      style: TextStyle(color: textColor, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: s.descriptionHint,
                        hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 13),
                        filled: true,
                        fillColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                        counterStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 11),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.skyBlue, width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.skyBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        var text = textController.text.trim();
                        // Sanitize: strip script/HTML tags and normalize whitespace
                        text = text
                            .replaceAll(RegExp(r'<[^>]*>'), '')
                            .replaceAll(RegExp(r'[\r\n\t]+'), ' ')
                            .trim();

                        if (text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(s.enterDescFirst),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }

                        if (text.length > 500) {
                          text = text.substring(0, 500);
                        }

                        Navigator.pop(bottomSheetContext);
                        HapticFeedback.mediumImpact();

                        // Fire and forget to Supabase / offline log
                        try {
                          final user = SupabaseConfig.client.auth.currentUser;
                          await SupabaseConfig.client.from('user_feedback').insert({
                            'category': enCategories[selectedCategoryIdx],
                            'message': text,
                            'user_id': user?.id,
                            'created_at': DateTime.now().toIso8601String(),
                          });
                        } catch (_) {
                          // Offline fallback gracefully accepted
                        }

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  const Icon(Icons.check_circle_rounded, color: Colors.white),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(s.thankYouFeedback)),
                                ],
                              ),
                              backgroundColor: AppColors.primaryGreen,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          );
                        }
                      },
                      child: Text(s.submitFeedbackCaps, style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.8)),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ).whenComplete(() => textController.dispose());
  }

  void _showHelpCenterModal(BuildContext context, AppStrings s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final cardBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

    final faqs = s.helpFaqs;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) => Container(
        height: MediaQuery.of(context).size.height * 0.82,
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: AppColors.softCardShadow,
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.help_outline_rounded, color: AppColors.primaryGreen, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.helpCenterModalTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.helpCenterModalSubtitle,
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : const Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                itemCount: faqs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final faq = faqs[index];
                  return Material(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
                      ),
                      child: Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                        iconColor: AppColors.primaryGreen,
                        collapsedIconColor: isDark ? Colors.white54 : Colors.black45,
                        title: Text(
                          faq['q']!,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: Text(
                              faq['a']!,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? Colors.white70 : const Color(0xFF475569),
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  foregroundColor: textColor,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => Navigator.pop(bottomSheetContext),
                child: Text(s.closeCaps, style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
