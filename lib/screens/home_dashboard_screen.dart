import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/mock_data.dart';
import '../routes.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand_logo.dart';
import '../widgets/auth_widgets.dart';

/// Optional callback used to override the system PDF picker in tests.
typedef PdfFilePicker = Future<String?> Function();

/// Screen 5: Home Dashboard in clean empty state with frontend-only PDF selection.
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({
    super.key,
    this.onPickPdf,
  });

  final PdfFilePicker? onPickPdf;

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  String? _selectedPdfName;
  bool _isOpeningPicker = false;

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleChoosePdf() async {
    if (_isOpeningPicker) {
      return;
    }
    setState(() {
      _isOpeningPicker = true;
    });

    try {
      final String? pickedName;
      if (widget.onPickPdf != null) {
        pickedName = await widget.onPickPdf!();
      } else {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['pdf'],
        );
        pickedName = (result != null && result.files.isNotEmpty)
            ? result.files.single.name
            : null;
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _isOpeningPicker = false;
        if (pickedName != null && pickedName.trim().isNotEmpty) {
          _selectedPdfName = pickedName.trim();
        }
      });

      if (pickedName != null && pickedName.trim().isNotEmpty) {
        _showFeedback('File selected: ${pickedName.trim()}');
      }
    } on PlatformException {
      if (!mounted) {
        return;
      }
      setState(() {
        _isOpeningPicker = false;
      });
      _showFeedback('Unable to open the PDF file picker.');
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isOpeningPicker = false;
      });
      _showFeedback('Unable to open the PDF file picker.');
    }
  }

  void _clearSelectedFile() {
    setState(() {
      _selectedPdfName = null;
    });
  }

  void _handleBottomNavTap(int index) {
    if (index == 0) {
      return;
    }
    final tabName = index == 1 ? 'Books' : 'Settings';
    _showFeedback('$tabName screen is outside the Phase 1 scope.');
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveMobileScaffold(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontalPadding,
        AppSpacing.md,
        AppSpacing.screenHorizontalPadding,
        AppSpacing.xl,
      ),
      bottomNavigationBar: _DashboardBottomNav(
        onTap: _handleBottomNavTap,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopHeader(context),
          const SizedBox(height: AppSpacing.xl),
          _buildWelcomeRow(context),
          const SizedBox(height: AppSpacing.lg),
          _buildImportHeroCard(),
          const SizedBox(height: AppSpacing.lg),
          _buildStatisticsRow(),
          const SizedBox(height: AppSpacing.xl),
          _buildLibrarySectionHeader(context),
          const SizedBox(height: AppSpacing.md),
          _buildEmptyLibraryCard(context),
          const SizedBox(height: AppSpacing.xl),
          const SoftCalloutBox(
            icon: Icons.lightbulb_outline_rounded,
            backgroundColor: AppColors.infoSoft,
            borderColor: AppColors.infoBorder,
            child: Text(
              MockAppData.dashboardTip,
              style: TextStyle(
                fontSize: 12.2,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader(BuildContext context) {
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
              'Home',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                  ),
            ),
          ],
        ),
        const Spacer(),
        IconButton(
          onPressed: () {
            _showFeedback('Search is a placeholder interaction in Phase 1.');
          },
          icon: const Icon(
            Icons.search_rounded,
            color: AppColors.textSecondary,
            size: 23,
          ),
          tooltip: 'Search',
        ),
        const SizedBox(width: 4),
        InkWell(
          onTap: () {
            showModalBottomSheet<void>(
              context: context,
              builder: (sheetContext) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Signed in (Frontend Preview)',
                        style: Theme.of(sheetContext).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        MockAppData.defaultLoginEmail,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          Navigator.of(context)
                              .pushReplacementNamed(AppRoutes.login);
                        },
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Return to Login Screen'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          customBorder: const CircleBorder(),
          child: Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primary,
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

  Widget _buildWelcomeRow(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, Welcome Back!',
                style: textTheme.headlineSmall?.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 3),
              Text(
                'What would you like to listen to today?',
                style: textTheme.bodyMedium?.copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const SoftPillBadge(
          showDot: true,
          label: 'Sync Ready',
          fontSize: 11,
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        ),
      ],
    );
  }

  Widget _buildImportHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2A0D6E61),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.whiteOverlay,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: const Icon(
              Icons.note_add_outlined,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Import New Document',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Upload any PDF or EPUB to synthesize human speech or smart chapters.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFFE0F2EF),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _isOpeningPicker ? null : _handleChoosePdf,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryDark,
                    disabledBackgroundColor: const Color(0xFFE2E8F0),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Choose PDF',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded, size: 15),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsRow() {
    return const Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'LIBRARY',
            value: '${MockAppData.emptyLibraryCount}',
            icon: Icons.library_books_outlined,
            footerIcon: Icons.menu_book_outlined,
            footerText: MockAppData.emptyLibrarySubtitle,
            footerColor: AppColors.textSecondary,
          ),
        ),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatCard(
            label: 'ACTIVE',
            value: '${MockAppData.emptyActiveCount}',
            icon: Icons.graphic_eq_rounded,
            footerIcon: Icons.headphones_outlined,
            footerText: MockAppData.emptyActiveSubtitle,
            footerColor: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildLibrarySectionHeader(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Your Library', style: textTheme.titleLarge),
        Text(
          'Empty',
          style: textTheme.bodySmall?.copyWith(fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildEmptyLibraryCard(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.xxl,
      ),
      borderRadius: AppRadii.xl,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.infoSoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.infoBorder),
            ),
            child: const Icon(
              Icons.menu_book_outlined,
              size: 26,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            MockAppData.emptyStateTitle,
            style: textTheme.titleLarge?.copyWith(fontSize: 17),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            MockAppData.emptyStateSubtitle,
            style: textTheme.bodyMedium?.copyWith(fontSize: 13.5),
            textAlign: TextAlign.center,
          ),
          if (_selectedPdfName != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.primarySoftBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.picture_as_pdf_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'File selected: $_selectedPdfName',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: _clearSelectedFile,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: _isOpeningPicker ? null : _handleChoosePdf,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primarySoftBorder),
              backgroundColor: AppColors.tintedCard,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
            icon: const Icon(Icons.upload_file_outlined, size: 18),
            label: const Text('Select PDF Document'),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.footerIcon,
    required this.footerText,
    required this.footerColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final IconData footerIcon;
  final String footerText;
  final Color footerColor;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      borderRadius: AppRadii.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: AppColors.textMuted,
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: AppColors.infoSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(footerIcon, size: 14, color: footerColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  footerText,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: footerColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardBottomNav extends StatelessWidget {
  const _DashboardBottomNav({required this.onTap});

  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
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
                  _NavItem(
                    icon: Icons.home_outlined,
                    label: 'Home',
                    selected: true,
                    onTap: () => onTap(0),
                  ),
                  _NavItem(
                    icon: Icons.menu_book_outlined,
                    label: 'Books',
                    selected: false,
                    onTap: () => onTap(1),
                  ),
                  _NavItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    selected: false,
                    onTap: () => onTap(2),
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

class _NavItem extends StatelessWidget {
  const _NavItem({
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
    final color = selected ? AppColors.primary : AppColors.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.infoSoft : Colors.transparent,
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
