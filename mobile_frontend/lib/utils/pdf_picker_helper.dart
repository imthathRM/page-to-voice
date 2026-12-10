import 'package:file_picker/file_picker.dart';

/// Optional callback used to override the system PDF picker in widget tests.
typedef PdfFilePicker = Future<String?> Function();

/// Opens the native system file picker for PDF files (frontend-only, no storage/upload).
Future<String?> pickPdfFileName({PdfFilePicker? overridePicker}) async {
  if (overridePicker != null) {
    final picked = await overridePicker();
    return _normalizeFileName(picked);
  }

  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['pdf'],
  );

  if (file == null) {
    return null;
  }

  return _normalizeFileName(file.name);
}

String? _normalizeFileName(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return null;
  }
  return trimmed;
}