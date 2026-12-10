import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/navigation_widgets.dart';

/// Screen 11: User Management with search, filters, empty inspector, and empty directory.
class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  int _selectedFilterIndex = 0;

  static const List<({String label, IconData icon})> _filters = [
    (label: 'All Users (0)', icon: Icons.people_outline_rounded),
    (label: 'Active (0)', icon: Icons.check_circle_outline_rounded),
    (label: 'Suspended (0)', icon: Icons.block_rounded),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
      drawer: const AdminNavigationDrawer(activeRoute: AppRoutes.userManagement),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontalPadding,
        AppSpacing.md,
        AppSpacing.screenHorizontalPadding,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildConsoleHeader(context),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'User Management',
                      style: textTheme.headlineSmall?.copyWith(fontSize: 21),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '0 Total Registered Users',
                      style: textTheme.bodySmall?.copyWith(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: palette.infoSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.infoBorder),
                ),
                child: Icon(
                  Icons.manage_accounts_outlined,
                  size: 19,
                  color: palette.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: palette.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Search by name, email, or user ID...',
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: palette.textSecondary,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: Icon(
                        Icons.cancel_outlined,
                        size: 18,
                        color: palette.textMuted,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_filters.length, (index) {
                final filter = _filters[index];
                final isSelected = index == _selectedFilterIndex;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedFilterIndex = index;
                      });
                    },
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? palette.primaryButton
                            : palette.surface,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(
                          color: isSelected
                              ? palette.primaryButton
                              : palette.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            filter.icon,
                            size: 15,
                            color: isSelected
                                ? Colors.white
                                : (index == 2
                                    ? palette.danger
                                    : palette.textSecondary),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            filter.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : palette.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildEmptyInspectorCard(context),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Text(
                'Registered User Directory',
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              const SoftPillBadge(
                label: '0 Users',
                fontSize: 10.5,
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _showFeedback('No users available to sort.'),
                child: Row(
                  children: [
                    Text(
                      'Sort by Activity',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: palette.primary,
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 18,
                      color: palette.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          EmptyStateCard(
            icon: Icons.people_outline_rounded,
            title: 'No users found',
            subtitle: _searchController.text.trim().isNotEmpty
                ? 'No users match "${_searchController.text.trim()}".'
                : 'Registered user accounts will appear here once backend authentication is connected.',
          ),
        ],
      ),
    );
  }

  Widget _buildConsoleHeader(BuildContext context) {
    final palette = context.palette;

    return Row(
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
              Row(
                children: [
                  Text(
                    'Admin Console',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: 6),
                  const SoftPillBadge(
                    label: 'PORTAL',
                    fontSize: 9.5,
                    padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  ),
                ],
              ),
              Text(
                'Admin Users',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                    ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.login,
              (route) => false,
            );
          },
          icon: Icon(
            Icons.logout_rounded,
            size: 20,
            color: palette.textSecondary,
          ),
          tooltip: 'Admin Sign Out',
        ),
        InkWell(
          onTap: () {
            Navigator.of(context)
                .pushReplacementNamed(AppRoutes.adminSettings);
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
              Icons.admin_panel_settings_outlined,
              size: 18,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyInspectorCard(BuildContext context) {
    final palette = context.palette;

    return SurfaceCard(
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
                  Icon(Icons.circle, size: 7, color: palette.textMuted),
                  const SizedBox(width: 6),
                  Text(
                    'ACTIVE INSPECTOR',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: palette.primary,
                    ),
                  ),
                ],
              ),
              SoftPillBadge(
                label: 'No Selection',
                backgroundColor: palette.inputFill,
                borderColor: palette.border,
                foregroundColor: palette.textSecondary,
                fontSize: 10.5,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: palette.infoSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.infoBorder),
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  size: 24,
                  color: palette.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No user selected',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Select a user record once accounts exist to inspect details.',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Row(
            children: [
              Expanded(
                child: _InspectorMetricTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Registered',
                  value: '—',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _InspectorMetricTile(
                  icon: Icons.menu_book_outlined,
                  label: 'Audiobooks',
                  value: '0',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(
                child: _InspectorMetricTile(
                  icon: Icons.schedule_rounded,
                  label: 'Listening Time',
                  value: '0h',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _InspectorMetricTile(
                  icon: Icons.sensors_rounded,
                  label: 'Last Active',
                  value: '—',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () =>
                  _showFeedback('No user selected for password reset.'),
              style: OutlinedButton.styleFrom(
                backgroundColor: palette.infoSoft,
                foregroundColor: palette.primary,
                side: BorderSide(color: palette.infoBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              icon: const Icon(Icons.lock_reset_rounded, size: 17),
              label: const Text('Reset Password Link'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () =>
                  _showFeedback('No user selected to suspend.'),
              style: OutlinedButton.styleFrom(
                backgroundColor: palette.dangerSoft,
                foregroundColor: palette.danger,
                side: BorderSide(color: palette.dangerBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              icon: const Icon(Icons.warning_amber_rounded, size: 17),
              label: const Text('Suspend User Account'),
            ),
          ),
        ],
      ),
    );
  }
}

class _InspectorMetricTile extends StatelessWidget {
  const _InspectorMetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.tintedCard,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: palette.primary),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
