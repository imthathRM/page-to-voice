import 'package:flutter/material.dart';

import 'routes.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/admin_settings_screen.dart';
import 'screens/admin_sign_in_screen.dart';
import 'screens/book_details_screen.dart';
import 'screens/books_library_screen.dart';
import 'screens/chapter_summary_player_screen.dart';
import 'screens/create_account_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/home_dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/user_management_screen.dart';
import 'screens/user_settings_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const PageToVoiceApp());
}

/// Root Flutter application for Page to Voice (all 12 Figma frontend screens).
class PageToVoiceApp extends StatelessWidget {
  const PageToVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Page to Voice',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: AppRoutes.login,
      routes: {
        AppRoutes.login: (_) => const LoginScreen(),
        AppRoutes.createAccount: (_) => const CreateAccountScreen(),
        AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
        AppRoutes.adminSignIn: (_) => const AdminSignInScreen(),
        AppRoutes.homeDashboard: (_) => const HomeDashboardScreen(),
        AppRoutes.bookDetails: (_) => const BookDetailsScreen(),
        AppRoutes.booksLibrary: (_) => const BooksLibraryScreen(),
        AppRoutes.chapterSummaryPlayer: (_) =>
            const ChapterSummaryPlayerScreen(),
        AppRoutes.userSettings: (_) => const UserSettingsScreen(),
        AppRoutes.adminDashboard: (_) => const AdminDashboardScreen(),
        AppRoutes.userManagement: (_) => const UserManagementScreen(),
        AppRoutes.adminSettings: (_) => const AdminSettingsScreen(),
      },
    );
  }
}
