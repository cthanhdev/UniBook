import 'package:material_ui/material_ui.dart';

/// Layout spacing, component heights, and touch-target minimums from
/// DESIGN.md Sec 5 & Sec 6.
abstract final class UniBookSpacing {
  /// Horizontal screen gutter (`px-4`, 16dp).
  static const double gutter = 16;

  /// Standard grid and list item spacing (`gap-3`, 12dp).
  static const double gridGap = 12;

  /// Compact top navigation bar content height (48dp).
  static const double topBarHeight = 48;

  /// Canonical 5-tab bottom navigation height above safe area (64dp).
  static const double bottomNavHeight = 64;

  /// Minimum interactive tap target dimension (48dp).
  static const double minTouchTarget = 48;

  /// Minimum visual target dimension for icon buttons / canonical back button (44dp).
  static const double minVisualTarget = 44;

  /// Standard primary / secondary / input height (48dp).
  static const double controlHeight = 48;

  /// Standard filter chip height (36dp).
  static const double chipHeight = 36;

  /// Horizontal padding inside inputs and search bars (14dp).
  static const double inputHorizontalPadding = 14;

  /// Standard screen horizontal padding helper.
  static const EdgeInsets screenHorizontal = EdgeInsets.symmetric(
    horizontal: gutter,
  );
}

/// Border radius tokens from DESIGN.md Sec 5.
abstract final class UniBookRadius {
  /// Outer viewport frame radius (36dp).
  static const double viewport = 36;

  /// Modal bottom sheet top corner radius (24dp).
  static const double sheetTop = 24;

  /// Empty-state / hero squircle radius (22dp).
  static const double emptySquircle = 22;

  /// Primary content card and floating `+` FAB radius (16dp).
  static const double card = 16;

  /// Primary/secondary/outline/destructive button & alert banner radius (14dp).
  static const double button = 14;

  /// Input field, search bar, and small book cover radius (12dp).
  static const double input = 12;

  /// Header 36x36 brand emblem squircle radius (10dp).
  static const double logoSmall = 10;

  /// Pill badge, filter chip, and canonical circular back button radius.
  static const double pill = 9999;

  /// Convenience [BorderRadius] for content cards.
  static final BorderRadius cardBorderRadius = BorderRadius.circular(card);

  /// Convenience [BorderRadius] for buttons and alert banners.
  static final BorderRadius buttonBorderRadius = BorderRadius.circular(button);

  /// Convenience [BorderRadius] for inputs and book covers.
  static final BorderRadius inputBorderRadius = BorderRadius.circular(input);

  /// Convenience [BorderRadius] for modal bottom sheet top corners.
  static const BorderRadius sheetTopBorderRadius = BorderRadius.vertical(
    top: Radius.circular(sheetTop),
  );

  /// Convenience [BorderRadius] for pill shapes.
  static final BorderRadius pillBorderRadius = BorderRadius.circular(pill);
}
