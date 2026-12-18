import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../gamification/domain/models/league_tier.dart';
import '../providers/skill_tree_provider.dart';
import '../theme/prashnix_colors.dart';
import '../theme/prashnix_text_styles.dart';
import 'prashnix_audio_service.dart';

/// Top Bharti Rank & overall drill progress card matching Prashnix's 3D tactile style.
class PrashnixRankProgressCard extends StatefulWidget {
  final LeagueTier tier;
  final int completedDrills;
  final int totalDrills;
  final AppStrings strings;
  final VoidCallback onTap;

  const PrashnixRankProgressCard({
    super.key,
    required this.tier,
    required this.completedDrills,
    required this.totalDrills,
    required this.strings,
    required this.onTap,
  });

  @override
  State<PrashnixRankProgressCard> createState() => _PrashnixRankProgressCardState();
}

class _PrashnixRankProgressCardState extends State<PrashnixRankProgressCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final borderColor = isDark ? AppColors.borderDark : PrashnixColors.border;
    final shadowColor = isDark ? const Color(0xFF0E181D) : const Color(0xFFE2E5E9);
    final ratio = widget.totalDrills > 0
        ? (widget.completedDrills / widget.totalDrills).clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        HapticFeedback.selectionClick();
        PrashnixAudioService.playTap();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 2.0),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                offset: Offset(0, _isPressed ? 1 : 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: widget.tier.primaryColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: widget.tier.primaryColor.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      widget.tier.icon,
                      color: widget.tier.primaryColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.strings.bhartiRankEyebrow,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: PrashnixTextStyles.displayFont,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.tier.localizedName(widget.strings.isMarathi),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: PrashnixTextStyles.displayFont,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${widget.completedDrills}/${widget.totalDrills}',
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: PrashnixColors.greenDarkBevel,
                        ),
                      ),
                      Text(
                        widget.strings.drillsDoneLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.bodyFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      Container(
                        color: isDark ? AppColors.surfaceDimDark : const Color(0xFFECEFF3),
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.0, end: ratio),
                        duration: const Duration(milliseconds: 650),
                        curve: Curves.easeOutCubic,
                        builder: (context, animatedRatio, _) {
                          return FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: animatedRatio,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [PrashnixColors.green, PrashnixColors.yellow],
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.06, end: 0, curve: Curves.easeOut);
  }
}

/// Centered 3D beveled pill banner for each curriculum unit.
class PrashnixUnitPillHeader extends StatefulWidget {
  final int unitNumber;
  final String title;
  final int completedNodes;
  final int totalNodes;
  final Color unitColor;
  final AppStrings strings;
  final VoidCallback onTap;

  const PrashnixUnitPillHeader({
    super.key,
    required this.unitNumber,
    required this.title,
    required this.completedNodes,
    required this.totalNodes,
    required this.unitColor,
    required this.strings,
    required this.onTap,
  });

  @override
  State<PrashnixUnitPillHeader> createState() => _PrashnixUnitPillHeaderState();
}

class _PrashnixUnitPillHeaderState extends State<PrashnixUnitPillHeader> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bevelColor = _darken(widget.unitColor, 0.14);
    final localizedTitle = widget.strings.localizeCurriculumText(
      widget.title,
      unitNumber: widget.unitNumber,
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) {
            setState(() => _isPressed = false);
            HapticFeedback.lightImpact();
            PrashnixAudioService.playTap();
            widget.onTap();
          },
          onTapCancel: () => setState(() => _isPressed = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            transform: Matrix4.translationValues(0, _isPressed ? 2.5 : 0, 0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: widget.unitColor,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: bevelColor,
                  offset: Offset(0, _isPressed ? 1.5 : 4.0),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.flag_rounded, color: Colors.white, size: 17),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    widget.strings.unitPillHeading(widget.unitNumber, localizedTitle),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${widget.completedNodes}/${widget.totalNodes}',
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Alternating left/right checkpoint row connected along a central progress spine.
class PrashnixCheckpointTimelineRow extends StatefulWidget {
  final SkillNode node;
  final int checkpointNumber;
  final int rowIndex;
  final bool isLeftCard;
  final bool isFirstRow;
  final bool isLastRow;
  final bool prevCompleted;
  final Color unitColor;
  final AppStrings strings;
  final VoidCallback onTap;

  const PrashnixCheckpointTimelineRow({
    super.key,
    required this.node,
    required this.checkpointNumber,
    required this.rowIndex,
    required this.isLeftCard,
    required this.isFirstRow,
    required this.isLastRow,
    required this.prevCompleted,
    required this.unitColor,
    required this.strings,
    required this.onTap,
  });

  @override
  State<PrashnixCheckpointTimelineRow> createState() =>
      _PrashnixCheckpointTimelineRowState();
}

class _PrashnixCheckpointTimelineRowState extends State<PrashnixCheckpointTimelineRow> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = widget.node.status;
    final isCompleted = status == NodeStatus.completed;
    final isActive = status == NodeStatus.active;
    final isLocked = status == NodeStatus.locked;

    final trackGray = isDark ? AppColors.borderDark : PrashnixColors.border;
    final topLineColor = widget.isFirstRow
        ? Colors.transparent
        : (widget.prevCompleted || isCompleted || isActive ? widget.unitColor : trackGray);
    final bottomLineColor = widget.isLastRow
        ? trackGray
        : (isCompleted ? widget.unitColor : trackGray);

    final cardWidget = _buildCheckpointCard(
      context,
      isDark: isDark,
      isCompleted: isCompleted,
      isActive: isActive,
      isLocked: isLocked,
    );

    final oppositeWidget = _buildOppositeWidget(
      isDark: isDark,
      isCompleted: isCompleted,
      isActive: isActive,
    );

    final centerSpine = SizedBox(
      width: 52,
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: 4,
              decoration: BoxDecoration(
                color: topLineColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 2),
          _buildSpineNode(
            isDark: isDark,
            isCompleted: isCompleted,
            isActive: isActive,
            isLocked: isLocked,
          ),
          const SizedBox(height: 2),
          Expanded(
            child: Container(
              width: 4,
              decoration: BoxDecoration(
                color: bottomLineColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );

    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: widget.isLeftCard ? cardWidget : oppositeWidget,
                ),
              ),
            ),
            centerSpine,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: widget.isLeftCard ? oppositeWidget : cardWidget,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return rowContent
        .animate(delay: Duration(milliseconds: (widget.rowIndex * 55).clamp(0, 330)))
        .fadeIn(duration: 280.ms)
        .slideX(
          begin: widget.isLeftCard ? -0.05 : 0.05,
          end: 0,
          duration: 300.ms,
          curve: Curves.easeOutCubic,
        );
  }

  Widget _buildCheckpointCard(
    BuildContext context, {
    required bool isDark,
    required bool isCompleted,
    required bool isActive,
    required bool isLocked,
  }) {
    final totalLessons = widget.node.totalLessons > 0 ? widget.node.totalLessons : 1;
    final completedLessons = isCompleted
        ? totalLessons
        : widget.node.completedLessons.clamp(0, totalLessons);
    final progressRatio = (completedLessons / totalLessons).clamp(0.0, 1.0);

    final Color bgColor;
    final Color borderColor;
    final Color bevelColor;
    final Color badgeTextColor;
    final Color badgeBgColor;
    final String statusText;

    if (isActive) {
      bgColor = isDark
          ? Color.alphaBlend(widget.unitColor.withValues(alpha: 0.12), AppColors.surfaceDark)
          : Color.alphaBlend(widget.unitColor.withValues(alpha: 0.06), Colors.white);
      borderColor = widget.unitColor;
      bevelColor = _darken(widget.unitColor, 0.16);
      badgeTextColor = Colors.white;
      badgeBgColor = widget.unitColor;
      statusText = '${widget.strings.statusStartLabel} →';
    } else if (isCompleted) {
      bgColor = isDark ? AppColors.surfaceDark : Colors.white;
      borderColor = PrashnixColors.yellow;
      bevelColor = PrashnixColors.yellowShadow;
      badgeTextColor = const Color(0xFF926000);
      badgeBgColor = PrashnixColors.yellowLight;
      statusText = widget.strings.statusDoneLabel;
    } else {
      bgColor = isDark ? AppColors.surfaceDimDark.withValues(alpha: 0.72) : const Color(0xFFF6F7F9);
      borderColor = isDark ? AppColors.borderDark : PrashnixColors.border;
      bevelColor = isDark ? const Color(0xFF1A252B) : const Color(0xFFDDE1E6);
      badgeTextColor = isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary;
      badgeBgColor = Colors.transparent;
      statusText = widget.strings.statusLockedLabel;
    }

    final title = widget.strings.localizeCurriculumText(widget.node.title);

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.965 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: isActive ? 2.2 : 1.6),
            boxShadow: [
              BoxShadow(
                color: isLocked ? bevelColor.withValues(alpha: 0.65) : bevelColor,
                offset: Offset(0, _isPressed ? 1.0 : (isActive ? 3.5 : 2.5)),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    flex: 2,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.strings.checkpointCode(widget.checkpointNumber),
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    flex: 3,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: badgeBgColor == Colors.transparent
                              ? EdgeInsets.zero
                              : const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: badgeBgColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            statusText,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: PrashnixTextStyles.displayFont,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: badgeTextColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: PrashnixTextStyles.displayFont,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  height: 1.22,
                  color: isLocked
                      ? (isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary)
                      : (isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.strings.lessonsRatio(completedLessons, totalLessons),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: PrashnixTextStyles.bodyFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary,
                      ),
                    ),
                  ),
                  if (widget.node.isIncomplete && !isCompleted) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: PrashnixColors.yellow.withValues(alpha: isDark ? 0.2 : 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: PrashnixColors.yellowShadow.withValues(alpha: 0.45),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        widget.strings.incompleteNodeBadgeLabel,
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: PrashnixTextStyles.displayFont,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: isDark ? PrashnixColors.yellow : const Color(0xFF926000),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (!isLocked) ...[
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 5,
                    width: double.infinity,
                    child: Stack(
                      children: [
                        Container(
                          color: (isCompleted ? PrashnixColors.yellow : widget.unitColor)
                              .withValues(alpha: 0.2),
                        ),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: progressRatio,
                          child: Container(
                            color: isCompleted ? PrashnixColors.yellowShadow : widget.unitColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpineNode({
    required bool isDark,
    required bool isCompleted,
    required bool isActive,
    required bool isLocked,
  }) {
    final nodeSize = isActive ? 42.0 : 36.0;
    final topColor = isCompleted
        ? PrashnixColors.yellow
        : (isActive
            ? widget.unitColor
            : (isDark ? const Color(0xFF2B3A44) : const Color(0xFFE5E7EB)));
    final bevelColor = isCompleted
        ? PrashnixColors.yellowShadow
        : (isActive
            ? _darken(widget.unitColor, 0.16)
            : (isDark ? const Color(0xFF1E2830) : const Color(0xFFCBD5E1)));

    final iconData = isLocked
        ? Icons.lock_rounded
        : _resolveSubjectIcon(widget.node, isCompleted: isCompleted);

    final circle = GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: nodeSize,
        height: nodeSize,
        decoration: BoxDecoration(
          color: topColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: bevelColor,
              offset: const Offset(0, 3.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (!isLocked)
              Positioned(
                top: 4,
                left: nodeSize * 0.22,
                right: nodeSize * 0.22,
                height: 6,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            Icon(
              iconData,
              size: isActive ? 20 : 17,
              color: isLocked
                  ? (isDark ? const Color(0xFF6E828D) : const Color(0xFF94A3B8))
                  : Colors.white,
            ),
          ],
        ),
      ),
    );

    if (!isActive) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: circle,
      );
    }

    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _ActiveNodePulseHalo(color: widget.unitColor, size: 52),
          circle,
        ],
      ),
    );
  }

  Widget _buildOppositeWidget({
    required bool isDark,
    required bool isCompleted,
    required bool isActive,
  }) {
    if (isActive) {
      final mascotWidget = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: PrashnixColors.yellowLight,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: PrashnixColors.yellowShadow, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    size: 13,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.strings.mascotReady,
                    maxLines: 1,
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF7A4E00),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          GestureDetector(
            onTap: widget.onTap,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: widget.unitColor, width: 2.0),
                color: isDark ? AppColors.surfaceDark : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: _darken(widget.unitColor, 0.14).withValues(alpha: 0.45),
                    offset: const Offset(0, 3),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  'assets/mascot/mascot_morning.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(Icons.local_police_rounded, color: PrashnixColors.green, size: 28),
                  ),
                ),
              ),
            ),
          ),
        ],
      );

      return Align(
        alignment: widget.isLeftCard ? Alignment.centerLeft : Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: mascotWidget
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .moveY(begin: 0, end: -4, duration: 1400.ms, curve: Curves.easeInOut),
        ),
      );
    }

    if (isCompleted) {
      return Align(
        alignment: widget.isLeftCard ? Alignment.centerLeft : Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isDark
                  ? PrashnixColors.yellow.withValues(alpha: 0.16)
                  : PrashnixColors.yellowLight.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: PrashnixColors.yellowShadow.withValues(alpha: 0.55),
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.star_rounded,
                  size: 13,
                  color: isDark ? PrashnixColors.yellow : const Color(0xFF926000),
                ),
                const SizedBox(width: 4),
                Text(
                  widget.strings.masteredBadgeLabel,
                  style: TextStyle(
                    fontFamily: PrashnixTextStyles.displayFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isDark ? PrashnixColors.yellow : const Color(0xFF926000),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// Tactile 3D milestone gate banner rendered at the end of a unit.
class PrashnixMockGateCard extends StatefulWidget {
  final int unitNumber;
  final SkillNode milestoneNode;
  final AppStrings strings;
  final VoidCallback onTap;

  const PrashnixMockGateCard({
    super.key,
    required this.unitNumber,
    required this.milestoneNode,
    required this.strings,
    required this.onTap,
  });

  @override
  State<PrashnixMockGateCard> createState() => _PrashnixMockGateCardState();
}

class _PrashnixMockGateCardState extends State<PrashnixMockGateCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = widget.milestoneNode.status;
    final isUnlocked = status != NodeStatus.locked;
    final isCompleted = status == NodeStatus.completed;

    final bgColor = isCompleted || isUnlocked
        ? (isDark ? const Color(0xFF2D2512) : PrashnixColors.yellowLight)
        : (isDark ? AppColors.surfaceDark : Colors.white);
    final borderColor = isUnlocked
        ? PrashnixColors.yellow
        : (isDark ? AppColors.borderDark : PrashnixColors.border);
    final bevelColor = isUnlocked
        ? PrashnixColors.yellowShadow
        : (isDark ? const Color(0xFF182228) : const Color(0xFFDCDFE4));

    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) {
            setState(() => _isPressed = false);
            widget.onTap();
          },
          onTapCancel: () => setState(() => _isPressed = false),
          child: AnimatedScale(
            scale: _isPressed ? 0.97 : 1.0,
            duration: const Duration(milliseconds: 100),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor, width: isUnlocked ? 2.0 : 1.5),
                boxShadow: [
                  BoxShadow(
                    color: bevelColor,
                    offset: Offset(0, _isPressed ? 1.0 : 3.0),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isCompleted
                        ? Icons.verified_rounded
                        : (isUnlocked ? Icons.emoji_events_rounded : Icons.lock_outline_rounded),
                    size: 18,
                    color: isUnlocked
                        ? const Color(0xFFB47800)
                        : (isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.strings.unitMockGateTitle(widget.unitNumber),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: PrashnixTextStyles.displayFont,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppColors.textPrimaryDark : PrashnixColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: isUnlocked
                          ? PrashnixColors.yellow.withValues(alpha: 0.35)
                          : (isDark ? AppColors.surfaceDimDark : const Color(0xFFF1F3F5)),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isCompleted ? widget.strings.statusDoneLabel : '+100 XP',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontFamily: PrashnixTextStyles.displayFont,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: isUnlocked
                            ? const Color(0xFF926000)
                            : (isDark ? AppColors.textMutedDark : PrashnixColors.textSecondary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveNodePulseHalo extends StatefulWidget {
  final Color color;
  final double size;

  const _ActiveNodePulseHalo({required this.color, required this.size});

  @override
  State<_ActiveNodePulseHalo> createState() => _ActiveNodePulseHaloState();
}

class _ActiveNodePulseHaloState extends State<_ActiveNodePulseHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final scale = 0.78 + (0.42 * t);
        final opacity = (1.0 - t) * 0.42;
        return Transform.scale(
          scale: scale,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color.withValues(alpha: opacity),
            ),
          ),
        );
      },
    );
  }
}

Color _darken(Color base, double amount) {
  final hsl = HSLColor.fromColor(base);
  return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
}

IconData _resolveSubjectIcon(SkillNode node, {required bool isCompleted}) {
  if (isCompleted) return Icons.check_rounded;
  if (node.isIncomplete) return Icons.hourglass_bottom_rounded;
  final rawTitle = node.title;
  final lower = rawTitle.toLowerCase();
  if (lower.contains('marathi') || rawTitle.contains('मराठी') || lower.contains('grammar')) {
    return Icons.menu_book_rounded;
  }
  if (lower.contains('gk') ||
      lower.contains('maharashtra') ||
      rawTitle.contains('सामान्य ज्ञान') ||
      rawTitle.contains('भूगोल') ||
      lower.contains('geography')) {
    return Icons.location_on_rounded;
  }
  if (lower.contains('polity') ||
      lower.contains('history') ||
      rawTitle.contains('राज्यशास्त्र') ||
      rawTitle.contains('इतिहास')) {
    return Icons.account_balance_rounded;
  }
  if (lower.contains('math') ||
      lower.contains('ankganit') ||
      rawTitle.contains('गणित') ||
      rawTitle.contains('अंकगणित')) {
    return Icons.calculate_rounded;
  }
  if (lower.contains('reason') ||
      lower.contains('buddhimatta') ||
      rawTitle.contains('बुद्धिमत्ता')) {
    return Icons.psychology_rounded;
  }
  if (rawTitle.contains('संच') || lower.contains('set')) {
    return Icons.auto_awesome_rounded;
  }
  return Icons.star_rounded;
}

