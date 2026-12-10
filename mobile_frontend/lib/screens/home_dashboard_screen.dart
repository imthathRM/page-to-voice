import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/mock_data.dart';
import '../routes.dart';
import '../theme/app_theme.dart';
import '../utils/pdf_picker_helper.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/navigation_widgets.dart';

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
      final pickedName = await pickPdfFileName(overridePicker: widget.onPickPdf);
      if (!mounted) {
        return;
      }

      setState(() {
        _isOpeningPicker = false;
        if (pickedName != null) {
          _selectedPdfName = pickedName;
        }
      });

      if (pickedName != null) {
        _showFeedback('File selected: $pickedName');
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

  void _openProfileSheet() {
    final palette = context.palette;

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
              Text(
                MockAppData.defaultLoginEmail,
                style: TextStyle(color: palette.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.userSettings);
                },
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: const Text('User Settings'),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.login,
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Return to Login Screen'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ResponsiveMobileScaffold(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontalPadding,
        AppSpacing.md,
        AppSpacing.screenHorizontalPadding,
        AppSpacing.xl,
      ),
      bottomNavigationBar: const UserBottomNavBar(activeIndex: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserBrandTopBar(
            subtitle: 'Home',
            onProfileTap: _openProfileSheet,
          ),
          const SizedBox(height: AppSpacing.xl),
          _buildWelcomeRow(context),
          const SizedBox(height: AppSpacing.lg),
          _buildImportHeroCard(context),
          const SizedBox(height: AppSpacing.md),
          const _SupportedFormatsCard(),
          const SizedBox(height: AppSpacing.lg),
          _buildStatisticsRow(),
          const SizedBox(height: AppSpacing.xl),
          _buildLibrarySectionHeader(context),
          const SizedBox(height: AppSpacing.md),
          EmptyStateCard(
            icon: Icons.menu_book_outlined,
            title: MockAppData.emptyStateTitle,
            subtitle: MockAppData.emptyStateSubtitle,
            extraContent: _selectedPdfName != null
                ? _SelectedFileNoticeChip(
                    fileName: _selectedPdfName!,
                    onClear: _clearSelectedFile,
                  )
                : null,
          ),
          const SizedBox(height: AppSpacing.xl),
          SoftCalloutBox(
            icon: Icons.lightbulb_outline_rounded,
            backgroundColor: palette.infoSoft,
            borderColor: palette.infoBorder,
            child: Text(
              MockAppData.dashboardTip,
              style: TextStyle(
                fontSize: 12.2,
                color: palette.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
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

  Widget _buildImportHeroCard(BuildContext context) {
    final palette = context.palette;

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
        border: palette.isDark
            ? Border.all(color: palette.primarySoftBorder)
            : null,
        boxShadow: [
          BoxShadow(
            color: palette.primaryShadow,
            blurRadius: 18,
            offset: const Offset(0, 8),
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
                  'Turn Your Documents into Natural-Sounding Audiobooks',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Upload documents in 13 supported formats and transform your content into an intelligent listening experience with natural speech and smart chapters.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFFDCE6F2),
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
          ),
        ),
      ],
    );
  }

  Widget _buildLibrarySectionHeader(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Your Library', style: textTheme.titleLarge),
        TextButton(
          onPressed: () {
            Navigator.of(context).pushReplacementNamed(AppRoutes.booksLibrary);
          },
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            'View Library',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: palette.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _SupportedFormatsCard extends StatelessWidget {
  const _SupportedFormatsCard();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderRadius: AppRadii.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 16,
                    color: palette.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Supported Document Formats',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                ],
              ),
              const SoftPillBadge(
                label: '13 Formats',
                fontSize: 10.5,
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: MockAppData.supportedDocumentFormats.map((format) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: palette.tintedCard,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(color: palette.infoBorder),
                ),
                child: Text(
                  format,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: palette.primary,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _SelectedFileNoticeChip extends StatelessWidget {
  const _SelectedFileNoticeChip({
    required this.fileName,
    required this.onClear,
  });

  final String fileName;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.primarySoft,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: palette.primarySoftBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.picture_as_pdf_outlined,
            size: 16,
            color: palette.primary,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'File selected: $fileName',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: palette.primary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onClear,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(
                Icons.close_rounded,
                size: 15,
                color: palette.primary,
              ),
            ),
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
  });

  final String label;
  final String value;
  final IconData icon;
  final IconData footerIcon;
  final String footerText;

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
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: palette.textMuted,
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: palette.infoSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: palette.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(footerIcon, size: 14, color: palette.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  footerText,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textSecondary,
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
