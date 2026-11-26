import 'package:material_ui/material_ui.dart';

/// Immutable semantic color triplet (`bg`, `text`, `accent`) used for
/// UniBook status badges, chips, and alert banners.
@immutable
class UniBookColorPair {
  /// Creates a semantic color triplet.
  const UniBookColorPair({
    required this.bg,
    required this.text,
    required this.accent,
  });

  /// Background fill color.
  final Color bg;

  /// Foreground text color with WCAG AA/AAA contrast on [bg].
  final Color text;

  /// Accent color for icons, borders, and emphasis strokes.
  final Color accent;

  /// Returns a copy with any provided fields overridden.
  UniBookColorPair copyWith({
    Color? bg,
    Color? text,
    Color? accent,
  }) {
    return UniBookColorPair(
      bg: bg ?? this.bg,
      text: text ?? this.text,
      accent: accent ?? this.accent,
    );
  }

  /// Linearly interpolates between two [UniBookColorPair] instances.
  static UniBookColorPair lerp(
    UniBookColorPair a,
    UniBookColorPair b,
    double t,
  ) {
    return UniBookColorPair(
      bg: Color.lerp(a.bg, b.bg, t) ?? b.bg,
      text: Color.lerp(a.text, b.text, t) ?? b.text,
      accent: Color.lerp(a.accent, b.accent, t) ?? b.accent,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is UniBookColorPair &&
            other.bg == bg &&
            other.text == text &&
            other.accent == accent);
  }

  @override
  int get hashCode => Object.hash(bg, text, accent);
}

/// Color specification for an offline-first pastel/slate textbook cover.
@immutable
class UniBookBookCoverPalette {
  /// Creates a textbook cover palette.
  const UniBookBookCoverPalette({
    required this.bg,
    required this.border,
    required this.text,
    required this.accent,
  });

  /// Surface background of the book cover card.
  final Color bg;

  /// Hairline border around the cover.
  final Color border;

  /// Title ink color inside the cover.
  final Color text;

  /// Subject-code tag / spine accent color.
  final Color accent;

  /// Returns a copy with any provided fields overridden.
  UniBookBookCoverPalette copyWith({
    Color? bg,
    Color? border,
    Color? text,
    Color? accent,
  }) {
    return UniBookBookCoverPalette(
      bg: bg ?? this.bg,
      border: border ?? this.border,
      text: text ?? this.text,
      accent: accent ?? this.accent,
    );
  }

  /// Linearly interpolates between two [UniBookBookCoverPalette] instances.
  static UniBookBookCoverPalette lerp(
    UniBookBookCoverPalette a,
    UniBookBookCoverPalette b,
    double t,
  ) {
    return UniBookBookCoverPalette(
      bg: Color.lerp(a.bg, b.bg, t) ?? b.bg,
      border: Color.lerp(a.border, b.border, t) ?? b.border,
      text: Color.lerp(a.text, b.text, t) ?? b.text,
      accent: Color.lerp(a.accent, b.accent, t) ?? b.accent,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is UniBookBookCoverPalette &&
            other.bg == bg &&
            other.border == border &&
            other.text == text &&
            other.accent == accent);
  }

  @override
  int get hashCode => Object.hash(bg, border, text, accent);
}

/// Complete set of offline-first book cover palettes (`blue`, `mint`, `peach`,
/// `sand`, `neutral`) matching DESIGN.md Sec 6 & Sec 8.3.
@immutable
class UniBookBookCoverSet {
  /// Creates a five-variant book cover palette set.
  const UniBookBookCoverSet({
    required this.blue,
    required this.mint,
    required this.peach,
    required this.sand,
    required this.neutral,
  });

  /// Light-mode offline-first pastel book covers.
  static const UniBookBookCoverSet light = UniBookBookCoverSet(
    blue: UniBookBookCoverPalette(
      bg: UniBookColors.brandPrimarySoft,
      border: UniBookColors.borderSubtle,
      text: UniBookColors.textPrimary,
      accent: UniBookColors.brandPrimary,
    ),
    mint: UniBookBookCoverPalette(
      bg: Color(0xFFE3F1E8),
      border: UniBookColors.borderSubtle,
      text: Color(0xFF194D33),
      accent: Color(0xFFB9D9C5),
    ),
    peach: UniBookBookCoverPalette(
      bg: Color(0xFFF7E3D8),
      border: UniBookColors.borderSubtle,
      text: Color(0xFF5C2B1B),
      accent: Color(0xFFE8A990),
    ),
    sand: UniBookBookCoverPalette(
      bg: Color(0xFFFBF5E8),
      border: UniBookColors.borderSubtle,
      text: Color(0xFF4A3B18),
      accent: Color(0xFFE7D3AA),
    ),
    neutral: UniBookBookCoverPalette(
      bg: UniBookColors.surfaceSubtle,
      border: UniBookColors.borderSubtle,
      text: UniBookColors.textPrimary,
      accent: UniBookColors.textSecondary,
    ),
  );

  /// Dark-mode offline-first deep slate book covers (DESIGN.md Sec 8.3).
  static const UniBookBookCoverSet dark = UniBookBookCoverSet(
    blue: UniBookBookCoverPalette(
      bg: Color(0xFF1E2740),
      border: UniBookColors.darkBorderDefault,
      text: UniBookColors.darkTextPrimary,
      accent: UniBookColors.darkBrandPrimary,
    ),
    mint: UniBookBookCoverPalette(
      bg: Color(0xFF192D26),
      border: UniBookColors.darkBorderDefault,
      text: UniBookColors.darkTextPrimary,
      accent: Color(0xFF8ED4B0),
    ),
    peach: UniBookBookCoverPalette(
      bg: Color(0xFF2F221D),
      border: UniBookColors.darkBorderDefault,
      text: UniBookColors.darkTextPrimary,
      accent: Color(0xFFF2B69D),
    ),
    sand: UniBookBookCoverPalette(
      bg: Color(0xFF2C2618),
      border: UniBookColors.darkBorderDefault,
      text: UniBookColors.darkTextPrimary,
      accent: Color(0xFFEDD59B),
    ),
    neutral: UniBookBookCoverPalette(
      bg: UniBookColors.darkSurfaceCard,
      border: UniBookColors.darkBorderDefault,
      text: UniBookColors.darkTextPrimary,
      accent: UniBookColors.darkTextSecondary,
    ),
  );

  final UniBookBookCoverPalette blue;
  final UniBookBookCoverPalette mint;
  final UniBookBookCoverPalette peach;
  final UniBookBookCoverPalette sand;
  final UniBookBookCoverPalette neutral;

  /// Looks up a cover palette by tone name (`blue`, `mint`, `peach`, `sand`,
  /// `neutral`), falling back to [neutral] for unrecognized keys.
  UniBookBookCoverPalette byName(String key) {
    switch (key.toLowerCase()) {
      case 'blue':
        return blue;
      case 'mint':
        return mint;
      case 'peach':
        return peach;
      case 'sand':
        return sand;
      case 'neutral':
      default:
        return neutral;
    }
  }

  /// Linearly interpolates between two [UniBookBookCoverSet] instances.
  static UniBookBookCoverSet lerp(
    UniBookBookCoverSet a,
    UniBookBookCoverSet b,
    double t,
  ) {
    return UniBookBookCoverSet(
      blue: UniBookBookCoverPalette.lerp(a.blue, b.blue, t),
      mint: UniBookBookCoverPalette.lerp(a.mint, b.mint, t),
      peach: UniBookBookCoverPalette.lerp(a.peach, b.peach, t),
      sand: UniBookBookCoverPalette.lerp(a.sand, b.sand, t),
      neutral: UniBookBookCoverPalette.lerp(a.neutral, b.neutral, t),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is UniBookBookCoverSet &&
            other.blue == blue &&
            other.mint == mint &&
            other.peach == peach &&
            other.sand == sand &&
            other.neutral == neutral);
  }

  @override
  int get hashCode => Object.hash(blue, mint, peach, sand, neutral);
}

/// Raw Light and Dark palette constants for UniBook Design System v2.0.
///
/// Pure black (`#000000` / `Colors.black`) is strictly prohibited across all
/// tokens; Deep Navy Ink (`#1E2438`) and Midnight Slate (`#0E121E` / `#070910`)
/// are used instead.
abstract final class UniBookColors {
  // ---------------------------------------------------------------------------
  // Light Mode Palette (DESIGN.md Sec 3 & Sec 8.1)
  // ---------------------------------------------------------------------------

  static const Color standaloneBg = Color(0xFFEBF0F8);
  static const Color bgCanvas = Color(0xFFF7F8FC);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF0F3FA);
  static const Color stickyGlass = Color.fromRGBO(255, 255, 255, 0.94);

  static const Color brandCta = Color(0xFF596CAD);
  static const Color brandCtaPressed = Color(0xFF485994);
  static const Color brandPrimary = Color(0xFF596CAD);
  static const Color brandPrimaryPressed = Color(0xFF485994);
  static const Color brandPrimarySoft = Color(0xFFF1F4FB);

  static const Color textPrimary = Color(0xFF1E2438);
  static const Color textSecondary = Color(0xFF5A627A);
  static const Color textMuted = Color(0xFF5C6580);

  static const Color borderDefault = Color(0xFFD8DEEE);
  static const Color borderSubtle = Color(0xFFECEFF7);
  static const Color inputBorderLight = Color(0xFF858FA8);

  static const Color overlayLight = Color.fromRGBO(30, 36, 56, 0.08);
  static const Color overlayScrim = Color.fromRGBO(30, 36, 56, 0.60);

  // ---------------------------------------------------------------------------
  // Dark Mode Palette (DESIGN.md Sec 8.1)
  // ---------------------------------------------------------------------------

  static const Color darkStandaloneBg = Color(0xFF090C14);
  static const Color darkBgCanvas = Color(0xFF0E121E);
  static const Color darkSurfaceCard = Color(0xFF151B2C);
  static const Color darkSurfaceSubtle = Color(0xFF1C2338);
  static const Color darkStickyGlass = Color.fromRGBO(21, 27, 44, 0.92);

  static const Color darkBrandCta = Color(0xFF596CAD);
  static const Color darkBrandCtaPressed = Color(0xFF485994);
  static const Color darkBrandPrimary = Color(0xFF7B8FD1);
  static const Color darkBrandPrimaryPressed = Color(0xFF6579BD);
  static const Color darkBrandPrimarySoft = Color(0xFF202945);

  static const Color darkTextPrimary = Color(0xFFEDF0F7);
  static const Color darkTextSecondary = Color(0xFFA6B0C9);
  static const Color darkTextMuted = Color(0xFF929CB8);

  static const Color darkBorderDefault = Color(0xFF2F3A57);
  static const Color darkBorderSubtle = Color(0xFF232B42);
  static const Color inputBorderDark = Color(0xFF62708F);

  static const Color darkOverlayLight = Color.fromRGBO(237, 240, 247, 0.08);
  static const Color darkOverlayScrim = Color.fromRGBO(7, 9, 16, 0.72);

  /// Anti-glare highlight inspector backdrop shared across modes (Sec 8.3).
  static const Color highlightInspectorCanvas = Color(0xFF1E2438);

  /// Ink-tinted shadow base color (never `#000000`).
  static const Color shadowInkLight = Color.fromRGBO(30, 36, 56, 0.06);
  static const Color shadowInkDark = Color.fromRGBO(5, 7, 14, 0.45);

  // ---------------------------------------------------------------------------
  // Semantic Pastel Pairs (DESIGN.md Sec 3.3 & Sec 8.2)
  // ---------------------------------------------------------------------------

  static const UniBookColorPair mintLight = UniBookColorPair(
    bg: Color(0xFFE3F1E8),
    text: Color(0xFF194D33),
    accent: Color(0xFFB9D9C5),
  );

  static const UniBookColorPair peachLight = UniBookColorPair(
    bg: Color(0xFFF7E3D8),
    text: Color(0xFF5C2B1B),
    accent: Color(0xFFE8A990),
  );

  static const UniBookColorPair sandLight = UniBookColorPair(
    bg: Color(0xFFFBF5E8),
    text: Color(0xFF4A3B18),
    accent: Color(0xFFE7D3AA),
  );

  static const UniBookColorPair alertLight = UniBookColorPair(
    bg: Color(0xFFFDE8E8),
    text: Color(0xFF912018),
    accent: Color(0xFFB42318),
  );

  static const UniBookColorPair mintDark = UniBookColorPair(
    bg: Color(0xFF162B24),
    text: Color(0xFF8ED4B0),
    accent: Color(0xFF2A5947),
  );

  static const UniBookColorPair peachDark = UniBookColorPair(
    bg: Color(0xFF2E201B),
    text: Color(0xFFF2B69D),
    accent: Color(0xFF5E3C30),
  );

  static const UniBookColorPair sandDark = UniBookColorPair(
    bg: Color(0xFF2B2517),
    text: Color(0xFFEDD59B),
    accent: Color(0xFF594A2A),
  );

  static const UniBookColorPair alertDark = UniBookColorPair(
    bg: Color(0xFF331719),
    text: Color(0xFFFCA5A5),
    accent: Color(0xFFD94A4A),
  );
}

/// Theme-aware UniBook semantic design tokens attached via [ThemeExtension].
@immutable
class UniBookSemanticTokens extends ThemeExtension<UniBookSemanticTokens> {
  /// Creates a complete set of UniBook semantic tokens.
  const UniBookSemanticTokens({
    required this.mint,
    required this.peach,
    required this.sand,
    required this.alert,
    required this.stickyGlass,
    required this.scrim,
    required this.bookCovers,
    required this.surfaceSubtle,
    required this.borderSubtle,
    required this.borderDefault,
    required this.inputBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.brandCta,
    required this.brandCtaPressed,
    required this.brandPrimary,
    required this.brandPrimarySoft,
  });

  /// Light mode semantic tokens.
  static const UniBookSemanticTokens light = UniBookSemanticTokens(
    mint: UniBookColors.mintLight,
    peach: UniBookColors.peachLight,
    sand: UniBookColors.sandLight,
    alert: UniBookColors.alertLight,
    stickyGlass: UniBookColors.stickyGlass,
    scrim: UniBookColors.overlayScrim,
    bookCovers: UniBookBookCoverSet.light,
    surfaceSubtle: UniBookColors.surfaceSubtle,
    borderSubtle: UniBookColors.borderSubtle,
    borderDefault: UniBookColors.borderDefault,
    inputBorder: UniBookColors.inputBorderLight,
    textPrimary: UniBookColors.textPrimary,
    textSecondary: UniBookColors.textSecondary,
    textMuted: UniBookColors.textMuted,
    brandCta: UniBookColors.brandCta,
    brandCtaPressed: UniBookColors.brandCtaPressed,
    brandPrimary: UniBookColors.brandPrimary,
    brandPrimarySoft: UniBookColors.brandPrimarySoft,
  );

  /// Dark mode semantic tokens.
  static const UniBookSemanticTokens dark = UniBookSemanticTokens(
    mint: UniBookColors.mintDark,
    peach: UniBookColors.peachDark,
    sand: UniBookColors.sandDark,
    alert: UniBookColors.alertDark,
    stickyGlass: UniBookColors.darkStickyGlass,
    scrim: UniBookColors.darkOverlayScrim,
    bookCovers: UniBookBookCoverSet.dark,
    surfaceSubtle: UniBookColors.darkSurfaceSubtle,
    borderSubtle: UniBookColors.darkBorderSubtle,
    borderDefault: UniBookColors.darkBorderDefault,
    inputBorder: UniBookColors.inputBorderDark,
    textPrimary: UniBookColors.darkTextPrimary,
    textSecondary: UniBookColors.darkTextSecondary,
    textMuted: UniBookColors.darkTextMuted,
    brandCta: UniBookColors.darkBrandCta,
    brandCtaPressed: UniBookColors.darkBrandCtaPressed,
    brandPrimary: UniBookColors.darkBrandPrimary,
    brandPrimarySoft: UniBookColors.darkBrandPrimarySoft,
  );

  final UniBookColorPair mint;
  final UniBookColorPair peach;
  final UniBookColorPair sand;
  final UniBookColorPair alert;
  final Color stickyGlass;
  final Color scrim;
  final UniBookBookCoverSet bookCovers;
  final Color surfaceSubtle;
  final Color borderSubtle;
  final Color borderDefault;
  final Color inputBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color brandCta;
  final Color brandCtaPressed;
  final Color brandPrimary;
  final Color brandPrimarySoft;

  @override
  UniBookSemanticTokens copyWith({
    UniBookColorPair? mint,
    UniBookColorPair? peach,
    UniBookColorPair? sand,
    UniBookColorPair? alert,
    Color? stickyGlass,
    Color? scrim,
    UniBookBookCoverSet? bookCovers,
    Color? surfaceSubtle,
    Color? borderSubtle,
    Color? borderDefault,
    Color? inputBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? brandCta,
    Color? brandCtaPressed,
    Color? brandPrimary,
    Color? brandPrimarySoft,
  }) {
    return UniBookSemanticTokens(
      mint: mint ?? this.mint,
      peach: peach ?? this.peach,
      sand: sand ?? this.sand,
      alert: alert ?? this.alert,
      stickyGlass: stickyGlass ?? this.stickyGlass,
      scrim: scrim ?? this.scrim,
      bookCovers: bookCovers ?? this.bookCovers,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderDefault: borderDefault ?? this.borderDefault,
      inputBorder: inputBorder ?? this.inputBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      brandCta: brandCta ?? this.brandCta,
      brandCtaPressed: brandCtaPressed ?? this.brandCtaPressed,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandPrimarySoft: brandPrimarySoft ?? this.brandPrimarySoft,
    );
  }

  @override
  UniBookSemanticTokens lerp(
    covariant ThemeExtension<UniBookSemanticTokens>? other,
    double t,
  ) {
    if (other is! UniBookSemanticTokens) {
      return this;
    }
    return UniBookSemanticTokens(
      mint: UniBookColorPair.lerp(mint, other.mint, t),
      peach: UniBookColorPair.lerp(peach, other.peach, t),
      sand: UniBookColorPair.lerp(sand, other.sand, t),
      alert: UniBookColorPair.lerp(alert, other.alert, t),
      stickyGlass: Color.lerp(stickyGlass, other.stickyGlass, t) ?? other.stickyGlass,
      scrim: Color.lerp(scrim, other.scrim, t) ?? other.scrim,
      bookCovers: UniBookBookCoverSet.lerp(bookCovers, other.bookCovers, t),
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t) ?? other.surfaceSubtle,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t) ?? other.borderSubtle,
      borderDefault: Color.lerp(borderDefault, other.borderDefault, t) ?? other.borderDefault,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t) ?? other.inputBorder,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? other.textPrimary,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t) ?? other.textSecondary,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? other.textMuted,
      brandCta: Color.lerp(brandCta, other.brandCta, t) ?? other.brandCta,
      brandCtaPressed:
          Color.lerp(brandCtaPressed, other.brandCtaPressed, t) ?? other.brandCtaPressed,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t) ?? other.brandPrimary,
      brandPrimarySoft:
          Color.lerp(brandPrimarySoft, other.brandPrimarySoft, t) ?? other.brandPrimarySoft,
    );
  }
}
