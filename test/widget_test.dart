import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:page_to_voice/main.dart';
import 'package:page_to_voice/screens/home_dashboard_screen.dart';
import 'package:page_to_voice/theme/app_theme.dart';

void main() {
  testWidgets('Navigates from Login to Create Account and back',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create Your Account'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('Navigates from Login to Forgot Password and back',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    await tester.ensureVisible(find.text('Forgot Password?'));
    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    expect(find.text('Reset Your Password'), findsOneWidget);

    await tester.ensureVisible(find.text('Back to Sign In'));
    await tester.tap(find.text('Back to Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('Navigates from Login to Admin Sign In and back',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    final adminFinder = find.text('Admin Sign In');
    await tester.ensureVisible(adminFinder);
    await tester.tap(adminFinder);
    await tester.pumpAndSettle();

    expect(find.text('Administrator Sign In'), findsOneWidget);

    await tester.ensureVisible(find.text('Back to User Login'));
    await tester.tap(find.text('Back to User Login'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('Login navigates to empty-state Home Dashboard',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Welcome Back!'), findsOneWidget);
    expect(find.text('Sync Ready'), findsOneWidget);
    expect(find.text('Import New Document'), findsOneWidget);
    expect(find.text('Choose PDF'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
    expect(find.text('No books yet'), findsOneWidget);
    expect(find.text('Upload a document to get started.'), findsOneWidget);
    expect(find.text('Clean Code'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Books'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('Selecting a PDF shows temporary frontend message only',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: HomeDashboardScreen(
          onPickPdf: () async => 'chapter_notes.pdf',
        ),
      ),
    );

    await tester.ensureVisible(find.text('Choose PDF'));
    await tester.tap(find.text('Choose PDF'));
    await tester.pumpAndSettle();

    expect(find.text('File selected: chapter_notes.pdf'), findsNWidgets(2));
    expect(find.text('No books yet'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
  });
}
