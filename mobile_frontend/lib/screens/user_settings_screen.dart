import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/app_brand_logo.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/navigation_widgets.dart';

/// Screen 9: User Settings matching the Figma sections, controls, and bottom nav.
class UserSettingsScreen extends StatefulWidget {
  const UserSettingsScreen({super.key});

  @override
  State<UserSettingsScreen> createState() => _UserSettingsScreenState();
}

class _UserSettingsScreenState extends State<UserSettingsScreen> {
  bool _fallbackDarkMode = false;
  String _defaultSpeed = '1.0x';
  bool _followVoice = true;
  bool _continuousPlayback = true;

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final themeController = ThemeControllerScope.maybeOf(context);
    final isDarkMode = themeController?.isDarkMode ?? _fallbackDarkMode;

    return ResponsiveMobileScaffold(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontalPadding,
        AppSpacing.md,
        AppSpacing.screenHorizontalPadding,
        AppSpacing.xl,
      ),
      bottomNavigationBar: const UserBottomNavBar(activeIndex: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const UserBrandTopBar(subtitle: 'User Settings'),
          const SizedBox(height: AppSpacing.xl),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Settings',
                      style: textTheme.headlineSmall?.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Preferences & Account Configuration',
                      style: textTheme.bodyMedium?.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(color: palette.primarySoftBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: palette.primaryButton,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text(
                          'PV',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Standard',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: palette.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderRadius: AppRadii.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionCardTitle(
                  icon: Icons.palette_outlined,
                  title: 'Appearance',
                ),
                const SizedBox(height: AppSpacing.md),
                ThemeModeSegmentedToggle(
                  isDarkMode: isDarkMode,
                  onChanged: (dark) {
                    if (themeController != null) {
                      themeController.setDarkMode(dark);
                    } else {
                      setState(() {
                        _fallbackDarkMode = dark;
                      });
                    }
                    _showFeedback(
                      dark ? 'Dark Mode enabled.' : 'Light Mode enabled.',
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderRadius: AppRadii.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionCardTitle(
                  icon: Icons.headphones_outlined,
                  title: 'Listening Preferences',
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Default Playback Speed',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    SoftPillBadge(
                      label: '$_defaultSpeed Active',
                      fontSize: 11,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                PlaybackSpeedSelector(
                  selectedSpeed: _defaultSpeed,
                  onSelected: (speed) {
                    setState(() {
                      _defaultSpeed = speed;
                    });
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: palette.divider),
                ),
                _SettingsToggleRow(
                  title: 'Follow Voice',
                  subtitle: 'Auto-scroll to currently spoken sentence',
                  value: _followVoice,
                  onChanged: (value) {
                    setState(() {
                      _followVoice = value;
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                _SettingsToggleRow(
                  title: 'Continuous Playback',
                  subtitle: 'Continue playback to the next chapter',
                  value: _continuousPlayback,
                  onChanged: (value) {
                    setState(() {
                      _continuousPlayback = value;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderRadius: AppRadii.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionCardTitle(
                  icon: Icons.storage_outlined,
                  title: 'Storage & Cache',
                ),
                const SizedBox(height: AppSpacing.md),
                InkWell(
                  onTap: () => _showFeedback('No offline downloads cached yet.'),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Manage Downloads',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Offline voice syntheses & cached chapters',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SoftPillBadge(
                          label: '0 MB used',
                          backgroundColor: palette.infoSoft,
                          borderColor: palette.infoBorder,
                          foregroundColor: palette.primary,
                          fontSize: 11,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: palette.textMuted,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
                Divider(height: 16, color: palette.divider),
                InkWell(
                  onTap: () => _showFeedback(
                    'Listening history is already empty (frontend only).',
                  ),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: palette.danger,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Clear Listening History',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.danger,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Reset playback positions and recents',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 19,
                          color: palette.danger,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderRadius: AppRadii.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AppBrandLogo(size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Page to Voice',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            'v2.4.0 (Build 384)',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SoftPillBadge(
                      label: 'Up to date',
                      fontSize: 11,
                      padding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'An intelligent platform for turning documents into full or summarized audiobooks with synchronized natural speech.',
                  style: TextStyle(
                    fontSize: 12.2,
                    color: palette.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: 8,
                  children: [
                    _PolicyLink(
                      label: 'Privacy Policy',
                      onTap: () =>
                          _showFeedback('Privacy Policy placeholder.'),
                    ),
                    Text('•', style: TextStyle(color: palette.textMuted)),
                    _PolicyLink(
                      label: 'Terms of Service',
                      onTap: () =>
                          _showFeedback('Terms of Service placeholder.'),
                    ),
                    Text('•', style: TextStyle(color: palette.textMuted)),
                    _PolicyLink(
                      label: 'Licenses',
                      onTap: () => _showFeedback('Licenses placeholder.'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.login,
                  (route) => false,
                );
              },
              style: OutlinedButton.styleFrom(
                backgroundColor: palette.dangerSoft,
                foregroundColor: palette.danger,
                side: BorderSide(color: palette.dangerBorder),
                minimumSize: const Size(double.infinity, 48),
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Sign Out'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCardTitle extends StatelessWidget {
  const _SectionCardTitle({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      children: [
        Icon(icon, size: 18, color: palette.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  const _SettingsToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _PolicyLink extends StatelessWidget {
  const _PolicyLink({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: context.palette.primary,
        ),
      ),
    );
  }
}
