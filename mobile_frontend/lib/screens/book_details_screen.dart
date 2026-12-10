import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/navigation_widgets.dart';

/// Screen 6: Book Details & Chapters in clean empty state matching Figma layout.
class BookDetailsScreen extends StatelessWidget {
  const BookDetailsScreen({super.key});

  void _showPlaceholderMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return ResponsiveMobileScaffold(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontalPadding,
        AppSpacing.md,
        AppSpacing.screenHorizontalPadding,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const UserSubPageTopBar(title: 'Book Details'),
          const SizedBox(height: AppSpacing.lg),
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            borderRadius: AppRadii.xl,
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 108,
                      height: 136,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.primary, AppColors.primaryDark],
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        border: palette.isDark
                            ? Border.all(color: palette.primarySoftBorder)
                            : null,
                        boxShadow: [
                          BoxShadow(
                            color: palette.primaryShadow,
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Icon(
                                Icons.menu_book_outlined,
                                size: 16,
                                color: Colors.white70,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.whiteOverlay,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'PDF',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          const Text(
                            'No Document\nLoaded',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: -8,
                      bottom: -8,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: palette.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: palette.border),
                        ),
                        child: Icon(
                          Icons.menu_book_rounded,
                          size: 16,
                          color: palette.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'No document selected',
                  style: textTheme.headlineSmall?.copyWith(fontSize: 19),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 15,
                      color: palette.textMuted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'No document uploaded • 0 pages',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SoftPillBadge(
                  icon: Icons.headphones_outlined,
                  label: 'Full Audiobook',
                  backgroundColor: palette.infoSoft,
                  borderColor: palette.infoBorder,
                  foregroundColor: palette.primary,
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.pie_chart_outline_rounded,
                          size: 15,
                          color: palette.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '0% Completed',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: palette.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '0 of 0 chapters • 0m left',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: LinearProgressIndicator(
                    value: 0,
                    minHeight: 6,
                    backgroundColor: palette.inputFill,
                    valueColor: AlwaysStoppedAnimation<Color>(palette.primary),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context)
                        .pushNamed(AppRoutes.chapterSummaryPlayer);
                  },
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text('Open Audio Player'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Text('Chapters (0)', style: textTheme.titleLarge),
              const SizedBox(width: 8),
              SoftPillBadge(
                label: '0m',
                backgroundColor: palette.infoSoft,
                borderColor: palette.infoBorder,
                foregroundColor: palette.textSecondary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                fontSize: 11,
              ),
              const Spacer(),
              IconButton(
                onPressed: () => _showPlaceholderMessage(
                  context,
                  'No chapters available to sort.',
                ),
                icon: Icon(
                  Icons.swap_vert_rounded,
                  size: 20,
                  color: palette.textSecondary,
                ),
                tooltip: 'Sort chapters',
              ),
              IconButton(
                onPressed: () => _showPlaceholderMessage(
                  context,
                  'Chapters appear after a document is processed.',
                ),
                icon: Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: palette.textSecondary,
                ),
                tooltip: 'Chapter info',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const EmptyStateCard(
            icon: Icons.format_list_bulleted_rounded,
            title: 'No chapters available',
            subtitle:
                'Chapters will appear here once a document is uploaded and processed.',
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.touch_app_outlined,
                size: 16,
                color: palette.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Tap any chapter to review summaries and start speech playback',
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
