import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/app_theme.dart';
import 'app_brand_logo.dart';
import 'auth_widgets.dart';

/// Shared 3-tab bottom navigation bar for Home Dashboard, Books Library, and User Settings.
class UserBottomNavBar extends StatelessWidget {
  const UserBottomNavBar({
    super.key,
    required this.activeIndex,
  });

  final int activeIndex;

  void _navigateToTab(BuildContext context, int index) {
    if (index == activeIndex) {
      return;
    }
    final targetRoute = switch (index) {
      0 => AppRoutes.homeDashboard,
      1 => AppRoutes.booksLibrary,
      _ => AppRoutes.userSettings,
    };
    Navigator.of(context).pushReplacementNamed(targetRoute);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxMobileWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _UserNavItem(
                    icon: Icons.home_outlined,
                    label: 'Home',
                    selected: activeIndex == 0,
                    onTap: () => _navigateToTab(context, 0),
                  ),
                  _UserNavItem(
                    icon: Icons.menu_book_outlined,
                    label: 'Books',
                    selected: activeIndex == 1,
                    onTap: () => _navigateToTab(context, 1),
                  ),
                  _UserNavItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    selected: activeIndex == 2,
                    onTap: () => _navigateToTab(context, 2),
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

class _UserNavItem extends StatelessWidget {
  const _UserNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.primary : palette.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? palette.infoSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared primary app bar used on Home Dashboard, Books Library, and User Settings.
class UserBrandTopBar extends StatelessWidget {
  const UserBrandTopBar({
    super.key,
    required this.subtitle,
    this.onSearchTap,
    this.onProfileTap,
  });

  final String subtitle;
  final VoidCallback? onSearchTap;
  final VoidCallback? onProfileTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      children: [
        const AppBrandLogo(size: 36),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Page to Voice',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                  ),
            ),
          ],
        ),
        const Spacer(),
        IconButton(
          onPressed: onSearchTap ??
              () {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('No documents available to search yet.'),
                    ),
                  );
              },
          icon: Icon(
            Icons.search_rounded,
            color: palette.textSecondary,
            size: 23,
          ),
          tooltip: 'Search',
        ),
        const SizedBox(width: 4),
        InkWell(
          onTap: onProfileTap ??
              () {
                Navigator.of(context)
                    .pushReplacementNamed(AppRoutes.userSettings);
              },
          customBorder: const CircleBorder(),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: palette.primaryButton,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: Colors.white,
              size: 19,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared sub-page header with back button, brand icon, title, overflow menu, and profile icon.
class UserSubPageTopBar extends StatelessWidget {
  const UserSubPageTopBar({
    super.key,
    required this.title,
    this.onBackTap,
    this.onMoreTap,
  });

  final String title;
  final VoidCallback? onBackTap;
  final VoidCallback? onMoreTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      children: [
        IconButton(
          onPressed: onBackTap ?? () => Navigator.of(context).pop(),
          icon: Icon(
            Icons.arrow_back_rounded,
            color: palette.textPrimary,
            size: 22,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          tooltip: 'Back',
        ),
        const SizedBox(width: 6),
        const AppBrandLogo(size: 32),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        IconButton(
          onPressed: onMoreTap ??
              () {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('More options require a loaded document.'),
                    ),
                  );
              },
          icon: Icon(
            Icons.more_vert_rounded,
            color: palette.textSecondary,
            size: 21,
          ),
          tooltip: 'More options',
        ),
        InkWell(
          onTap: () {
            Navigator.of(context).pushNamed(AppRoutes.userSettings);
          },
          customBorder: const CircleBorder(),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: palette.primaryButton,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
      ],
    );
  }
}

/// Reusable empty-state card used across Dashboard, Library, Book Details, Player, and Admin screens.
class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.extraContent,
    this.action,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.xl,
      vertical: AppSpacing.xxl,
    ),
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? extraContent;
  final Widget? action;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return SurfaceCard(
      padding: padding,
      borderRadius: AppRadii.xl,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: palette.infoSoft,
              shape: BoxShape.circle,
              border: Border.all(color: palette.infoBorder),
            ),
            child: Icon(icon, size: 26, color: palette.primary),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            style: textTheme.titleLarge?.copyWith(fontSize: 17),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: textTheme.bodyMedium?.copyWith(fontSize: 13.5),
            textAlign: TextAlign.center,
          ),
          if (extraContent != null) ...[
            const SizedBox(height: AppSpacing.lg),
            extraContent!,
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Shared Light Mode / Dark Mode segmented toggle used in User Settings and Admin Settings.
class ThemeModeSegmentedToggle extends StatelessWidget {
  const ThemeModeSegmentedToggle({
    super.key,
    required this.isDarkMode,
    required this.onChanged,
  });

  final bool isDarkMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.inputFill,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentOption(
              icon: Icons.wb_sunny_outlined,
              label: 'Light Mode',
              selected: !isDarkMode,
              onTap: () => onChanged(false),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentOption(
              icon: Icons.nightlight_outlined,
              label: 'Dark Mode',
              selected: isDarkMode,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: selected ? palette.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: selected
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  border: Border.all(color: palette.border),
                )
              : null,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? palette.primary : palette.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? palette.primary : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared playback speed pill selector used in Chapter Summary & Player and User Settings.
class PlaybackSpeedSelector extends StatelessWidget {
  const PlaybackSpeedSelector({
    super.key,
    required this.selectedSpeed,
    required this.onSelected,
  });

  final String selectedSpeed;
  final ValueChanged<String> onSelected;

  static const List<String> speeds = ['0.75x', '1.0x', '1.25x', '1.5x', '2.0x'];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: speeds.map((speed) {
        final isSelected = speed == selectedSpeed;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.5),
            child: InkWell(
              onTap: () => onSelected(speed),
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected ? palette.primaryButton : palette.inputFill,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(
                    color: isSelected ? palette.primaryButton : palette.border,
                  ),
                ),
                child: Text(
                  speed,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : palette.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Shared System Admin navigation drawer matching Frames 10-12 in Figma.
class AdminNavigationDrawer extends StatelessWidget {
  const AdminNavigationDrawer({
    super.key,
    required this.activeRoute,
  });

  final String activeRoute;

  void _navigate(BuildContext context, String route) {
    Navigator.of(context).pop();
    if (route == activeRoute) {
      return;
    }
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Drawer(
      backgroundColor: palette.surface,
      width: 268,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
              child: Row(
                children: [
                  const AppBrandLogo(
                    size: 38,
                    icon: Icons.admin_panel_settings_outlined,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'System Admin',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Page to Voice Control',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: palette.divider),
            const SizedBox(height: 12),
            _DrawerNavTile(
              icon: Icons.dashboard_outlined,
              label: 'Dashboard',
              selected: activeRoute == AppRoutes.adminDashboard,
              onTap: () => _navigate(context, AppRoutes.adminDashboard),
            ),
            _DrawerNavTile(
              icon: Icons.people_outline_rounded,
              label: 'User Management',
              selected: activeRoute == AppRoutes.userManagement,
              onTap: () => _navigate(context, AppRoutes.userManagement),
            ),
            _DrawerNavTile(
              icon: Icons.settings_outlined,
              label: 'Admin Settings',
              selected: activeRoute == AppRoutes.adminSettings,
              onTap: () => _navigate(context, AppRoutes.adminSettings),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Divider(height: 1, color: palette.divider),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                'SWITCH VIEW',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: palette.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 8),
            _DrawerNavTile(
              icon: Icons.smartphone_outlined,
              label: 'Back to App',
              selected: false,
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.login,
                  (route) => false,
                );
              },
            ),
            const Spacer(),
            Divider(height: 1, color: palette.divider),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'v2.4.0 Engine',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: palette.textMuted,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 8,
                        color: palette.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Online',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: palette.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  const _DrawerNavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: selected ? palette.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? palette.primary : palette.textSecondary,
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? palette.primary : palette.textPrimary,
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
