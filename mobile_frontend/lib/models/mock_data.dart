/// Static frontend defaults matching the Figma auth screens (no sample documents).
abstract final class MockAppData {
  static const String defaultLoginEmail = 'eleanor.vance@example.com';
  static const String defaultLoginUsername = 'eleanor.vance';
  static const String defaultLoginPassword = 'TactileSound2024!';

  static const String defaultFullName = 'Alex Morgan';
  static const String defaultRegisterEmail = 'alex.morgan@example.com';
  static const String defaultRegisterPassword = 'ListenTogether88';

  static const String defaultAdminUsername = 'lead.ops';
  static const String defaultAdminEmail = 'lead.ops@pagetovoice.internal';
  static const String defaultAdminPassword = 'HardwareTokenAdmin!9';

  static const int emptyLibraryCount = 0;
  static const String emptyLibrarySubtitle = 'No books added';
  static const int emptyActiveCount = 0;
  static const String emptyActiveSubtitle = 'No active audio';

  static const String emptyStateTitle = 'No books yet';
  static const String emptyStateSubtitle = 'Upload a document to get started.';

  static const String dashboardTip =
      'Tip: Double-tap while reading to jump audio straight to any highlighted paragraph.';

  static const List<String> supportedDocumentFormats = [
    'Digital PDF',
    'Scanned PDF',
    'Mixed PDF',
    'Image-Based PDF',
    'DOCX',
    'DOC',
    'TXT',
    'RTF',
    'EPUB',
    'MOBI',
    'ODT',
    'PPTX',
    'PPT',
  ];
}
