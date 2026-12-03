import 'package:flutter/material.dart';

import '../models/mock_data.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand_logo.dart';
import '../widgets/auth_widgets.dart';

/// Screen 4: Administrator Sign In matching the Figma reference.
class AdminSignInScreen extends StatefulWidget {
  const AdminSignInScreen({super.key});

  @override
  State<AdminSignInScreen> createState() => _AdminSignInScreenState();
}

class _AdminSignInScreenState extends State<AdminSignInScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController(
    text: MockAppData.defaultAdminEmail,
  );
  final TextEditingController _passwordController = TextEditingController(
    text: MockAppData.defaultAdminPassword,
  );

  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleAdminSignIn() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Admin credentials validated (mock). Admin Dashboard is outside Phase 1 scope.',
        ),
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
              TextButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                label: const Text(
                  'Back to User Login',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SoftPillBadge(
                showDot: true,
                label: 'Internal SSO',
                fontSize: 11,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppBrandLogo(
            size: 52,
            badgeIcon: Icons.shield_outlined,
          ),
          const SizedBox(height: AppSpacing.md),
          const SoftPillBadge(
            icon: Icons.public_rounded,
            label: 'Admin Portal',
            backgroundColor: AppColors.surface,
            borderColor: AppColors.border,
            foregroundColor: AppColors.primary,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Administrator Sign In',
            style: textTheme.headlineMedium?.copyWith(fontSize: 23),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Sign in to manage users, voice synthesis pipelines, and platform activity.',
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
                  const SoftCalloutBox(
                    icon: Icons.verified_user_outlined,
                    title: 'MFA & Hardware Key Enforced',
                    child: Text(
                      'Direct credential grants require hardware token verification at handoff.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledInputField(
                    label: 'Admin Email',
                    controller: _emailController,
                    prefixIcon: Icons.admin_panel_settings_outlined,
                    hintText: 'admin@pagetovoice.internal',
                    keyboardType: TextInputType.emailAddress,
                    rightLabelWidget: Text(
                      'Corp LDAP',
                      style: textTheme.bodySmall?.copyWith(fontSize: 11.5),
                    ),
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (email.isEmpty || !email.contains('@')) {
                        return 'Enter a valid admin email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledInputField(
                    label: 'Password',
                    controller: _passwordController,
                    prefixIcon: Icons.lock_outline_rounded,
                    hintText: 'Enter admin password',
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    rightLabelWidget: GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Hardware token reset is a placeholder in Phase 1.',
                            ),
                          ),
                        );
                      },
                      child: const Text(
                        'Reset Token?',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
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
                      if ((value ?? '').isEmpty) {
                        return 'Enter your password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const SoftCalloutBox(
                    icon: Icons.lock_outline_rounded,
                    backgroundColor: AppColors.inputFill,
                    borderColor: AppColors.border,
                    iconColor: AppColors.textSecondary,
                    child: Text.rich(
                      TextSpan(
                        text: 'Restricted access: ',
                        style: TextStyle(
                          fontSize: 11.8,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.45,
                        ),
                        children: [
                          TextSpan(
                            text:
                                'Only authorized administrators with multi-factor tokens can proceed. All authentication sessions are audited and IP-logged.',
                            style: TextStyle(
                              fontWeight: FontWeight.w400,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton.icon(
                    onPressed: _handleAdminSignIn,
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: const Text('Sign In as Admin'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            borderRadius: AppRadii.lg,
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.infoSoft,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  child: const Icon(
                    Icons.vpn_key_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FIDO2 / WebAuthn Active',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Hardware keys prompted automatically',
                        style: textTheme.bodySmall?.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(
              Icons.headphones_outlined,
              size: 17,
              color: AppColors.textSecondary,
            ),
            label: const Text(
              'Back to User Application',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Cluster node: us-east-speech-04 • v2.14.0',
            style: textTheme.bodySmall?.copyWith(fontSize: 11.5),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
