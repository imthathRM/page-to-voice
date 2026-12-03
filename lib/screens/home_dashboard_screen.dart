import 'package:flutter/material.dart';

import '../models/mock_data.dart';
import '../routes.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand_logo.dart';
import '../widgets/audiobook_cover.dart';
import '../widgets/auth_widgets.dart';

/// Screen 5: Home Dashboard matching the Figma reference.
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  String? _playingBookId;

  void _togglePlayback(String bookId, String title) {
    setState(() {
      _playingBookId = _playingBookId == bookId ? null : bookId;
    });
    final isNowPlaying = _playingBookId == bookId;
    _showFeedback(
      isNowPlaying
          ? 'Mock preview playing: ${title.replaceAll('\n', ' ')}'
          : 'Mock preview paused',
    );
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
          _buildContinueListeningHeader(context),
          const SizedBox(height: AppSpacing.md),
          _buildContinueListeningCard(context),
          const SizedBox(height: AppSpacing.xl),
          _buildRecentAudiobooksHeader(context),
          const SizedBox(height: AppSpacing.md),
          ...MockAppData.recentAudiobooks.map(
            (book) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _RecentAudiobookCard(
                book: book,
                isPlaying: _playingBookId == book.id,
                onPlayTap: () => _togglePlayback(book.id, book.title),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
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
                        'Signed in (Mock User)',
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
                  onPressed: () {
                    _showFeedback(
                      'Choose PDF is a mock interaction only in Phase 1.',
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryDark,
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
            value: '${MockAppData.libraryCount}',
            icon: Icons.library_books_outlined,
            footerIcon: Icons.trending_up_rounded,
            footerText: MockAppData.libraryDelta,
            footerColor: AppColors.primary,
          ),
        ),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: _StatCard(
            label: 'ACTIVE',
            value: '${MockAppData.activeCount}',
            icon: Icons.graphic_eq_rounded,
            footerIcon: Icons.headphones_outlined,
            footerText: MockAppData.activeSubtitle,
            footerColor: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildContinueListeningHeader(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Text('Continue Listening', style: textTheme.titleLarge),
        const SizedBox(width: 8),
        const SoftPillBadge(
          label: 'Resume',
          backgroundColor: AppColors.infoSoft,
          borderColor: AppColors.infoBorder,
          foregroundColor: AppColors.primary,
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          fontSize: 11,
        ),
        const Spacer(),
        GestureDetector(
          onTap: () {
            _showFeedback('View All is outside the Phase 1 scope.');
          },
          child: const Text(
            'View All',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContinueListeningCard(BuildContext context) {
    const book = MockAppData.continueListening;
    final isPlaying = _playingBookId == book.id;

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderRadius: AppRadii.xl,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AudiobookCover(
                style: book.coverStyle,
                width: 70,
                height: 88,
                showAudioBadge: true,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SoftPillBadge(
                          label: book.modeLabel,
                          backgroundColor: AppColors.infoSoft,
                          borderColor: AppColors.infoBorder,
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          fontSize: 11,
                        ),
                        if (book.speedLabel != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            '• ${book.speedLabel}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      book.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      book.author,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.bookmark_border_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            book.chapterSubtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: () => _togglePlayback(book.id, book.title),
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                book.elapsedTime ?? '',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                book.progressLabel,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                book.totalTime ?? '',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: book.progress,
              minHeight: 6,
              backgroundColor: AppColors.inputFill,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentAudiobooksHeader(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Recent Audiobooks', style: textTheme.titleLarge),
        Text(
          'Updated today',
          style: textTheme.bodySmall?.copyWith(fontSize: 12),
        ),
      ],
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

class _RecentAudiobookCard extends StatelessWidget {
  const _RecentAudiobookCard({
    required this.book,
    required this.isPlaying,
    required this.onPlayTap,
  });

  final MockAudiobook book;
  final bool isPlaying;
  final VoidCallback onPlayTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      borderRadius: AppRadii.lg,
      child: Row(
        children: [
          AudiobookCover(
            style: book.coverStyle,
            width: 52,
            height: 64,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  book.chapterSubtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    SoftPillBadge(
                      label: book.modeLabel,
                      backgroundColor: AppColors.infoSoft,
                      borderColor: AppColors.infoBorder,
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      fontSize: 11,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      book.progressLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppColors.infoSoft,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onPlayTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 38,
                height: 38,
                child: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
            ),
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
