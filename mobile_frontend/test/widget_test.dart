import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:page_to_voice/main.dart';
import 'package:page_to_voice/screens/books_library_screen.dart';
import 'package:page_to_voice/screens/home_dashboard_screen.dart';
import 'package:page_to_voice/theme/app_theme.dart';

void main() {
  testWidgets('Auth navigation: Login -> Create Account / Forgot Password / Admin Sign In',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    expect(find.text('Welcome Back'), findsOneWidget);

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Create Your Account'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);

    await tester.ensureVisible(find.text('Forgot Password?'));
    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset Your Password'), findsOneWidget);

    await tester.ensureVisible(find.text('Back to Sign In'));
    await tester.tap(find.text('Back to Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);

    await tester.ensureVisible(find.text('Admin Sign In'));
    await tester.tap(find.text('Admin Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Administrator Sign In'), findsOneWidget);

    await tester.ensureVisible(find.text('Back to User Login'));
    await tester.tap(find.text('Back to User Login'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('User flow connects Screens 5, 7, 6, 8, and 9 with empty states',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    // Screen 5: Home Dashboard empty state
    expect(find.text('Hello, Welcome Back!'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
    expect(find.text('No books yet'), findsOneWidget);
    expect(find.text('Upload a document to get started.'), findsOneWidget);

    // Screen 5 -> Screen 7: Books Library
    await tester.tap(find.text('Books'));
    await tester.pumpAndSettle();
    expect(find.text('My Library'), findsOneWidget);
    expect(find.text('All Books (0)'), findsOneWidget);
    expect(find.text('No books yet'), findsOneWidget);

    // Screen 7 -> Screen 6: Book Details & Chapters
    await tester.ensureVisible(find.text('Book Details'));
    await tester.tap(find.text('Book Details'));
    await tester.pumpAndSettle();
    expect(find.text('Book Details'), findsOneWidget);
    expect(find.text('No document selected'), findsOneWidget);
    expect(find.text('Chapters (0)'), findsOneWidget);
    expect(find.text('No chapters available'), findsOneWidget);

    // Screen 6 -> Screen 8: Chapter Summary & Player
    await tester.ensureVisible(find.text('Open Audio Player'));
    await tester.tap(find.text('Open Audio Player'));
    await tester.pumpAndSettle();
    expect(find.text('Active Reader Player'), findsOneWidget);
    expect(find.text('No summary available'), findsOneWidget);
    expect(find.text('No audio generated yet'), findsOneWidget);

    // Back to Screen 6 -> Screen 9: User Settings
    await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Preferences & Account Configuration'), findsOneWidget);
    expect(find.text('0 MB used'), findsOneWidget);

    // Screen 9 -> Screen 1: Sign Out
    await tester.ensureVisible(find.text('Sign Out'));
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('Admin flow connects Screens 4, 10, 11, and 12 with empty states',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    await tester.ensureVisible(find.text('Admin Sign In'));
    await tester.tap(find.text('Admin Sign In'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Sign In as Admin'));
    await tester.tap(find.text('Sign In as Admin'));
    await tester.pumpAndSettle();

    // Screen 10: Admin Dashboard empty state
    expect(find.text('Admin Dashboard'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(4));
    expect(find.text('No recent activity'), findsOneWidget);

    // Screen 10 -> Screen 11: User Management
    await tester.ensureVisible(find.text('Manage Users'));
    await tester.tap(find.text('Manage Users'));
    await tester.pumpAndSettle();
    expect(find.text('User Management'), findsOneWidget);
    expect(find.text('0 Total Registered Users'), findsOneWidget);
    expect(find.text('No user selected'), findsOneWidget);
    expect(find.text('No users found'), findsOneWidget);

    // Screen 11 -> Screen 12 via Drawer: Admin Settings
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Admin Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Admin Settings'), findsOneWidget);
    expect(find.text('System Controls & Preferences'), findsOneWidget);

    // Screen 12 -> Screen 4: Sign Out of Admin Console
    await tester.ensureVisible(find.text('Sign Out of Admin Console'));
    await tester.tap(find.text('Sign Out of Admin Console'));
    await tester.pumpAndSettle();
    expect(find.text('Administrator Sign In'), findsOneWidget);
  });

  testWidgets('PDF file picker shows temporary message on Home and Library',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: HomeDashboardScreen(
          onPickPdf: () async => 'test_document.pdf',
        ),
      ),
    );

    await tester.ensureVisible(find.text('Choose PDF'));
    await tester.tap(find.text('Choose PDF'));
    await tester.pumpAndSettle();

    expect(find.text('File selected: test_document.pdf'), findsWidgets);
    expect(find.text('No books yet'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BooksLibraryScreen(
          onPickPdf: () async => 'library_test.pdf',
        ),
      ),
    );

    await tester.ensureVisible(find.text('Import'));
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();

    expect(find.text('File selected: library_test.pdf'), findsWidgets);
    expect(find.text('No books yet'), findsOneWidget);
  });
}
