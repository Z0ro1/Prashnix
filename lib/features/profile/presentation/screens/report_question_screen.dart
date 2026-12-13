import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../skill_tree/presentation/theme/prashnix_colors.dart';
import '../providers/report_question_provider.dart';
import '../../../../core/l10n/app_strings.dart';

class ReportQuestionScreen extends ConsumerStatefulWidget {
  final String? initialQuestionId;

  const ReportQuestionScreen({
    super.key,
    this.initialQuestionId,
  });

  @override
  ConsumerState<ReportQuestionScreen> createState() => _ReportQuestionScreenState();
}

class _ReportQuestionScreenState extends ConsumerState<ReportQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _questionIdController;
  late final TextEditingController _reasonDetailsController;
  late final TextEditingController _suggestedAnswerController;

  String _selectedCategory = 'wrong_answer';

  static final List<Map<String, dynamic>> _reportCategories = [
    {
      'id': 'wrong_answer',
      'label': 'Wrong Answer Marked',
      'icon': Icons.highlight_off_rounded,
      'color': PrashnixColors.red,
      'description': 'The marked correct answer is wrong',
    },
    {
      'id': 'factual_error',
      'label': 'Factual / Content Error',
      'icon': Icons.warning_amber_rounded,
      'color': PrashnixColors.orange,
      'description': 'Question contains factually incorrect data',
    },
    {
      'id': 'typo_grammar',
      'label': 'Typo or Grammar Issue',
      'icon': Icons.spellcheck_rounded,
      'color': PrashnixColors.blue,
      'description': 'Spelling mistake, formatting, or translation bug',
    },
    {
      'id': 'ambiguous_question',
      'label': 'Ambiguous or Confusing',
      'icon': Icons.help_outline_rounded,
      'color': const Color(0xFF8B5CF6),
      'description': 'Question wording has multiple interpretations',
    },
    {
      'id': 'incomplete_explanation',
      'label': 'Missing / Weak Explanation',
      'icon': Icons.menu_book_rounded,
      'color': const Color(0xFF0EA5E9),
      'description': 'Solution lacks detailed mathematical steps or logic',
    },
    {
      'id': 'other',
      'label': 'Other Issue',
      'icon': Icons.chat_bubble_outline_rounded,
      'color': const Color(0xFF64748B),
      'description': 'Any other problem with question or options',
    },
  ];

  @override
  void initState() {
    super.initState();
    _questionIdController = TextEditingController(text: widget.initialQuestionId ?? '');
    _reasonDetailsController = TextEditingController();
    _suggestedAnswerController = TextEditingController();

    // Trigger rate limit check on load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(reportQuestionProvider.notifier).checkRateLimit();
    });
  }

  @override
  void dispose() {
    _questionIdController.dispose();
    _reasonDetailsController.dispose();
    _suggestedAnswerController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final s = ref.read(appStringsProvider);
    HapticFeedback.lightImpact();
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.trim().isNotEmpty) {
      var text = data.text!.trim();
      if (text.startsWith('#')) text = text.substring(1);
      setState(() {
        _questionIdController.text = text;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            content: Text(s.pastedClipboardSnack(text)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _handleSubmit() async {
    final s = ref.read(appStringsProvider);
    HapticFeedback.mediumImpact();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final notifier = ref.read(reportQuestionProvider.notifier);
    final success = await notifier.submitReport(
      questionId: _questionIdController.text.trim(),
      reasonCategory: _selectedCategory,
      reasonDetails: _reasonDetailsController.text.trim(),
      suggestedAnswer: _suggestedAnswerController.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      _showSuccessDialog();
    } else {
      final error = ref.read(reportQuestionProvider).errorMessage ?? s.failedSubmitReport;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: AppColors.error,
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Text(error, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
            ],
          ),
        ),
      );
    }
  }

  void _showSuccessDialog() {
    final s = ref.read(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 24,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PrashnixColors.green.withValues(alpha: 0.15),
                  border: Border.all(color: PrashnixColors.green, width: 2),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: PrashnixColors.green,
                  size: 42,
                ),
              ).animate().scale(curve: Curves.elasticOut, duration: 600.ms),
              const SizedBox(height: 18),
              Text(
                s.reportSubmittedTitle,
                style: AppTypography.headlineSmall.copyWith(
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                s.reportSubmittedDesc(_questionIdController.text.trim()),
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.textMutedDark : AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PrashnixColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: Text(
                    s.doneCaps,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 1.0),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final state = ref.watch(reportQuestionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final cardColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final mutedColor = isDark ? AppColors.textMutedDark : AppColors.textMutedLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          s.reportAQuestion,
          style: AppTypography.headlineMedium.copyWith(
            color: textColor,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        backgroundColor: cardColor,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.08),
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
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            physics: const BouncingScrollPhysics(),
            children: [
              // Header Helper Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                        : [const Color(0xFFF0FDF4), const Color(0xFFDCFCE7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFBBF7D0),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: PrashnixColors.green.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.verified_user_rounded, color: PrashnixColors.green, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.academicQaTitle,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : const Color(0xFF166534),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.academicQaDesc,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF15803D),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate().fade().slideY(begin: 0.08),

              // Rate Limit & Security Alert Banner (if applicable)
              if (state.isInCooldown) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer_rounded, color: AppColors.warning, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.cooldownActiveMsg(state.cooldownSecondsRemaining),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? const Color(0xFFFDBA74) : const Color(0xFFC2410C),
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate().fade().slideY(begin: -0.1),
              ],

              if (state.isDailyLimitReached) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.block_rounded, color: AppColors.error, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.dailyReportLimitBanner,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // ── Section 1: Question ID ──────────────────────────────────────
              _buildSectionHeader(s.sectionQuestionId, isDark),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                  boxShadow: AppColors.softCardShadow,
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _questionIdController,
                            maxLength: 50,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'monospace',
                              letterSpacing: 1.1,
                              color: textColor,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              isDense: true,
                              hintText: s.questionIdHint,
                              hintStyle: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.normal,
                                fontFamily: 'sans-serif',
                                color: mutedColor,
                              ),
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(right: 8),
                                child: Text(
                                  '#',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: PrashnixColors.green,
                                  ),
                                ),
                              ),
                              prefixIconConstraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                              border: InputBorder.none,
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return s.questionIdEmptyErr;
                              }
                              final clean = val.replaceAll('#', '').trim();
                              if (clean.length < 3) {
                                return s.questionIdShortErr;
                              }
                              return null;
                            },
                          ),
                        ),
                        InkWell(
                          onTap: _pasteFromClipboard,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: PrashnixColors.green.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.paste_rounded, size: 14, color: PrashnixColors.green),
                                const SizedBox(width: 4),
                                Text(
                                  s.pasteLabel,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: PrashnixColors.green,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.questionIdTip,
                      style: TextStyle(fontSize: 11.5, color: mutedColor),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Section 2: Reason Category ──────────────────────────────────
              _buildSectionHeader(s.sectionReportReason, isDark),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                  boxShadow: AppColors.softCardShadow,
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: _reportCategories.map((cat) {
                    final catId = cat['id'] as String;
                    final isSelected = _selectedCategory == catId;
                    final Color catColor = cat['color'] as Color;
                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedCategory = catId);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? catColor.withValues(alpha: isDark ? 0.2 : 0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? catColor : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: catColor.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(cat['icon'] as IconData, color: catColor, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.reportCategoryTitle(catId),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                      color: isSelected ? (isDark ? Colors.white : catColor) : textColor,
                                    ),
                                  ),
                                  Text(
                                    s.reportCategoryDesc(catId),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: mutedColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected ? catColor : mutedColor.withValues(alpha: 0.5),
                                  width: 2,
                                ),
                                color: isSelected ? catColor : Colors.transparent,
                              ),
                              child: isSelected
                                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 18),

              // ── Section 2b: Detailed Explanation ───────────────────────────
              _buildSectionHeader(s.sectionExplanationDetails, isDark),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                  boxShadow: AppColors.softCardShadow,
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _reasonDetailsController,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 500,
                      style: TextStyle(fontSize: 14, color: textColor),
                      decoration: InputDecoration(
                        hintText: s.explanationDetailsHint,
                        hintStyle: TextStyle(fontSize: 13, color: mutedColor, height: 1.4),
                        border: InputBorder.none,
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return s.explanationDetailsEmptyErr;
                        }
                        if (val.trim().length < 10) {
                          return s.explanationDetailsShortErr;
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Section 3: Suggested Correct Answer ────────────────────────
              _buildSectionHeader(s.sectionSuggestedAnswer, isDark),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                  boxShadow: AppColors.softCardShadow,
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _suggestedAnswerController,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 300,
                      style: TextStyle(fontSize: 14, color: textColor),
                      decoration: InputDecoration(
                        hintText: s.suggestedAnswerHint,
                        hintStyle: TextStyle(fontSize: 13, color: mutedColor, height: 1.4),
                        border: InputBorder.none,
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return s.suggestedAnswerEmptyErr;
                        }
                        if (val.trim().length < 2) {
                          return s.suggestedAnswerShortErr;
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Rate Limit Daily Summary Footer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s.dailySubmissionQuota,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: mutedColor),
                  ),
                  Text(
                    s.dailyReportsUsed(state.dailyReportsCount),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: state.isDailyLimitReached ? AppColors.error : PrashnixColors.green,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── 3D Prashnix Action Button ─────────────────────────────────
              _buildSubmitButton(state, isDark, s),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
      ),
    );
  }

  Widget _buildSubmitButton(ReportQuestionState state, bool isDark, AppStrings s) {
    final isDisabled = !state.canSubmit;

    return GestureDetector(
      onTap: isDisabled ? null : _handleSubmit,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 56,
        decoration: BoxDecoration(
          color: isDisabled
              ? (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1))
              : PrashnixColors.green,
          borderRadius: BorderRadius.circular(18),
          boxShadow: isDisabled
              ? []
              : [
                  BoxShadow(
                    color: PrashnixColors.greenDarkBevel.withValues(alpha: 0.8),
                    offset: const Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Center(
          child: state.isSubmitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      state.isInCooldown ? Icons.hourglass_top_rounded : Icons.flag_rounded,
                      color: isDisabled ? Colors.white70 : Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      state.isInCooldown
                          ? s.waitCooldownCaps(state.cooldownSecondsRemaining)
                          : (state.isDailyLimitReached ? s.dailyLimitReachedCaps : s.submitReportCaps),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        color: isDisabled ? Colors.white70 : Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
