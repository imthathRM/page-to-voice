import 'package:flutter/material.dart';

/// Represents a local mock audiobook item displayed on the Home Dashboard.
class MockAudiobook {
  const MockAudiobook({
    required this.id,
    required this.title,
    required this.author,
    required this.chapterSubtitle,
    required this.modeLabel,
    required this.progress,
    required this.progressLabel,
    required this.coverStyle,
    this.speedLabel,
    this.elapsedTime,
    this.totalTime,
  });

  final String id;
  final String title;
  final String author;
  final String chapterSubtitle;
  final String modeLabel;
  final double progress;
  final String progressLabel;
  final BookCoverStyle coverStyle;
  final String? speedLabel;
  final String? elapsedTime;
  final String? totalTime;
}

enum BookCoverStyle {
  cleanCode,
  computerNetworking,
  designingData,
}

/// Static local mock data matching the Figma visual reference.
abstract final class MockAppData {
  static const String defaultLoginEmail = 'eleanor.vance@example.com';
  static const String defaultLoginPassword = 'TactileSound2024!';

  static const String defaultFullName = 'Alex Morgan';
  static const String defaultRegisterEmail = 'alex.morgan@example.com';
  static const String defaultRegisterPassword = 'ListenTogether88';

  static const String defaultAdminEmail = 'lead.ops@pagetovoice.internal';
  static const String defaultAdminPassword = 'HardwareTokenAdmin!9';

  static const int libraryCount = 14;
  static const String libraryDelta = '+3 this month';
  static const int activeCount = 3;
  static const String activeSubtitle = 'Active listening';

  static const MockAudiobook continueListening = MockAudiobook(
    id: 'clean_code',
    title: 'Clean Code &\nArchitecture',
    author: 'Robert C. Martin',
    chapterSubtitle: 'Ch. 4: Meaningful Names',
    modeLabel: 'Summarized',
    speedLabel: '1.25x',
    progress: 0.65,
    progressLabel: '65% completed',
    elapsedTime: '14:20',
    totalTime: '22:45',
    coverStyle: BookCoverStyle.cleanCode,
  );

  static const List<MockAudiobook> recentAudiobooks = [
    MockAudiobook(
      id: 'computer_networking',
      title: 'Computer Networking: A Top-Down Approach',
      author: 'Kurose & Ross',
      chapterSubtitle: 'Kurose & Ross • 8 chapters',
      modeLabel: 'Full Audio',
      progress: 0.42,
      progressLabel: '42% finished',
      coverStyle: BookCoverStyle.computerNetworking,
    ),
    MockAudiobook(
      id: 'designing_data',
      title: 'Designing Data-Intensive Applications',
      author: 'Martin Kleppmann',
      chapterSubtitle: 'Martin Kleppmann • 12 chapters',
      modeLabel: 'Summarized',
      progress: 0.88,
      progressLabel: '88% finished',
      coverStyle: BookCoverStyle.designingData,
    ),
  ];

  static const String dashboardTip =
      'Tip: Double-tap while reading to jump audio straight to any highlighted paragraph.';

  static const Color coverTeal = Color(0xFF143C44);
  static const Color coverNavy = Color(0xFF102A43);
  static const Color coverMint = Color(0xFFE1ECE8);
}
