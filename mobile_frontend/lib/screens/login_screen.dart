import 'package:flutter/material.dart';

import '../models/mock_data.dart';
import '../routes.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand_logo.dart';
import '../widgets/auth_widgets.dart';

/// Account roles selectable on the unified login form.
enum LoginAccountType { user, admin }

/// Screen 1: Unified User & Admin Login matching the Figma reference.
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

  LoginAccountType _accountType = LoginAccountType.user;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final targetRoute = _accountType == LoginAccountType.admin
        ? AppRoutes.adminDashboard
        : AppRoutes.homeDashboard;
    Navigator.of(context).pushReplacementNamed(targetRoute);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final isUserAccount = _accountType == LoginAccountType.user;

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
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Account Type',
                    style: textTheme.labelMedium?.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _AccountTypeSelector(
                    selectedType: _accountType,
                    onChanged: (type) {
                      setState(() {
                        _accountType = type;
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledInputField(
                    label: 'Username',
                    controller: _usernameController,
                    prefixIcon: Icons.person_outline_rounded,
                    hintText: 'Enter your username',
                    keyboardType: TextInputType.text,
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
                  if (isUserAccount) ...[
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
          if (isUserAccount) ...[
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
          ],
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

class _AccountTypeSelector extends StatelessWidget {
  const _AccountTypeSelector({
    required this.selectedType,
    required this.onChanged,
  });

  final LoginAccountType selectedType;
  final ValueChanged<LoginAccountType> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.inputFill,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _AccountTypeOption(
              icon: Icons.person_outline_rounded,
              label: 'User',
              selected: selectedType == LoginAccountType.user,
              onTap: () => onChanged(LoginAccountType.user),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _AccountTypeOption(
              icon: Icons.admin_panel_settings_outlined,
              label: 'Admin',
              selected: selectedType == LoginAccountType.admin,
              onTap: () => onChanged(LoginAccountType.admin),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountTypeOption extends StatelessWidget {
  const _AccountTypeOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: selected ? palette.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: selected
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  border: Border.all(color: palette.border),
                )
              : null,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? palette.primary : palette.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? palette.primary : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
