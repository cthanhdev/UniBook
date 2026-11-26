import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/icons.dart';
import 'unibook_badge.dart';

/// Density variants for [UniBookSellerRow].
enum UniBookSellerRowVariant {
  /// Single-line footer row inside 2-column marketplace textbook cards.
  compact,

  /// Two-line profile header row for book detail and seller cards.
  detailed,
}

/// Seller identity row displaying an initials avatar circle, display name,
/// optional verified `check_circle` icon, and optional `tabular-nums` star rating.
class UniBookSellerRow extends StatelessWidget {
  /// Creates a [UniBookSellerRow].
  const UniBookSellerRow({
    super.key,
    required this.displayName,
    this.initials,
    this.isVerified = false,
    this.rating,
    this.ratingCount,
    this.subtitle,
    this.campusBadgeLabel,
    this.trailing,
    this.variant = UniBookSellerRowVariant.compact,
    this.showTopDivider = false,
    this.useWarmAvatar = false,
    this.onTap,
  });

  /// Seller display name (e.g. `Hoàng Nam`, `Trần Hoàng Nam`).
  final String displayName;

  /// Optional 1–2 character avatar initials; auto-derived from [displayName] when omitted.
  final String? initials;

  /// Whether to render the verified student `check_circle` icon next to [displayName].
  final bool isVerified;

  /// Optional seller star rating (e.g. `4.9` rendered as `4.9 ★` with `tabular-nums`).
  final double? rating;

  /// Optional review count displayed in [UniBookSellerRowVariant.detailed].
  final int? ratingCount;

  /// Optional secondary caption line shown in [UniBookSellerRowVariant.detailed].
  final String? subtitle;

  /// Optional verified campus pill (e.g. `ĐH Bách Khoa K21`) on the trailing edge.
  final String? campusBadgeLabel;

  /// Optional custom trailing widget for [UniBookSellerRowVariant.detailed].
  final Widget? trailing;

  /// Compact card-footer or detailed profile-header layout.
  final UniBookSellerRowVariant variant;

  /// Whether to draw a hairline top divider above the row.
  final bool showTopDivider;

  /// Uses the warm peach avatar palette instead of soft brand blue.
  final bool useWarmAvatar;

  /// Optional tap callback.
  final VoidCallback? onTap;

  /// Derives up to 2 uppercase initials from [name].
  static String deriveInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'UB';
    }
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;

    Widget content = variant == UniBookSellerRowVariant.compact
        ? _buildCompact(context)
        : _buildDetailed(context);

    if (showTopDivider) {
      content = Container(
        padding: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: tokens.borderSubtle, width: 1),
          ),
        ),
        child: content,
      );
    }

    if (onTap == null) {
      return content;
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: UniBookSpacing.minTouchTarget,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: UniBookRadius.inputBorderRadius,
        child: Center(child: content),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context, {required double size}) {
    final tokens = context.uniTokens;
    final bgColor = useWarmAvatar ? tokens.peach.bg : tokens.brandPrimarySoft;
    final fgColor = useWarmAvatar ? tokens.peach.text : tokens.brandPrimary;
    final text = (initials != null && initials!.trim().isNotEmpty)
        ? initials!.trim()
        : deriveInitials(displayName);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
        border: variant == UniBookSellerRowVariant.detailed
            ? Border.all(color: tokens.borderSubtle, width: 1)
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        maxLines: 1,
        style: context.uniText.captionTimestamp.copyWith(
          fontSize: variant == UniBookSellerRowVariant.compact ? 9.5 : 13.5,
          fontWeight: FontWeight.w700,
          color: fgColor,
          height: 1,
        ),
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;
    final useWrap = MediaQuery.textScalerOf(context).scale(1) > 1.35;

    final identity = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _buildAvatar(context, size: 20),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.captionTimestamp.copyWith(
              fontSize: 11,
              color: tokens.textPrimary,
            ),
          ),
        ),
        if (isVerified) ...<Widget>[
          const SizedBox(width: 3),
          UniBookIcon(
            'check_circle',
            size: 12,
            color: tokens.mint.text,
            semanticsLabel: 'Đã xác minh sinh viên',
          ),
        ],
      ],
    );

    final ratingWidget = rating == null
        ? null
        : Text(
            '${rating!.toStringAsFixed(1)} ★',
            maxLines: 1,
            style: textTheme.captionTimestamp
                .copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: tokens.brandPrimary,
                )
                .tabularNums,
          );

    if (useWrap) {
      return Wrap(
        spacing: 6,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: <Widget>[
          identity,
          ?ratingWidget,
        ],
      );
    }

    return Row(
      children: <Widget>[
        Expanded(child: identity),
        if (ratingWidget != null) ...<Widget>[
          const SizedBox(width: 6),
          ratingWidget,
        ],
      ],
    );
  }

  Widget _buildDetailed(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;

    final Widget? effectiveTrailing = trailing ??
        (campusBadgeLabel != null
            ? UniBookBadge.verifiedStudent(
                campusBadgeLabel!,
                showIcon: false,
              )
            : null);

    return Row(
      children: <Widget>[
        _buildAvatar(context, size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.cardTitle.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  if (isVerified) ...<Widget>[
                    const SizedBox(width: 4),
                    UniBookIcon(
                      'check_circle',
                      size: 14,
                      color: tokens.brandPrimary,
                      semanticsLabel: 'Đã xác minh sinh viên',
                    ),
                  ],
                ],
              ),
              if (rating != null || subtitle != null) ...<Widget>[
                const SizedBox(height: 2),
                _buildDetailedSubtitle(context),
              ],
            ],
          ),
        ),
        if (effectiveTrailing != null) ...<Widget>[
          const SizedBox(width: 8),
          Flexible(
            fit: FlexFit.loose,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 148),
              child: effectiveTrailing,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDetailedSubtitle(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;

    if (rating == null) {
      return Text(
        subtitle!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.captionTimestamp.copyWith(
          color: tokens.textSecondary,
        ),
      );
    }

    final ratingLabel = '${rating!.toStringAsFixed(1)} ★';
    final countLabel = ratingCount != null
        ? ' ($ratingCount đánh giá uy tín)'
        : (subtitle != null ? ' • $subtitle' : '');

    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: ratingLabel,
            style: textTheme.captionTimestamp
                .copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.brandPrimary,
                )
                .tabularNums,
          ),
          if (countLabel.isNotEmpty)
            TextSpan(
              text: countLabel,
              style: textTheme.captionTimestamp
                  .copyWith(
                    fontSize: 11,
                    color: tokens.textSecondary,
                  )
                  .tabularNums,
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
