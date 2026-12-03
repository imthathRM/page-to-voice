import 'package:flutter/material.dart';

import 'routes.dart';
import 'screens/admin_sign_in_screen.dart';
import 'screens/create_account_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/home_dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const PageToVoiceApp());
}

/// Root Flutter application for Page to Voice (Phase 1: first five screens).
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
      },
    );
  }
}
