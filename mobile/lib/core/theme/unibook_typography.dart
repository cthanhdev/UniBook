import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'unibook_colors.dart';

/// Convenience extension on [TextStyle] for enforcing `tabular-nums`.
extension TextStyleTabularNums on TextStyle {
  /// Returns a copy with [FontFeature.tabularFigures] enabled.
  ///
  /// Required by DESIGN.md Sec 2 & 4 for prices, condition percentages,
  /// star ratings, student IDs, OTP countdowns, page numbers, and counts.
  TextStyle get tabularNums {
    final existing = fontFeatures ?? const <FontFeature>[];
    if (existing.contains(const FontFeature.tabularFigures())) {
      return this;
    }
    return copyWith(
      fontFeatures: <FontFeature>[
        ...existing,
        const FontFeature.tabularFigures(),
      ],
    );
  }
}

/// UniBook Design System v2.0 typography tokens (`Plus Jakarta Sans`)
/// implementing all 10 semantic roles from DESIGN.md Sec 4.
@immutable
class UniBookTypography extends ThemeExtension<UniBookTypography> {
  /// Creates a typography set from explicit text styles.
  const UniBookTypography({
    required this.displayHero,
    required this.screenTitle,
    required this.sectionHeader,
    required this.buttonPrimary,
    required this.priceExchange,
    required this.cardTitle,
    required this.bodyRegular,
    required this.buttonDestructive,
    required this.badgeMetadata,
    required this.captionTimestamp,
  });

  /// Builds the 10 UniBook typography roles for a given ink palette.
  ///
  /// [buttonPrimary] and [badgeMetadata] intentionally leave `color` unset so
  /// they inherit foreground colors from enclosing buttons and semantic badges.
  factory UniBookTypography.fromColors({
    required Color textPrimary,
    required Color textMuted,
    required Color alertText,
  }) {
    return UniBookTypography(
      displayHero: _jakarta(
        fontSize: 24,
        lineHeight: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.02 * 24,
        color: textPrimary,
      ),
      screenTitle: _jakarta(
        fontSize: 20,
        lineHeight: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.015 * 20,
        color: textPrimary,
      ),
      sectionHeader: _jakarta(
        fontSize: 16,
        lineHeight: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.01 * 16,
        color: textPrimary,
      ),
      buttonPrimary: _jakarta(
        fontSize: 15,
        lineHeight: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      priceExchange: _jakarta(
        fontSize: 15,
        lineHeight: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.01 * 15,
        color: textPrimary,
      ).tabularNums,
      cardTitle: _jakarta(
        fontSize: 14,
        lineHeight: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: textPrimary,
      ),
      bodyRegular: _jakarta(
        fontSize: 14,
        lineHeight: 20,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        color: textPrimary,
      ),
      buttonDestructive: _jakarta(
        fontSize: 14,
        lineHeight: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: alertText,
      ),
      badgeMetadata: _jakarta(
        fontSize: 12,
        lineHeight: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      captionTimestamp: _jakarta(
        fontSize: 11,
        lineHeight: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.01 * 11,
        color: textMuted,
      ),
    );
  }

  /// Light mode typography roles.
  factory UniBookTypography.light() => UniBookTypography.fromColors(
        textPrimary: UniBookColors.textPrimary,
        textMuted: UniBookColors.textMuted,
        alertText: UniBookColors.alertLight.text,
      );

  /// Dark mode typography roles.
  factory UniBookTypography.dark() => UniBookTypography.fromColors(
        textPrimary: UniBookColors.darkTextPrimary,
        textMuted: UniBookColors.darkTextMuted,
        alertText: UniBookColors.alertDark.text,
      );

  /// Primary font family name.
  static const String fontFamily = 'Plus Jakarta Sans';

  static const List<String> _fallbackFamilies = <String>[
    fontFamily,
    'sans-serif',
  ];

  static TextStyle _jakarta({
    required double fontSize,
    required double lineHeight,
    required FontWeight fontWeight,
    required double letterSpacing,
    Color? color,
  }) {
    final baseStyle = TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: _fallbackFamilies,
      fontSize: fontSize,
      height: lineHeight / fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      color: color,
    );

    try {
      return GoogleFonts.plusJakartaSans(textStyle: baseStyle).copyWith(
        fontFamilyFallback: _fallbackFamilies,
      );
    } catch (_) {
      // Safe offline/test fallback using the declared family name.
      return baseStyle;
    }
  }

  /// `display-hero`: 24/32, Bold (700), -0.02em.
  final TextStyle displayHero;

  /// `screen-title`: 20/28, Bold (700), -0.015em.
  final TextStyle screenTitle;

  /// `section-header`: 16/22, SemiBold (600), -0.01em.
  final TextStyle sectionHeader;

  /// `button-primary`: 15/20, SemiBold (600), 0.
  final TextStyle buttonPrimary;

  /// `price-exchange`: 15/20, Bold (700), -0.01em, `tabular-nums` enabled.
  final TextStyle priceExchange;

  /// `card-title`: 14/20, SemiBold (600), 0 (apply `maxLines: 2` in UI).
  final TextStyle cardTitle;

  /// `body-regular`: 14/20, Regular (400), 0.
  final TextStyle bodyRegular;

  /// `button-destructive`: 14/20, SemiBold (600), 0.
  final TextStyle buttonDestructive;

  /// `badge-metadata`: 12/16, SemiBold (600), 0.
  final TextStyle badgeMetadata;

  /// `caption-timestamp`: 11/14, Medium (500), +0.01em.
  final TextStyle captionTimestamp;

  /// Maps the 10 UniBook roles onto Material [TextTheme] slots.
  TextTheme toMaterialTextTheme({
    required Color bodyColor,
    required Color displayColor,
  }) {
    final base = TextTheme(
      displaySmall: displayHero,
      headlineMedium: displayHero,
      headlineSmall: screenTitle,
      titleLarge: screenTitle,
      titleMedium: sectionHeader,
      titleSmall: cardTitle,
      bodyLarge: bodyRegular,
      bodyMedium: bodyRegular,
      bodySmall: captionTimestamp,
      labelLarge: buttonPrimary,
      labelMedium: badgeMetadata,
      labelSmall: captionTimestamp,
    );

    try {
      return GoogleFonts.plusJakartaSansTextTheme(base).apply(
        bodyColor: bodyColor,
        displayColor: displayColor,
      );
    } catch (_) {
      return base.apply(
        bodyColor: bodyColor,
        displayColor: displayColor,
      );
    }
  }

  @override
  UniBookTypography copyWith({
    TextStyle? displayHero,
    TextStyle? screenTitle,
    TextStyle? sectionHeader,
    TextStyle? buttonPrimary,
    TextStyle? priceExchange,
    TextStyle? cardTitle,
    TextStyle? bodyRegular,
    TextStyle? buttonDestructive,
    TextStyle? badgeMetadata,
    TextStyle? captionTimestamp,
  }) {
    return UniBookTypography(
      displayHero: displayHero ?? this.displayHero,
      screenTitle: screenTitle ?? this.screenTitle,
      sectionHeader: sectionHeader ?? this.sectionHeader,
      buttonPrimary: buttonPrimary ?? this.buttonPrimary,
      priceExchange: priceExchange ?? this.priceExchange,
      cardTitle: cardTitle ?? this.cardTitle,
      bodyRegular: bodyRegular ?? this.bodyRegular,
      buttonDestructive: buttonDestructive ?? this.buttonDestructive,
      badgeMetadata: badgeMetadata ?? this.badgeMetadata,
      captionTimestamp: captionTimestamp ?? this.captionTimestamp,
    );
  }

  @override
  UniBookTypography lerp(
    covariant ThemeExtension<UniBookTypography>? other,
    double t,
  ) {
    if (other is! UniBookTypography) {
      return this;
    }
    return UniBookTypography(
      displayHero: TextStyle.lerp(displayHero, other.displayHero, t) ?? other.displayHero,
      screenTitle: TextStyle.lerp(screenTitle, other.screenTitle, t) ?? other.screenTitle,
      sectionHeader:
          TextStyle.lerp(sectionHeader, other.sectionHeader, t) ?? other.sectionHeader,
      buttonPrimary:
          TextStyle.lerp(buttonPrimary, other.buttonPrimary, t) ?? other.buttonPrimary,
      priceExchange:
          TextStyle.lerp(priceExchange, other.priceExchange, t) ?? other.priceExchange,
      cardTitle: TextStyle.lerp(cardTitle, other.cardTitle, t) ?? other.cardTitle,
      bodyRegular: TextStyle.lerp(bodyRegular, other.bodyRegular, t) ?? other.bodyRegular,
      buttonDestructive:
          TextStyle.lerp(buttonDestructive, other.buttonDestructive, t) ??
              other.buttonDestructive,
      badgeMetadata:
          TextStyle.lerp(badgeMetadata, other.badgeMetadata, t) ?? other.badgeMetadata,
      captionTimestamp:
          TextStyle.lerp(captionTimestamp, other.captionTimestamp, t) ??
              other.captionTimestamp,
    );
  }
}
