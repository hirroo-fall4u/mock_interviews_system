import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

/// Rounded square briefcase icon container matching the brand logo in screenshots.
class AppLogoBox extends StatelessWidget {
  const AppLogoBox({
    super.key,
    this.size = 44,
    this.iconSize = 22,
    this.borderRadius = 12,
  });

  final double size;
  final double iconSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Icon(
        Icons.work_outline_rounded,
        size: iconSize,
        color: AppColors.navyPrimary,
      ),
    );
  }
}

/// Top-left brand header used on Login and Sign Up screens.
class AppBrandHeader extends StatelessWidget {
  const AppBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        AppLogoBox(size: 42, iconSize: 21, borderRadius: 12),
        SizedBox(width: 12),
        Text(
          AppConstants.appName,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}
