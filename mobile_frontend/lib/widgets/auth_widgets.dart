import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Centers mobile screens cleanly around ~390px while expanding naturally on phones.
class ResponsiveMobileScaffold extends StatelessWidget {
  const ResponsiveMobileScaffold({
    super.key,
    required this.child,
    this.bottomNavigationBar,
    this.drawer,
    this.scaffoldKey,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenHorizontalPadding,
      vertical: AppSpacing.lg,
    ),
  });

  final Widget child;
  final Widget? bottomNavigationBar;
  final Widget? drawer;
  final GlobalKey<ScaffoldState>? scaffoldKey;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: context.palette.background,
      drawer: drawer,
      bottomNavigationBar: bottomNavigationBar,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.maxMobileWidth,
            ),
            child: SingleChildScrollView(
              padding: padding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Elevated surface card matching the Figma surface styling in Light & Dark modes.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.borderRadius = AppRadii.xl,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.cardShadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Reusable labeled input field with optional trailing hint/action and prefix/suffix icons.
class LabeledInputField extends StatelessWidget {
  const LabeledInputField({
    super.key,
    required this.label,
    required this.controller,
    required this.prefixIcon,
    this.hintText,
    this.rightLabelWidget,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.suffixWidget,
    this.validator,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final IconData prefixIcon;
  final String? hintText;
  final Widget? rightLabelWidget;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final Widget? suffixWidget;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
            ),
            if (rightLabelWidget != null) rightLabelWidget!,
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          validator: validator,
          onChanged: onChanged,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: palette.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: Icon(
              prefixIcon,
              size: 19,
              color: palette.textSecondary,
            ),
            suffixIcon: suffixWidget,
          ),
        ),
      ],
    );
  }
}

/// Soft rounded pill badge with optional leading icon or status dot.
class SoftPillBadge extends StatelessWidget {
  const SoftPillBadge({
    super.key,
    required this.label,
    this.icon,
    this.showDot = false,
    this.backgroundColor,
    this.borderColor,
    this.foregroundColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    this.fontSize = 11.5,
  });

  final String label;
  final IconData? icon;
  final bool showDot;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? foregroundColor;
  final EdgeInsetsGeometry padding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final resolvedBg = backgroundColor ?? palette.primarySoft;
    final resolvedBorder = borderColor ?? palette.primarySoftBorder;
    final resolvedFg = foregroundColor ?? palette.primary;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: resolvedBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: resolvedFg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: fontSize + 2.5, color: resolvedFg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: resolvedFg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular back button used in Create Account and Forgot Password headers.
class CircularBackButton extends StatelessWidget {
  const CircularBackButton({
    super.key,
    required this.onPressed,
  });

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: palette.surface,
      shape: CircleBorder(
        side: BorderSide(color: palette.border),
      ),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            Icons.arrow_back_rounded,
            size: 20,
            color: palette.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Tinted info/security callout banner used across auth & dashboard screens.
class SoftCalloutBox extends StatelessWidget {
  const SoftCalloutBox({
    super.key,
    required this.icon,
    required this.child,
    this.title,
    this.backgroundColor,
    this.borderColor,
    this.iconColor,
  });

  final IconData icon;
  final String? title;
  final Widget child;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final resolvedBg = backgroundColor ?? palette.tintedCard;
    final resolvedBorder = borderColor ?? palette.primarySoftBorder;
    final resolvedIcon = iconColor ?? palette.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: resolvedBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 17, color: resolvedIcon),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: palette.primary,
                    ),
                  ),
                  const SizedBox(height: 3),
                ],
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Password rule validation chip displayed on Create Account.
class ValidationCheckChip extends StatelessWidget {
  const ValidationCheckChip({
    super.key,
    required this.label,
    required this.satisfied,
  });

  final String label;
  final bool satisfied;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bgColor = satisfied ? palette.infoSoft : palette.inputFill;
    final fgColor = satisfied ? palette.primary : palette.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: satisfied ? palette.infoBorder : palette.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            satisfied ? Icons.check_rounded : Icons.circle_outlined,
            size: 14,
            color: fgColor,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Outlined social provider placeholder button (Google / Apple).
class SocialAuthButton extends StatelessWidget {
  const SocialAuthButton({
    super.key,
    required this.label,
    required this.leading,
    required this.onPressed,
  });

  final String label;
  final Widget leading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          leading,
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}
