import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/l10n/app_strings.dart';
import '../theme/prashnix_colors.dart';
import '../theme/prashnix_text_styles.dart';
import 'prashnix_audio_service.dart';

class PrashnixUnitHeader extends StatelessWidget {
  final int unitNumber;
  final String title;
  final String description;
  final Color? color;
  final bool isMarathi;
  final VoidCallback? onGuidebookTap;

  const PrashnixUnitHeader({
    super.key,
    this.unitNumber = 1,
    this.title = '',
    this.description = '',
    this.color,
    this.isMarathi = true,
    this.onGuidebookTap,
  });

  Color _getDarkerBevelColor(Color base) {
    final hsl = HSLColor.fromColor(base);
    return hsl.withLightness((hsl.lightness - 0.14).clamp(0.0, 1.0)).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final unitColor = color ?? PrashnixColors.green;
    final bevelColor = _getDarkerBevelColor(unitColor);
    final s = AppStrings(isMarathi: isMarathi);
    final localizedTitle = s.localizeCurriculumText(title, unitNumber: unitNumber);
    final localizedDesc = description.trim().isEmpty || description.contains('Master your skills')
        ? s.unitDefaultDescription
        : s.localizeCurriculumText(description, fallbackEn: s.unitDefaultDescription);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: unitColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          // Prashnix 3D bottom bevel
          BoxShadow(
            color: bevelColor,
            offset: const Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 16, 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Unit Tag Pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      s.unitTag(unitNumber),
                      style: const TextStyle(
                        fontFamily: PrashnixTextStyles.displayFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Title
                  Text(
                    localizedTitle,
                    style: const TextStyle(
                      fontFamily: PrashnixTextStyles.displayFont,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Description
                  Text(
                    localizedDesc,
                    style: TextStyle(
                      fontFamily: PrashnixTextStyles.bodyFont,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.88),
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Prashnix 3D Translucent Guidebook Button
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                PrashnixAudioService.playTap();
                onGuidebookTap?.call();
              },
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      offset: const Offset(0, 3),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.menu_book_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
