import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../routes.dart';
import '../theme/app_theme.dart';
import '../utils/pdf_picker_helper.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/navigation_widgets.dart';

/// Screen 7: Books Library with search, filter chips, PDF picker, and empty state.
class BooksLibraryScreen extends StatefulWidget {
  const BooksLibraryScreen({
    super.key,
    this.onPickPdf,
  });

  final PdfFilePicker? onPickPdf;

  @override
  State<BooksLibraryScreen> createState() => _BooksLibraryScreenState();
}

class _BooksLibraryScreenState extends State<BooksLibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedFilterIndex = 0;
  String? _selectedPdfName;
  bool _isOpeningPicker = false;

  static const List<({String label, IconData icon})> _filters = [
    (label: 'All Books (0)', icon: Icons.menu_book_outlined),
    (label: 'In Progress (0)', icon: Icons.schedule_rounded),
    (label: 'Completed (0)', icon: Icons.check_circle_outline_rounded),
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

  Future<void> _handleImportPdf() async {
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ResponsiveMobileScaffold(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontalPadding,
        AppSpacing.md,
        AppSpacing.screenHorizontalPadding,
        AppSpacing.xl,
      ),
      bottomNavigationBar: const UserBottomNavBar(activeIndex: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const UserBrandTopBar(subtitle: 'Library'),
          const SizedBox(height: AppSpacing.xl),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Library',
                      style: textTheme.headlineSmall?.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'All your audiobooks in one place',
                      style: textTheme.bodyMedium?.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _isOpeningPicker ? null : _handleImportPdf,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                icon: const Icon(Icons.note_add_outlined, size: 17),
                label: const Text(
                  'Import',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search audiobooks, authors, topics...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(
                        Icons.cancel_outlined,
                        size: 18,
                        color: AppColors.textMuted,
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
                        color:
                            isSelected ? AppColors.primary : AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(
                          color:
                              isSelected ? AppColors.primary : AppColors.border,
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
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            filter.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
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
          const SizedBox(height: AppSpacing.xl),
          EmptyStateCard(
            icon: Icons.library_books_outlined,
            title: 'No books yet',
            subtitle: _searchController.text.trim().isNotEmpty
                ? 'No documents match "${_searchController.text.trim()}".'
                : 'No documents available in your library yet. Select a PDF to get started.',
            extraContent: _selectedPdfName != null
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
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
                          onTap: () {
                            setState(() {
                              _selectedPdfName = null;
                            });
                          },
                          child: const Icon(
                            Icons.close_rounded,
                            size: 15,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  )
                : null,
            action: Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: _isOpeningPicker ? null : _handleImportPdf,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  icon: const Icon(Icons.upload_file_outlined, size: 17),
                  label: const Text('Choose PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushNamed(AppRoutes.bookDetails);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primarySoftBorder),
                    backgroundColor: AppColors.tintedCard,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  icon: const Icon(Icons.menu_book_outlined, size: 17),
                  label: const Text('Book Details'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
