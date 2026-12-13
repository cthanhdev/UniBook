import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/icons.dart';

/// Standard size presets for offline-first [UniBookBookCover] thumbnails.
enum UniBookBookCoverSize {
  /// Full-width 2-column marketplace card cover (`double.infinity × 144`).
  grid(width: null, height: 144, borderRadius: UniBookRadius.input),

  /// Horizontal listing thumbnail (`64 × 80`, Gian hàng / Thùng rác / Favorites).
  list(width: 64, height: 80, borderRadius: UniBookRadius.input),

  /// Compact pinned chat context thumbnail (`40 × 50`).
  compact(width: 40, height: 50, borderRadius: 8),

  /// Detail screen hero cover (`124 × 164`).
  hero(width: 124, height: 164, borderRadius: UniBookRadius.input);

  const UniBookBookCoverSize({
    required this.width,
    required this.height,
    required this.borderRadius,
  });

  /// Fixed logical width, or `null` when filling available width ([grid]).
  final double? width;

  /// Default logical height in dp.
  final double height;

  /// Default corner radius in dp.
  final double borderRadius;
}

/// Offline-first pastel textbook cover rendered purely with local tokens and
/// [UniBookIcon] vectors (zero network image URLs).
class UniBookBookCover extends StatelessWidget {
  /// Creates an offline-first [UniBookBookCover].
  const UniBookBookCover({
    super.key,
    required this.courseCode,
    this.shortTitle,
    this.subtitle,
    this.paletteName = 'blue',
    this.size = UniBookBookCoverSize.grid,
    this.opacity = 1.0,
    this.topTrailing,
    this.publisherTag,
    this.iconName = 'menu_book',
    this.height,
    this.borderRadius,
    this.imageUrl,
  });

  /// Subject/course code (e.g. `CO2003`, `MT1005`), rendered with `tabular-nums`.
  final String courseCode;

  /// Short textbook title displayed inside the cover.
  final String? shortTitle;

  /// Secondary line (university, faculty, or price in compact mode).
  final String? subtitle;

  /// Palette key mapped via `context.uniTokens.bookCovers.byName(...)`:
  /// `blue`, `mint`, `peach`, `sand`, or `neutral`.
  final String paletteName;

  /// Layout preset (`grid`, `list`, `compact`, `hero`).
  final UniBookBookCoverSize size;

  /// Cover opacity in `0.0..1.0` (e.g. `0.75` for trashed listings).
  final double opacity;

  /// Optional top-right overlay widget (e.g. a 44×44 favorite heart button).
  final Widget? topTrailing;

  /// Optional short publisher/school tag (e.g. `ĐHQG`, `BK`) shown in [UniBookBookCoverSize.list].
  final String? publisherTag;

  /// Material Symbol / SVG icon name rendered in [UniBookBookCoverSize.list].
  final String iconName;

  /// Optional height override (primarily for [UniBookBookCoverSize.grid]).
  final double? height;

  /// Optional border radius override.
  final double? borderRadius;

  /// Optional remote cover image URL with automatic fallback to vector cover (`AUD-29`).
  final String? imageUrl;

  Color _resolveInkAccent(
    BuildContext context,
    UniBookBookCoverPalette palette,
  ) {
    if (context.isDarkMode) {
      return palette.accent;
    }
    if (paletteName.toLowerCase() == 'blue') {
      return palette.accent;
    }
    // Light pastel mint/peach/sand accents are light fills; use high-contrast text ink.
    return palette.text;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final palette = tokens.bookCovers.byName(paletteName);
    final inkAccent = _resolveInkAccent(context, palette);
    final effectiveRadius = borderRadius ?? size.borderRadius;
    final effectiveHeight = height ?? size.height;

    final Widget cover = Container(
      width: size.width,
      height: effectiveHeight,
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(effectiveRadius),
        border: Border.all(color: palette.border, width: 1),
        boxShadow: size == UniBookBookCoverSize.hero
            ? <BoxShadow>[
                BoxShadow(
                  color: context.isDarkMode
                      ? UniBookColors.shadowInkDark
                      : UniBookColors.textPrimary.withValues(alpha: 0.14),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: _buildCoverBody(context, palette, inkAccent),
    );

    final clampedOpacity = opacity.clamp(0.0, 1.0);
    if (clampedOpacity < 1.0) {
      return Opacity(opacity: clampedOpacity, child: cover);
    }
    return cover;
  }

  Widget _buildCoverBody(
    BuildContext context,
    UniBookBookCoverPalette palette,
    Color inkAccent,
  ) {
    final fallback = switch (size) {
      UniBookBookCoverSize.grid => _buildGridCover(context, palette, inkAccent),
      UniBookBookCoverSize.list => _buildListCover(context, palette, inkAccent),
      UniBookBookCoverSize.compact =>
        _buildCompactCover(context, palette, inkAccent),
      UniBookBookCoverSize.hero => _buildHeroCover(context, palette, inkAccent),
    };
    final remoteUrl = imageUrl?.trim();
    if (remoteUrl == null || remoteUrl.isEmpty) {
      return fallback;
    }
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Image.network(
          remoteUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
        if (size == UniBookBookCoverSize.grid && topTrailing != null)
          Positioned(
            top: 0,
            right: 0,
            child: topTrailing!,
          ),
      ],
    );
  }

  Widget _buildGridCover(
    BuildContext context,
    UniBookBookCoverPalette palette,
    Color inkAccent,
  ) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;
    final surface = Theme.of(context).colorScheme.surface;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned(
          right: -14,
          top: -14,
          child: IgnorePointer(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.accent.withValues(alpha: 0.18),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.only(right: topTrailing != null ? 36 : 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: surface.withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    courseCode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.captionTimestamp
                        .copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: inkAccent,
                        )
                        .tabularNums,
                  ),
                ),
              ),
              if (shortTitle != null || subtitle != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: surface.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tokens.borderSubtle, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (shortTitle != null)
                        Text(
                          shortTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.captionTimestamp.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                        ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.captionTimestamp.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: tokens.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (topTrailing != null)
          Positioned(
            top: 0,
            right: 0,
            child: topTrailing!,
          ),
      ],
    );
  }

  Widget _buildListCover(
    BuildContext context,
    UniBookBookCoverPalette palette,
    Color inkAccent,
  ) {
    final textTheme = context.uniText;
    final surface = Theme.of(context).colorScheme.surface;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Row(
                mainAxisAlignment: publisherTag != null
                    ? MainAxisAlignment.spaceBetween
                    : MainAxisAlignment.end,
                children: <Widget>[
                  if (publisherTag != null)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          publisherTag!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.captionTimestamp.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: inkAccent,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                  UniBookIcon(
                    iconName,
                    size: 12,
                    color: inkAccent,
                  ),
                ],
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    courseCode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.captionTimestamp
                        .copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: palette.text,
                          height: 1.15,
                        )
                        .tabularNums,
                  ),
                  if (shortTitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        shortTitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: textTheme.captionTimestamp.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: palette.text.withValues(alpha: 0.78),
                          height: 1.1,
                        ),
                      ),
                    ),
                ],
              ),
              Container(
                width: double.infinity,
                height: 4,
                decoration: BoxDecoration(
                  color: inkAccent.withValues(alpha: 0.50),
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
              ),
            ],
          ),
        ),
        if (topTrailing != null)
          Positioned(
            top: 0,
            right: 0,
            child: topTrailing!,
          ),
      ],
    );
  }

  Widget _buildCompactCover(
    BuildContext context,
    UniBookBookCoverPalette palette,
    Color inkAccent,
  ) {
    final textTheme = context.uniText;
    final secondaryLine = subtitle ?? shortTitle;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              courseCode,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.captionTimestamp
                  .copyWith(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: inkAccent,
                    height: 1.15,
                  )
                  .tabularNums,
            ),
            if (secondaryLine != null)
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  secondaryLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: textTheme.captionTimestamp
                      .copyWith(
                        fontSize: 7.5,
                        fontWeight: FontWeight.w600,
                        color: palette.text,
                        height: 1.15,
                      )
                      .tabularNums,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroCover(
    BuildContext context,
    UniBookBookCoverPalette palette,
    Color inkAccent,
  ) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned(
          right: -16,
          top: -16,
          child: IgnorePointer(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.accent.withValues(alpha: 0.24),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.35,
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.only(
                      right: topTrailing != null ? 32 : 0,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.brandCta,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        courseCode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.badgeMetadata
                            .copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: UniBookColors.surfaceCard,
                            )
                            .tabularNums,
                      ),
                    ),
                  ),
                  if (shortTitle != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      shortTitle!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.cardTitle.copyWith(
                        fontSize: 11.5,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: palette.text,
                      ),
                    ),
                  ],
                ],
              ),
              Container(
                padding: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: tokens.borderSubtle, width: 1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (subtitle != null) ...<Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: tokens.mint.text,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.captionTimestamp
                                  .copyWith(
                                    fontSize: 11,
                                    color: tokens.textMuted,
                                  )
                                  .tabularNums,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    Container(
                      width: double.infinity,
                      height: 4,
                      decoration: BoxDecoration(
                        color: tokens.brandPrimarySoft,
                        borderRadius: UniBookRadius.pillBorderRadius,
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: 0.80,
                        child: Container(
                          decoration: BoxDecoration(
                            color: inkAccent,
                            borderRadius: UniBookRadius.pillBorderRadius,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          ),
        ),
        if (topTrailing != null)
          Positioned(
            top: 0,
            right: 0,
            child: topTrailing!,
          ),
      ],
    );
  }
}
