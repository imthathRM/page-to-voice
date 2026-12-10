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
import 'theme/theme_controller.dart';

void main() {
  runApp(const PageToVoiceApp());
}

/// Root Flutter application for Page to Voice (all 12 Figma frontend screens).
class PageToVoiceApp extends StatefulWidget {
  const PageToVoiceApp({
    super.key,
    this.themeController,
  });

  final ThemeController? themeController;

  @override
  State<PageToVoiceApp> createState() => _PageToVoiceAppState();
}

class _PageToVoiceAppState extends State<PageToVoiceApp> {
  late final ThemeController _internalController;

  ThemeController get _controller =>
      widget.themeController ?? _internalController;

  @override
  void initState() {
    super.initState();
    _internalController = ThemeController();
  }

  @override
  void dispose() {
    if (widget.themeController == null) {
      _internalController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeControllerScope(
      controller: _controller,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return MaterialApp(
            title: 'Page to Voice',
            debugShowCheckedModeBanner: false,
            themeMode: _controller.themeMode,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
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
        },
      ),
    );
  }
}
