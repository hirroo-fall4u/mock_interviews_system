import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Green or warm-amber pill displaying a score out of 10.
class ScoreBadge extends StatelessWidget {
  const ScoreBadge({
    super.key,
    required this.score,
    this.spacedSlash = false,
  });

  final double score;
  final bool spacedSlash;

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color fgColor;
    if (score >= 7.5) {
      bgColor = AppColors.successBg;
      fgColor = AppColors.successText;
    } else if (score >= 5.0) {
      bgColor = AppColors.warningBg;
      fgColor = AppColors.warningText;
    } else {
      bgColor = AppColors.errorBg;
      fgColor = AppColors.errorText;
    }

    final formatted = score.toStringAsFixed(1);
    final label = spacedSlash ? '$formatted / 10' : '$formatted/10';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: fgColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
