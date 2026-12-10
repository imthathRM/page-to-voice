import 'package:flutter/material.dart';

/// Centralized Light Mode Dark Navy Blue + White + Light Grey colour tokens.
abstract final class AppColors {
  static const Color background = Color(0xFFF6F8FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFEEF2F7);
  static const Color tintedCard = Color(0xFFF2F5FA);

  static const Color primary = Color(0xFF0F2747);
  static const Color primaryDark = Color(0xFF091A32);
  static const Color primarySoft = Color(0xFFE8EEF6);
  static const Color primarySoftBorder = Color(0xFFCEDAE8);
  static const Color whiteOverlay = Color(0x24FFFFFF);

  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF6B7280);

  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color cardShadow = Color(0x0D0F172A);
  static const Color primaryShadow = Color(0x240F2747);

  static const Color infoSoft = Color(0xFFEDF2F8);
  static const Color infoBorder = Color(0xFFD5DFEC);

  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);

  static const Color googleBlue = Color(0xFF4285F4);
}

/// Centralized Dark Mode Navy Blue colour tokens preserving the app's navy identity.
abstract final class AppDarkColors {
  static const Color background = Color(0xFF081426);
  static const Color surface = Color(0xFF0F203A);
  static const Color inputFill = Color(0xFF162B4B);
  static const Color tintedCard = Color(0xFF132644);

  static const Color primary = Color(0xFF7CB0F0);
  static const Color primaryButton = Color(0xFF1E4478);
  static const Color primaryDark = Color(0xFF091A32);
  static const Color primarySoft = Color(0xFF183157);
  static const Color primarySoftBorder = Color(0xFF2B4C7E);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF94A3B8);

  static const Color border = Color(0xFF22395C);
  static const Color divider = Color(0xFF1E3456);
  static const Color cardShadow = Color(0x33020617);
  static const Color primaryShadow = Color(0x40040B17);

  static const Color infoSoft = Color(0xFF162C4E);
  static const Color infoBorder = Color(0xFF284775);

  static const Color danger = Color(0xFFF87171);
  static const Color dangerSoft = Color(0xFF331822);
  static const Color dangerBorder = Color(0xFF6E2B38);
}

/// Theme-aware colour tokens resolved dynamically for Light Mode and Dark Mode.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.inputFill,
    required this.tintedCard,
    required this.primary,
    required this.primaryButton,
    required this.primaryDark,
    required this.primarySoft,
    required this.primarySoftBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.divider,
    required this.cardShadow,
    required this.primaryShadow,
    required this.infoSoft,
    required this.infoBorder,
    required this.danger,
    required this.dangerSoft,
    required this.dangerBorder,
  });

  final bool isDark;
  final Color background;
  final Color surface;
  final Color inputFill;
  final Color tintedCard;
  final Color primary;
  final Color primaryButton;
  final Color primaryDark;
  final Color primarySoft;
  final Color primarySoftBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final Color divider;
  final Color cardShadow;
  final Color primaryShadow;
  final Color infoSoft;
  final Color infoBorder;
  final Color danger;
  final Color dangerSoft;
  final Color dangerBorder;

  static const AppPalette light = AppPalette(
    isDark: false,
    background: AppColors.background,
    surface: AppColors.surface,
    inputFill: AppColors.inputFill,
    tintedCard: AppColors.tintedCard,
    primary: AppColors.primary,
    primaryButton: AppColors.primary,
    primaryDark: AppColors.primaryDark,
    primarySoft: AppColors.primarySoft,
    primarySoftBorder: AppColors.primarySoftBorder,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    border: AppColors.border,
    divider: AppColors.divider,
    cardShadow: AppColors.cardShadow,
    primaryShadow: AppColors.primaryShadow,
    infoSoft: AppColors.infoSoft,
    infoBorder: AppColors.infoBorder,
    danger: AppColors.danger,
    dangerSoft: AppColors.dangerSoft,
    dangerBorder: AppColors.dangerBorder,
  );

  static const AppPalette dark = AppPalette(
    isDark: true,
    background: AppDarkColors.background,
    surface: AppDarkColors.surface,
    inputFill: AppDarkColors.inputFill,
    tintedCard: AppDarkColors.tintedCard,
    primary: AppDarkColors.primary,
    primaryButton: AppDarkColors.primaryButton,
    primaryDark: AppDarkColors.primaryDark,
    primarySoft: AppDarkColors.primarySoft,
    primarySoftBorder: AppDarkColors.primarySoftBorder,
    textPrimary: AppDarkColors.textPrimary,
    textSecondary: AppDarkColors.textSecondary,
    textMuted: AppDarkColors.textMuted,
    border: AppDarkColors.border,
    divider: AppDarkColors.divider,
    cardShadow: AppDarkColors.cardShadow,
    primaryShadow: AppDarkColors.primaryShadow,
    infoSoft: AppDarkColors.infoSoft,
    infoBorder: AppDarkColors.infoBorder,
    danger: AppDarkColors.danger,
    dangerSoft: AppDarkColors.dangerSoft,
    dangerBorder: AppDarkColors.dangerBorder,
  );

  @override
  AppPalette copyWith({
    bool? isDark,
    Color? background,
    Color? surface,
    Color? inputFill,
    Color? tintedCard,
    Color? primary,
    Color? primaryButton,
    Color? primaryDark,
    Color? primarySoft,
    Color? primarySoftBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? border,
    Color? divider,
    Color? cardShadow,
    Color? primaryShadow,
    Color? infoSoft,
    Color? infoBorder,
    Color? danger,
    Color? dangerSoft,
    Color? dangerBorder,
  }) {
    return AppPalette(
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      inputFill: inputFill ?? this.inputFill,
      tintedCard: tintedCard ?? this.tintedCard,
      primary: primary ?? this.primary,
      primaryButton: primaryButton ?? this.primaryButton,
      primaryDark: primaryDark ?? this.primaryDark,
      primarySoft: primarySoft ?? this.primarySoft,
      primarySoftBorder: primarySoftBorder ?? this.primarySoftBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      cardShadow: cardShadow ?? this.cardShadow,
      primaryShadow: primaryShadow ?? this.primaryShadow,
      infoSoft: infoSoft ?? this.infoSoft,
      infoBorder: infoBorder ?? this.infoBorder,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      dangerBorder: dangerBorder ?? this.dangerBorder,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) {
      return this;
    }
    return AppPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      inputFill: Color.lerp(inputFill, other.inputFill, t) ?? inputFill,
      tintedCard: Color.lerp(tintedCard, other.tintedCard, t) ?? tintedCard,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      primaryButton:
          Color.lerp(primaryButton, other.primaryButton, t) ?? primaryButton,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t) ?? primaryDark,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t) ?? primarySoft,
      primarySoftBorder:
          Color.lerp(primarySoftBorder, other.primarySoftBorder, t) ??
              primarySoftBorder,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      border: Color.lerp(border, other.border, t) ?? border,
      divider: Color.lerp(divider, other.divider, t) ?? divider,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t) ?? cardShadow,
      primaryShadow:
          Color.lerp(primaryShadow, other.primaryShadow, t) ?? primaryShadow,
      infoSoft: Color.lerp(infoSoft, other.infoSoft, t) ?? infoSoft,
      infoBorder: Color.lerp(infoBorder, other.infoBorder, t) ?? infoBorder,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t) ?? dangerSoft,
      dangerBorder:
          Color.lerp(dangerBorder, other.dangerBorder, t) ?? dangerBorder,
    );
  }
}

/// Helper to read [AppPalette] directly from [BuildContext].
extension AppPaletteContext on BuildContext {
  AppPalette get palette {
    final theme = Theme.of(this);
    return theme.extension<AppPalette>() ??
        (theme.brightness == Brightness.dark
            ? AppPalette.dark
            : AppPalette.light);
  }
}

/// Consistent spacing constants targeting the ~390px mobile frame.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const double maxMobileWidth = 420;
  static const double screenHorizontalPadding = 20;
}

/// Consistent border radii across cards, inputs, pills, and buttons.
abstract final class AppRadii {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 22;
  static const double pill = 999;
}

/// Shared application theme for Page to Voice.
abstract final class AppTheme {
  static ThemeData get lightTheme => _buildTheme(AppPalette.light);

  static ThemeData get darkTheme => _buildTheme(AppPalette.dark);

  static ThemeData _buildTheme(AppPalette palette) {
    final isDark = palette.isDark;
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.primary,
      onPrimary: isDark ? AppDarkColors.primaryDark : Colors.white,
      secondary: palette.primaryButton,
      onSecondary: Colors.white,
      error: palette.danger,
      onError: Colors.white,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      outline: palette.border,
      outlineVariant: palette.divider,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.surface,
      fontFamily: 'Roboto',
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          side: BorderSide(color: palette.border),
        ),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
        ),
        contentTextStyle: TextStyle(
          fontSize: 14,
          color: palette.textSecondary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.xl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            isDark ? AppDarkColors.inputFill : AppColors.primaryDark,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.divider,
        thickness: 1,
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
          letterSpacing: -0.4,
          height: 1.2,
        ),
        headlineSmall: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
          letterSpacing: -0.3,
          height: 1.25,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
          height: 1.3,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: palette.textSecondary,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: palette.textMuted,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
          letterSpacing: 0.1,
        ),
        labelMedium: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primaryButton,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primaryButton,
          foregroundColor: Colors.white,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          backgroundColor: palette.surface,
          side: BorderSide(color: palette.border),
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return palette.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primaryButton;
          }
          return palette.border;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primaryButton;
          }
          return palette.border;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.primary,
        inactiveTrackColor: palette.inputFill,
        thumbColor: palette.primary,
        disabledActiveTrackColor: palette.primary.withValues(alpha: 0.4),
        disabledInactiveTrackColor: palette.inputFill,
        disabledThumbColor: palette.textMuted,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: TextStyle(
          color: palette.textMuted,
          fontSize: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: isDark
              ? BorderSide(color: palette.border)
              : BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: isDark
              ? BorderSide(color: palette.border)
              : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(
            color: palette.primary,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(
            color: palette.danger,
            width: 1.2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(
            color: palette.danger,
            width: 1.4,
          ),
        ),
      ),
    );
  }
}
