import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Rounded-square Page to Voice brand mark seen across auth, dashboard, and admin views.
class AppBrandLogo extends StatelessWidget {
  const AppBrandLogo({
    super.key,
    this.size = 54,
    this.badgeIcon,
    this.icon = Icons.menu_book_rounded,
  });

  final double size;
  final IconData? badgeIcon;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = size * 0.28;
    final iconSize = size * 0.50;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(radius),
            border: palette.isDark
                ? Border.all(color: palette.primarySoftBorder)
                : null,
            boxShadow: [
              BoxShadow(
                color: palette.primaryShadow,
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              icon,
              color: Colors.white,
              size: iconSize,
            ),
          ),
        ),
        if (badgeIcon != null)
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              width: size * 0.42,
              height: size * 0.42,
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                shape: BoxShape.circle,
                border: Border.all(color: palette.background, width: 2),
              ),
              child: Icon(
                badgeIcon,
                color: Colors.white,
                size: size * 0.22,
              ),
            ),
          ),
      ],
    );
  }
}
