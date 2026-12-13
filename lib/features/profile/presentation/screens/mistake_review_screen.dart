import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/models/mistake_item_model.dart';
import '../../../../core/models/question_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/state/user_state.dart';
import '../../../../core/widgets/prashnix_3d_action_button.dart';
import '../../../skill_tree/data/repositories/sync_service.dart';
import '../../../skill_tree/presentation/theme/prashnix_colors.dart';
import '../providers/mistake_provider.dart';
import '../providers/settings_provider.dart';
import '../../../../core/l10n/app_strings.dart';
import '../widgets/mistake_card.dart';
import 'retry_sprint_screen.dart';

class MistakeReviewScreen extends ConsumerStatefulWidget {
  final int initialTab; // 0: कच्चे विषय (Heatmap), 1: सर्व चुका (Mistakes Bank)

  const MistakeReviewScreen({super.key, this.initialTab = 1});

  @override
  ConsumerState<MistakeReviewScreen> createState() => _MistakeReviewScreenState();
}

class _MistakeReviewScreenState extends ConsumerState<MistakeReviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(mistakeProvider.notifier).loadMistakes();
    });
  }

  void _startSprint({List<QuestionModel>? customQuestions, int count = 5}) {
    if (ref.read(settingsProvider).hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    final state = ref.read(mistakeProvider);
    final pool = customQuestions ?? state.filteredMistakes.map((m) => m.question).toList();
    if (pool.isEmpty) return;

    // Prioritize questions with highest mistake counts so most failed questions come first
    final sortedPool = List<MistakeItemModel>.from(state.filteredMistakes)
      ..sort((a, b) => b.mistake.mistakeCount.compareTo(a.mistake.mistakeCount));

    final rawQuestions = customQuestions ?? sortedPool.map((m) => m.question).toList();
    final uniqueSprintQuestions = <QuestionModel>[];
    final seenIds = <String>{};
    final seenTexts = <String>{};

    for (final q in rawQuestions) {
      final idKey = q.id ?? '';
      final textKey = q.questionText.trim().toLowerCase();

      if (idKey.isNotEmpty && seenIds.contains(idKey)) continue;
      if (textKey.isNotEmpty && seenTexts.contains(textKey)) continue;

      if (idKey.isNotEmpty) seenIds.add(idKey);
      if (textKey.isNotEmpty) seenTexts.add(textKey);
      uniqueSprintQuestions.add(q);

      if (uniqueSprintQuestions.length >= count) break;
    }

    if (uniqueSprintQuestions.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RetrySprintScreen(initialQuestions: uniqueSprintQuestions),
      ),
    ).then((_) {
      ref.read(mistakeProvider.notifier).loadMistakes();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mistakeProvider);
    final notifier = ref.read(mistakeProvider.notifier);
    final userState = ref.watch(userStoreProvider);
    final s = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sprintCount = state.filteredMistakes.length > 5 ? 5 : state.filteredMistakes.length;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0.5,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: PrashnixColors.red.withValues(alpha: 0.12),
              ),
              child: const Icon(
                Icons.replay_rounded,
                color: PrashnixColors.red,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.mistakeBank,
                  style: AppTextStyles.h2.copyWith(
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  !state.isLoading ? s.mistakesToFix(state.mistakes.length) : s.loadingData,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Hearts refill indicator badge in AppBar
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: PrashnixColors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: PrashnixColors.red.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('❤️', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 6),
                Text(
                  '${userState.heartCount}/5',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: PrashnixColors.red,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            if (ref.read(settingsProvider).hapticsEnabled) {
              HapticFeedback.mediumImpact();
            }
            await Future.wait([
              ref.read(userStoreProvider.notifier).refreshProfile(),
              SyncService().pullProgress(),
            ]);
            await notifier.loadMistakes();
          },
          color: PrashnixColors.green,
          backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          displacement: 40,
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator(color: PrashnixColors.green))
              : Stack(
                  children: [
                    CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        if (state.mistakes.isNotEmpty) ...[
                          // Filter Chips Bar
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: 52,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                itemCount: state.availableFilters.length,
                                itemBuilder: (context, index) {
                                  final filter = state.availableFilters[index];
                                  final isActive = filter == state.activeFilter;

                                  // Calculate count for this filter
                                  final count = filter == 'All'
                                      ? state.mistakes.length
                                      : state.mistakes.where((m) => m.question.formattedSubject == filter).length;
                                  final displayFilter = filter == 'All' ? s.allLabel : s.localizeSubject(filter);

                                  return GestureDetector(
                                    onTap: () {
                                      if (ref.read(settingsProvider).hapticsEnabled) {
                                        HapticFeedback.selectionClick();
                                      }
                                      notifier.setFilter(filter);
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: isActive
                                            ? PrashnixColors.green
                                            : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: isActive
                                              ? PrashnixColors.greenDarkBevel
                                              : (isDark ? AppColors.borderDark : AppColors.borderLight),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Text(
                                        '$displayFilter ($count)',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: isActive
                                              ? Colors.white
                                              : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                                          fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],

                        // List of Mistake Cards
                        if (state.filteredMistakes.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _buildEmptyState(context),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), // Clean padding so last card clears the 3D button & nav bar
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  return MistakeCard(item: state.filteredMistakes[index]);
                                },
                                childCount: state.filteredMistakes.length,
                              ),
                            ),
                          ),
                      ],
                    ),

                    // Docked 3D Prashnix Action Button (Above Floating Nav Bar)
                    if (state.filteredMistakes.isNotEmpty)
                      Positioned(
                        bottom: 12, // Sits cleanly above the floating navbar
                        left: 20,
                        right: 20,
                        child: Prashnix3DActionButton(
                          text: s.quickSprintCaps(sprintCount),
                          icon: Icons.bolt_rounded,
                          onTap: () => _startSprint(count: 5),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: PrashnixColors.green.withValues(alpha: 0.15),
              ),
              child: const Icon(Icons.check_rounded, color: PrashnixColors.greenDarkBevel, size: 64),
            ).animate(onPlay: (c) => c.repeat(reverse: true))
             .scale(begin: const Offset(1, 1), end: const Offset(1.05, 1.05), duration: 2.seconds),
            const SizedBox(height: 24),
            Text(
              s.flawlessTitle,
              style: AppTextStyles.h1.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              s.flawlessSubtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              s.pullDownRefresh,
              style: AppTextStyles.caption.copyWith(
                color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
