import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:page_to_voice/main.dart';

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

  testWidgets('Mock Login navigates to Home Dashboard with Figma elements',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PageToVoiceApp());

    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Welcome Back!'), findsOneWidget);
    expect(find.text('Sync Ready'), findsOneWidget);
    expect(find.text('Import New Document'), findsOneWidget);
    expect(find.text('Choose PDF'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Continue Listening'), findsOneWidget);
    expect(find.text('Recent Audiobooks'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Books'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
