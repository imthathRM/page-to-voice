import 'package:flutter/material.dart';

import '../models/mock_data.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand_logo.dart';
import '../widgets/auth_widgets.dart';

/// Screen 2: Create Account matching the Figma reference.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController(
    text: MockAppData.defaultFullName,
  );
  final TextEditingController _emailController = TextEditingController(
    text: MockAppData.defaultRegisterEmail,
  );
  final TextEditingController _passwordController = TextEditingController(
    text: MockAppData.defaultRegisterPassword,
  );
  final TextEditingController _confirmPasswordController =
      TextEditingController(
    text: MockAppData.defaultRegisterPassword,
  );

  bool _obscurePassword = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool get _isEmailValid {
    final email = _emailController.text.trim();
    return email.contains('@') && email.contains('.');
  }

  bool get _hasMinLength => _passwordController.text.length >= 8;

  bool get _passwordsMatch =>
      _passwordController.text.isNotEmpty &&
      _passwordController.text == _confirmPasswordController.text;

  bool get _hasNumberOrSymbol =>
      RegExp(r'[0-9!@#$%^&*(),.?":{}|<>_\-]').hasMatch(_passwordController.text);

  void _handleCreateAccount() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Mock account created. Please sign in to continue.'),
      ),
    );
    Navigator.of(context).pop();
  }

  void _showPlaceholderSocialNotice(String provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$provider registration is a mock placeholder in Phase 1.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ResponsiveMobileScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CircularBackButton(
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SoftPillBadge(
                icon: Icons.verified_user_outlined,
                label: 'FREE STUDIO TIER',
                fontSize: 11,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppBrandLogo(
            size: 52,
            badgeIcon: Icons.person_add_alt_1_rounded,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Create Your Account',
            style: textTheme.headlineMedium?.copyWith(fontSize: 23),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Start listening to your documents with lifelike synthesis.',
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          SurfaceCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LabeledInputField(
                    label: 'Full Name',
                    controller: _nameController,
                    prefixIcon: Icons.person_outline_rounded,
                    hintText: 'Enter your full name',
                    rightLabelWidget: Text(
                      'Personalized voice greeting',
                      style: textTheme.bodySmall?.copyWith(fontSize: 11.5),
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Enter your full name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledInputField(
                    label: 'Email Address',
                    controller: _emailController,
                    prefixIcon: Icons.mail_outline_rounded,
                    hintText: 'name@example.com',
                    keyboardType: TextInputType.emailAddress,
                    onChanged: (_) => setState(() {}),
                    rightLabelWidget: _isEmailValid
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 13,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Valid address',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          )
                        : null,
                    suffixWidget: _isEmailValid
                        ? const Padding(
                            padding: EdgeInsets.only(right: 12),
                            child: Icon(
                              Icons.check_circle_rounded,
                              size: 20,
                              color: AppColors.primary,
                            ),
                          )
                        : null,
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (email.isEmpty || !email.contains('@')) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledInputField(
                    label: 'Password',
                    controller: _passwordController,
                    prefixIcon: Icons.lock_outline_rounded,
                    hintText: 'Create a password',
                    obscureText: _obscurePassword,
                    onChanged: (_) => setState(() {}),
                    rightLabelWidget: Text(
                      'At least 8 characters',
                      style: textTheme.bodySmall?.copyWith(fontSize: 11.5),
                    ),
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
                        color: AppColors.textSecondary,
                      ),
                    ),
                    validator: (value) {
                      if ((value ?? '').length < 8) {
                        return 'Password must be at least 8 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledInputField(
                    label: 'Confirm Password',
                    controller: _confirmPasswordController,
                    prefixIcon: Icons.lock_outline_rounded,
                    hintText: 'Re-enter your password',
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    suffixWidget: _passwordsMatch
                        ? const Padding(
                            padding: EdgeInsets.only(right: 12),
                            child: Icon(
                              Icons.check_circle_rounded,
                              size: 20,
                              color: AppColors.primary,
                            ),
                          )
                        : null,
                    validator: (value) {
                      if (value != _passwordController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ValidationCheckChip(
                        label: '8+ characters',
                        satisfied: _hasMinLength,
                      ),
                      ValidationCheckChip(
                        label: 'Matching passwords',
                        satisfied: _passwordsMatch,
                      ),
                      ValidationCheckChip(
                        label: '1 number or symbol',
                        satisfied: _hasNumberOrSymbol,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const SoftCalloutBox(
                    icon: Icons.graphic_eq_rounded,
                    backgroundColor: AppColors.tintedCard,
                    borderColor: AppColors.primarySoftBorder,
                    child: Text.rich(
                      TextSpan(
                        text: 'By creating an account, you agree to our ',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                        children: [
                          TextSpan(
                            text: 'Terms of Service',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                          TextSpan(text: ' & '),
                          TextSpan(
                            text: 'Audio Privacy Guidelines',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                          TextSpan(text: '.'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton(
                    onPressed: _handleCreateAccount,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Create Account'),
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
          Row(
            children: [
              const Expanded(child: Divider(color: AppColors.divider)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'or register with',
                  style: textTheme.bodySmall?.copyWith(fontSize: 12.5),
                ),
              ),
              const Expanded(child: Divider(color: AppColors.divider)),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: SocialAuthButton(
                  label: 'Google',
                  onPressed: () => _showPlaceholderSocialNotice('Google'),
                  leading: const Text(
                    'G',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.googleBlue,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: SocialAuthButton(
                  label: 'Apple',
                  onPressed: () => _showPlaceholderSocialNotice('Apple'),
                  leading: const Icon(
                    Icons.apple,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Already have an account? ',
                style: textTheme.bodyMedium?.copyWith(fontSize: 13.5),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: const Text(
                  'Sign In',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
