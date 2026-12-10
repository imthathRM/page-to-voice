import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:page_to_voice/main.dart';
import 'package:page_to_voice/models/mock_data.dart';
import 'package:page_to_voice/screens/books_library_screen.dart';
import 'package:page_to_voice/screens/home_dashboard_screen.dart';
import 'package:page_to_voice/theme/app_theme.dart';

void main() {
  testWidgets(
      'Auth navigation: Single common Login supports Create Account, Forgot Password, and invalid check',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Account Type'), findsNothing);
    expect(find.text('Admin Sign In'), findsNothing);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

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

    // Invalid credentials stay on Login screen with an error message
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'unknown.user');
    await tester.enterText(fields.at(1), 'wrong-password');
    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid username or password.'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('User flow connects Screens 5, 7, 6, 8, and 9 with empty states',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    // Screen 5: Home Dashboard empty state, 13 formats, single Choose PDF button
    expect(find.text('Hello, Welcome Back!'), findsOneWidget);
    expect(
      find.text('Turn Your Documents into Natural-Sounding Audiobooks'),
      findsNothing,
    );
    expect(find.text('Choose PDF'), findsOneWidget);
    expect(find.text('Select PDF Document'), findsNothing);
    for (final format in MockAppData.supportedDocumentFormats) {
      expect(find.text(format), findsOneWidget);
    }
    expect(find.text('0'), findsNWidgets(2));
    expect(find.text('No books yet'), findsOneWidget);
    expect(find.text('Upload a document to get started.'), findsOneWidget);

    // Screen 5 -> Screen 7: My Library (no Choose PDF or Import button)
    await tester.tap(find.text('Books'));
    await tester.pumpAndSettle();
    expect(find.text('My Library'), findsOneWidget);
    expect(find.text('All Books (0)'), findsOneWidget);
    expect(find.text('Choose PDF'), findsNothing);
    expect(find.text('Import'), findsNothing);
    expect(find.text('Your library is empty'), findsOneWidget);
    expect(find.text('Uploaded books will appear here.'), findsOneWidget);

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

    // Back to Screen 6 -> Screen 9: User Settings & Dark/Light Mode switch
    await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Preferences & Account Configuration'), findsOneWidget);
    expect(find.text('0 MB used'), findsOneWidget);

    // Toggle Dark Mode and verify theme persists across navigation
    await tester.ensureVisible(find.text('Dark Mode'));
    await tester.tap(find.text('Dark Mode'));
    await tester.pumpAndSettle();
    final darkMaterialApp =
        tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(darkMaterialApp.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Hello, Welcome Back!'))).brightness,
      Brightness.dark,
    );

    // Toggle back to Light Mode
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Light Mode'));
    await tester.tap(find.text('Light Mode'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Settings').first)).brightness,
      Brightness.light,
    );

    // Screen 9 -> Screen 1: Sign Out
    await tester.ensureVisible(find.text('Sign Out'));
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('Admin credentials on common Login connect to Screens 10, 11, and 12',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), MockAppData.defaultAdminUsername);
    await tester.enterText(fields.at(1), MockAppData.defaultAdminPassword);

    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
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

    // Screen 12 -> Screen 1: Sign Out of Admin Console
    await tester.ensureVisible(find.text('Sign Out of Admin Console'));
    await tester.tap(find.text('Sign Out of Admin Console'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('Home PDF picker works and My Library stays clean without Choose PDF',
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
        home: const BooksLibraryScreen(),
      ),
    );

    expect(find.text('Choose PDF'), findsNothing);
    expect(find.text('Import'), findsNothing);
    expect(find.text('Your library is empty'), findsOneWidget);
    expect(find.text('Uploaded books will appear here.'), findsOneWidget);
  });
}
