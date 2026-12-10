import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/navigation_widgets.dart';

/// Screen 7: Books Library with search, filter chips, and balanced empty state.
class BooksLibraryScreen extends StatefulWidget {
  const BooksLibraryScreen({super.key});

  @override
  State<BooksLibraryScreen> createState() => _BooksLibraryScreenState();
}

class _BooksLibraryScreenState extends State<BooksLibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  int _selectedFilterIndex = 0;

  static const List<({String label, IconData icon})> _filters = [
    (label: 'All Books (0)', icon: Icons.menu_book_outlined),
    (label: 'In Progress (0)', icon: Icons.schedule_rounded),
    (label: 'Completed (0)', icon: Icons.check_circle_outline_rounded),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      bottomNavigationBar: const UserBottomNavBar(activeIndex: 1),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxMobileWidth,
            ),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontalPadding,
                    AppSpacing.md,
                    AppSpacing.screenHorizontalPadding,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UserBrandTopBar(
                          subtitle: 'Library',
                          onSearchTap: () => _searchFocusNode.requestFocus(),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          'My Library',
                          style: textTheme.headlineSmall?.copyWith(fontSize: 22),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'All your audiobooks in one place',
                          style: textTheme.bodyMedium?.copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: palette.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search audiobooks, authors, topics...',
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
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: List.generate(_filters.length, (index) {
                            final filter = _filters[index];
                            final isSelected = index == _selectedFilterIndex;
                            return InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedFilterIndex = index;
                                });
                              },
                              borderRadius:
                                  BorderRadius.circular(AppRadii.pill),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? palette.primaryButton
                                      : palette.surface,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.pill),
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
                                          : palette.textSecondary,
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
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontalPadding,
                    AppSpacing.lg,
                    AppSpacing.screenHorizontalPadding,
                    AppSpacing.xl,
                  ),
                  sliver: SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: EmptyStateCard(
                        icon: Icons.library_books_outlined,
                        title: 'Your library is empty',
                        subtitle: _searchController.text.trim().isNotEmpty
                            ? 'No documents match "${_searchController.text.trim()}".'
                            : 'Uploaded books will appear here.',
                        action: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context)
                                .pushNamed(AppRoutes.bookDetails);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.primary,
                            side: BorderSide(color: palette.primarySoftBorder),
                            backgroundColor: palette.tintedCard,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadii.pill),
                            ),
                          ),
                          icon: const Icon(Icons.menu_book_outlined, size: 17),
                          label: const Text('Book Details'),
                        ),
                      ),
                    ),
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
