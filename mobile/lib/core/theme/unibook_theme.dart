import 'package:material_ui/material_ui.dart';

import 'unibook_colors.dart';
import 'unibook_spacing.dart';
import 'unibook_typography.dart';

/// UniBook ThemeData factory for Light and Dark modes (DESIGN.md v2.0).
abstract final class UniBookTheme {
  /// Returns the Light Mode [ThemeData] (Academic Cloud & Deep Navy Ink).
  static ThemeData light() {
    final typography = UniBookTypography.light();
    const tokens = UniBookSemanticTokens.light;

    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: UniBookColors.brandPrimary,
      onPrimary: UniBookColors.surfaceCard,
      primaryContainer: UniBookColors.brandPrimarySoft,
      onPrimaryContainer: UniBookColors.textPrimary,
      secondary: Color(0xFFB9D9C5),
      onSecondary: Color(0xFF194D33),
      secondaryContainer: Color(0xFFE3F1E8),
      onSecondaryContainer: Color(0xFF194D33),
      tertiary: Color(0xFFE8A990),
      onTertiary: Color(0xFF5C2B1B),
      tertiaryContainer: Color(0xFFF7E3D8),
      onTertiaryContainer: Color(0xFF5C2B1B),
      error: Color(0xFFB42318),
      onError: UniBookColors.surfaceCard,
      errorContainer: Color(0xFFFDE8E8),
      onErrorContainer: Color(0xFF912018),
      surface: UniBookColors.surfaceCard,
      onSurface: UniBookColors.textPrimary,
      surfaceContainerLowest: UniBookColors.surfaceCard,
      surfaceContainerLow: UniBookColors.bgCanvas,
      surfaceContainer: UniBookColors.surfaceSubtle,
      surfaceContainerHigh: UniBookColors.brandPrimarySoft,
      surfaceContainerHighest: UniBookColors.borderSubtle,
      onSurfaceVariant: UniBookColors.textSecondary,
      outline: UniBookColors.borderDefault,
      outlineVariant: UniBookColors.borderSubtle,
      shadow: UniBookColors.textPrimary,
      scrim: UniBookColors.overlayScrim,
      inverseSurface: UniBookColors.textPrimary,
      onInverseSurface: UniBookColors.surfaceCard,
      inversePrimary: UniBookColors.darkBrandPrimary,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: UniBookColors.bgCanvas,
      surfaceCard: UniBookColors.surfaceCard,
      borderSubtle: UniBookColors.borderSubtle,
      borderDefault: UniBookColors.borderDefault,
      textPrimary: UniBookColors.textPrimary,
      textMuted: UniBookColors.textMuted,
      overlayLight: UniBookColors.overlayLight,
      focusColor: UniBookColors.brandPrimary,
      tokens: tokens,
      typography: typography,
    );
  }

  /// Returns the Dark Mode [ThemeData] (Midnight Academic Ink & Slate).
  static ThemeData dark() {
    final typography = UniBookTypography.dark();
    const tokens = UniBookSemanticTokens.dark;

    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: UniBookColors.darkBrandPrimary,
      onPrimary: UniBookColors.surfaceCard,
      primaryContainer: UniBookColors.darkBrandPrimarySoft,
      onPrimaryContainer: UniBookColors.darkTextPrimary,
      secondary: Color(0xFF2A5947),
      onSecondary: Color(0xFF8ED4B0),
      secondaryContainer: Color(0xFF162B24),
      onSecondaryContainer: Color(0xFF8ED4B0),
      tertiary: Color(0xFF5E3C30),
      onTertiary: Color(0xFFF2B69D),
      tertiaryContainer: Color(0xFF2E201B),
      onTertiaryContainer: Color(0xFFF2B69D),
      error: Color(0xFFD94A4A),
      onError: UniBookColors.darkTextPrimary,
      errorContainer: Color(0xFF331719),
      onErrorContainer: Color(0xFFFCA5A5),
      surface: UniBookColors.darkSurfaceCard,
      onSurface: UniBookColors.darkTextPrimary,
      surfaceContainerLowest: UniBookColors.darkBgCanvas,
      surfaceContainerLow: UniBookColors.darkBgCanvas,
      surfaceContainer: UniBookColors.darkSurfaceCard,
      surfaceContainerHigh: UniBookColors.darkSurfaceSubtle,
      surfaceContainerHighest: UniBookColors.darkBorderSubtle,
      onSurfaceVariant: UniBookColors.darkTextSecondary,
      outline: UniBookColors.darkBorderDefault,
      outlineVariant: UniBookColors.darkBorderSubtle,
      shadow: UniBookColors.darkStandaloneBg,
      scrim: UniBookColors.darkOverlayScrim,
      inverseSurface: UniBookColors.darkTextPrimary,
      onInverseSurface: UniBookColors.darkBgCanvas,
      inversePrimary: UniBookColors.brandPrimary,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: UniBookColors.darkBgCanvas,
      surfaceCard: UniBookColors.darkSurfaceCard,
      borderSubtle: UniBookColors.darkBorderSubtle,
      borderDefault: UniBookColors.darkBorderDefault,
      textPrimary: UniBookColors.darkTextPrimary,
      textMuted: UniBookColors.darkTextMuted,
      overlayLight: UniBookColors.darkOverlayLight,
      focusColor: UniBookColors.darkBrandPrimary,
      tokens: tokens,
      typography: typography,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackgroundColor,
    required Color surfaceCard,
    required Color borderSubtle,
    required Color borderDefault,
    required Color textPrimary,
    required Color textMuted,
    required Color overlayLight,
    required Color focusColor,
    required UniBookSemanticTokens tokens,
    required UniBookTypography typography,
  }) {
    final textTheme = typography.toMaterialTextTheme(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      canvasColor: scaffoldBackgroundColor,
      dividerColor: borderSubtle,
      splashColor: overlayLight,
      highlightColor: overlayLight,
      textTheme: textTheme,
      fontFamily: UniBookTypography.fontFamily,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackgroundColor,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: typography.screenTitle,
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UniBookRadius.card),
          side: BorderSide(color: borderSubtle, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: borderSubtle,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceCard,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surfaceCard,
        modalBarrierColor: tokens.scrim,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: UniBookRadius.sheetTopBorderRadius,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceCard,
        hintStyle: typography.bodyRegular.copyWith(color: textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: UniBookSpacing.inputHorizontalPadding,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UniBookRadius.input),
          borderSide: BorderSide(color: borderDefault, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UniBookRadius.input),
          borderSide: BorderSide(color: borderDefault, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UniBookRadius.input),
          borderSide: BorderSide(color: focusColor, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UniBookRadius.input),
          borderSide: BorderSide(color: tokens.alert.accent, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UniBookRadius.input),
          borderSide: BorderSide(color: tokens.alert.accent, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.brandCta,
          foregroundColor: UniBookColors.surfaceCard,
          elevation: 0,
          minimumSize: const Size(0, UniBookSpacing.controlHeight),
          textStyle: typography.buttonPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UniBookRadius.button),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: surfaceCard,
          foregroundColor: textPrimary,
          elevation: 0,
          minimumSize: const Size(0, UniBookSpacing.controlHeight),
          textStyle: typography.buttonPrimary,
          side: BorderSide(color: borderDefault, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UniBookRadius.button),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.brandPrimary,
          minimumSize: const Size(
            UniBookSpacing.minVisualTarget,
            UniBookSpacing.minVisualTarget,
          ),
          textStyle: typography.buttonPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UniBookRadius.button),
          ),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[
        tokens,
        typography,
      ],
    );
  }
}

/// Convenient [BuildContext] accessors for UniBook tokens, typography, and brightness.
extension UniBookThemeContext on BuildContext {
  /// Returns true when the active [Theme] uses [Brightness.dark].
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  /// Active [UniBookSemanticTokens] with safe fallback if omitted from [ThemeData].
  UniBookSemanticTokens get uniTokens =>
      Theme.of(this).extension<UniBookSemanticTokens>() ??
      (isDarkMode ? UniBookSemanticTokens.dark : UniBookSemanticTokens.light);

  /// Active [UniBookTypography] with safe fallback if omitted from [ThemeData].
  UniBookTypography get uniText =>
      Theme.of(this).extension<UniBookTypography>() ??
      (isDarkMode ? UniBookTypography.dark() : UniBookTypography.light());
}
