import 'package:flutter/material.dart';

import '../models/mock_data.dart';
import '../routes.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand_logo.dart';
import '../widgets/auth_widgets.dart';

/// Screen 1: Single Common Login for both Users and Administrators.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController(
    text: MockAppData.defaultLoginUsername,
  );
  final TextEditingController _passwordController = TextEditingController(
    text: MockAppData.defaultLoginPassword,
  );

  bool _obscurePassword = true;
  String? _authError;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isValidAdminCredentials(String username, String password) {
    final normalized = username.trim().toLowerCase();
    final matchesIdentifier =
        normalized == MockAppData.defaultAdminUsername.toLowerCase() ||
            normalized == MockAppData.defaultAdminEmail.toLowerCase();
    return matchesIdentifier && password == MockAppData.defaultAdminPassword;
  }

  bool _isValidUserCredentials(String username, String password) {
    final normalized = username.trim().toLowerCase();
    final matchesDefaultUser =
        (normalized == MockAppData.defaultLoginUsername.toLowerCase() ||
                normalized == MockAppData.defaultLoginEmail.toLowerCase()) &&
            password == MockAppData.defaultLoginPassword;
    final matchesRegisteredUser =
        normalized == MockAppData.defaultRegisterEmail.toLowerCase() &&
            password == MockAppData.defaultRegisterPassword;
    return matchesDefaultUser || matchesRegisteredUser;
  }

  void _handleLogin() {
    setState(() {
      _authError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    if (_isValidAdminCredentials(username, password)) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.adminDashboard);
      return;
    }

    if (_isValidUserCredentials(username, password)) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.homeDashboard);
      return;
    }

    setState(() {
      _authError = 'Invalid username or password.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return ResponsiveMobileScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: AppSpacing.md),
          const AppBrandLogo(size: 56),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Page to Voice',
            style: textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Turn your documents into audiobooks.',
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxl),
          SurfaceCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Welcome Back', style: textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    'Sign in to access your account.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  LabeledInputField(
                    label: 'Username',
                    controller: _usernameController,
                    prefixIcon: Icons.person_outline_rounded,
                    hintText: 'Enter your username',
                    keyboardType: TextInputType.text,
                    onChanged: (_) {
                      if (_authError != null) {
                        setState(() {
                          _authError = null;
                        });
                      }
                    },
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Enter your username';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledInputField(
                    label: 'Password',
                    controller: _passwordController,
                    prefixIcon: Icons.lock_outline_rounded,
                    hintText: 'Enter your password',
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_authError != null) {
                        setState(() {
                          _authError = null;
                        });
                      }
                    },
                    suffixWidget: IconButton(
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 19,
                        color: palette.textSecondary,
                      ),
                    ),
                    validator: (value) {
                      if ((value ?? '').isEmpty) {
                        return 'Enter your password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(context)
                            .pushNamed(AppRoutes.forgotPassword);
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Forgot Password?',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: palette.primary,
                        ),
                      ),
                    ),
                  ),
                  if (_authError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: palette.dangerSoft,
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        border: Border.all(color: palette.dangerBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 16,
                            color: palette.danger,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _authError!,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: palette.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton(
                    onPressed: _handleLogin,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Login'),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                "Don't have an account? ",
                style: textTheme.bodyMedium?.copyWith(fontSize: 13.5),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).pushNamed(AppRoutes.createAccount);
                },
                child: Text(
                  'Create Account',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: palette.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          SoftPillBadge(
            icon: Icons.graphic_eq_rounded,
            label: 'Natural, low-fatigue voice synthesis ready',
            backgroundColor: palette.surface,
            borderColor: palette.border,
            foregroundColor: palette.textSecondary,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}
