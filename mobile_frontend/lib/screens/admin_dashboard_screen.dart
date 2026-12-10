import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/navigation_widgets.dart';

/// Screen 10: Admin Dashboard with zero-value stats, empty activity, and drawer nav.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return ResponsiveMobileScaffold(
      scaffoldKey: _scaffoldKey,
      drawer: const AdminNavigationDrawer(activeRoute: AppRoutes.adminDashboard),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontalPadding,
        AppSpacing.md,
        AppSpacing.screenHorizontalPadding,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(context),
          const SizedBox(height: AppSpacing.lg),
          _buildClusterBanner(context),
          const SizedBox(height: AppSpacing.lg),
          _buildKpiGrid(context),
          const SizedBox(height: AppSpacing.lg),
          _AdminActionCard(
            icon: Icons.people_outline_rounded,
            title: 'Manage Users',
            subtitle: 'User accounts, roles, suspend/activate',
            tinted: true,
            onTap: () {
              Navigator.of(context)
                  .pushReplacementNamed(AppRoutes.userManagement);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          _AdminActionCard(
            icon: Icons.settings_outlined,
            title: 'Admin Settings',
            subtitle: 'System configuration, API limits, telemetry',
            tinted: false,
            onTap: () {
              Navigator.of(context)
                  .pushReplacementNamed(AppRoutes.adminSettings);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderRadius: AppRadii.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text('Recent Activity', style: textTheme.titleMedium),
                        const SizedBox(width: 6),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: palette.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => _showFeedback(
                        'No activity log entries available yet.',
                      ),
                      child: Text(
                        'View Log',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: palette.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xl,
                  ),
                  decoration: BoxDecoration(
                    color: palette.tintedCard,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.history_toggle_off_rounded,
                        size: 26,
                        color: palette.primary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No recent activity',
                        style: textTheme.titleMedium?.copyWith(fontSize: 14.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'System events will appear here once backend services are connected.',
                        style: textTheme.bodySmall?.copyWith(fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.circle, size: 7, color: palette.textMuted),
                  const SizedBox(width: 6),
                  Text(
                    'Backend not connected',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
              Text(
                'Frontend Mode',
                style: TextStyle(
                  fontSize: 11.5,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          icon: Icon(
            Icons.menu_rounded,
            color: palette.textPrimary,
            size: 23,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          tooltip: 'Open Admin Menu',
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Admin Dashboard',
                style: textTheme.headlineSmall?.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 2),
              Text(
                'System Administrator Console',
                style: textTheme.bodySmall?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
        const SoftPillBadge(
          showDot: true,
          label: 'Standby',
          fontSize: 11,
          padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: () {
            Navigator.of(context).pushReplacementNamed(AppRoutes.adminSettings);
          },
          customBorder: const CircleBorder(),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: palette.primaryButton,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              size: 17,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: () {
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.login,
              (route) => false,
            );
          },
          borderRadius: BorderRadius.circular(AppRadii.sm),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: palette.dangerSoft,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(color: palette.dangerBorder),
            ),
            child: Icon(
              Icons.logout_rounded,
              size: 16,
              color: palette.danger,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClusterBanner(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.infoSoft,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: palette.infoBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: palette.primaryButton,
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: const Icon(
              Icons.graphic_eq_rounded,
              size: 20,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CLUSTER ENGINE LOAD',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: palette.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'TTS Edge Node: Frontend Mode',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Icon(
                Icons.signal_cellular_alt_rounded,
                size: 16,
                color: palette.primary,
              ),
              const SizedBox(height: 2),
              Text(
                'Standby',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: palette.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context) {
    final palette = context.palette;

    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: _AdminKpiCard(
                icon: Icons.people_outline_rounded,
                title: 'Total Users',
                value: '0',
                subtitle: 'No users yet',
                trailingBadge: SoftPillBadge(
                  label: '0%',
                  fontSize: 10.5,
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _AdminKpiCard(
                icon: Icons.show_chart_rounded,
                title: 'Active Users',
                value: '0',
                subtitle: 'No active sessions',
                trailingBadge: Icon(
                  Icons.circle,
                  size: 8,
                  color: palette.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _AdminKpiCard(
                icon: Icons.headphones_outlined,
                title: 'Audiobooks',
                value: '0',
                subtitle: 'No audio yet',
                trailingBadge: Text(
                  'TTS Synths',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _AdminKpiCard(
                icon: Icons.description_outlined,
                title: 'Documents',
                value: '0',
                subtitle: 'No files yet',
                trailingBadge: Text(
                  'OCR / Parse',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textMuted,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AdminKpiCard extends StatelessWidget {
  const _AdminKpiCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.trailingBadge,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final Widget trailingBadge;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      borderRadius: AppRadii.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: palette.infoSoft,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Icon(icon, size: 16, color: palette.primary),
              ),
              trailingBadge,
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11.5,
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminActionCard extends StatelessWidget {
  const _AdminActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tinted,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool tinted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: tinted ? palette.primarySoft : palette.surface,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(
              color: tinted ? palette.primarySoftBorder : palette.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tinted ? palette.surface : palette.infoSoft,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Icon(icon, size: 19, color: palette.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: palette.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
