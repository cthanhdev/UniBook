import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/icons.dart';

enum _UniBookAlertVariant {
  antiScamLevel3,
  infoRetention,
  offline,
  partialError,
}

/// Action descriptor rendered inside a [UniBookAlertBanner].
@immutable
class UniBookBannerAction {
  /// Creates a banner action button descriptor.
  const UniBookBannerAction({
    required this.label,
    required this.onPressed,
    this.iconName,
    this.isPrimary = false,
  });

  /// Button text label.
  final String label;

  /// Callback triggered when tapped.
  final VoidCallback? onPressed;

  /// Optional leading [UniBookIcon] name.
  final String? iconName;

  /// Whether this action uses filled high-emphasis styling.
  final bool isPrimary;
}

/// UniBook semantic banner & inline error boundary family (`DESIGN.md` Sec 3.3,
/// 6, 8.2 & `UX.md` Sec 3, 6.2).
///
/// Use the named factory constructors matching each UX state:
/// - [UniBookAlertBanner.antiScamLevel3] — Elevation Level 3 Anti-Scam guardrail
/// - [UniBookAlertBanner.infoRetention] — Calm Sand retention notice (e.g. 30-day trash)
/// - [UniBookAlertBanner.offline] — Offline / local-draft banner with `[Thử lại]`
/// - [UniBookAlertBanner.partialError] — Localized `ST-07` inline retry card
class UniBookAlertBanner extends StatelessWidget {
  const UniBookAlertBanner._(
    this._variant, {
    super.key,
    required this.message,
    this.title,
    this.iconName,
    this.errorCode,
    this.primaryAction,
    this.secondaryAction,
    this.onRetry,
    this.retryLabel = 'Thử lại',
    this.onDismiss,
  });

  /// Prominent Elevation Level 3 Anti-Scam warning (`#FDE8E8` / `#B42318` light,
  /// `#331719` / `#D94A4A` dark, `1.5px` border, Level 3 shadow).
  factory UniBookAlertBanner.antiScamLevel3({
    Key? key,
    String title = 'CẢNH BÁO AN TOÀN • CẤM CHUYỂN KHOẢN',
    required String message,
    String iconName = 'warning',
    UniBookBannerAction? primaryAction,
    UniBookBannerAction? secondaryAction,
    VoidCallback? onDismiss,
  }) {
    return UniBookAlertBanner._(
      _UniBookAlertVariant.antiScamLevel3,
      key: key,
      title: title,
      message: message,
      iconName: iconName,
      primaryAction: primaryAction,
      secondaryAction: secondaryAction,
      onDismiss: onDismiss,
    );
  }

  /// Calm Sand retention info banner (`#FBF5E8` light / `#2B2517` dark).
  factory UniBookAlertBanner.infoRetention({
    Key? key,
    String? title,
    required String message,
    String iconName = 'delete_sweep',
    UniBookBannerAction? action,
    VoidCallback? onDismiss,
  }) {
    return UniBookAlertBanner._(
      _UniBookAlertVariant.infoRetention,
      key: key,
      title: title,
      message: message,
      iconName: iconName,
      primaryAction: action,
      onDismiss: onDismiss,
    );
  }

  /// Offline status banner preserving local data with a `[Thử lại]` action (`ST-08`).
  factory UniBookAlertBanner.offline({
    Key? key,
    String? title,
    String message = 'Không thể kết nối. Thông tin của bạn vẫn được giữ lại.',
    String iconName = 'cloud_off',
    String retryLabel = 'Thử lại',
    VoidCallback? onRetry,
    VoidCallback? onDismiss,
  }) {
    return UniBookAlertBanner._(
      _UniBookAlertVariant.offline,
      key: key,
      title: title,
      message: message,
      iconName: iconName,
      retryLabel: retryLabel,
      onRetry: onRetry,
      onDismiss: onDismiss,
    );
  }

  /// Localized fail-safe error card (`ST-07`) allowing inline retry without
  /// crashing surrounding screen sections.
  factory UniBookAlertBanner.partialError({
    Key? key,
    String title = 'Không thể tải mục này lúc này',
    required String message,
    String errorCode = 'ST-07',
    String iconName = 'cloud_off',
    String retryLabel = 'Thử tải lại mục này',
    VoidCallback? onRetry,
  }) {
    return UniBookAlertBanner._(
      _UniBookAlertVariant.partialError,
      key: key,
      title: title,
      message: message,
      errorCode: errorCode,
      iconName: iconName,
      retryLabel: retryLabel,
      onRetry: onRetry,
    );
  }

  final _UniBookAlertVariant _variant;

  /// Optional header title.
  final String? title;

  /// Descriptive body copy.
  final String message;

  /// [UniBookIcon] stem name.
  final String? iconName;

  /// Optional diagnostic tag (e.g. `'ST-07'`) for partial error cards.
  final String? errorCode;

  /// Optional primary action button.
  final UniBookBannerAction? primaryAction;

  /// Optional secondary action button (e.g. in Anti-Scam Level 3 cards).
  final UniBookBannerAction? secondaryAction;

  /// Inline retry handler for [UniBookAlertBanner.offline] and
  /// [UniBookAlertBanner.partialError].
  final VoidCallback? onRetry;

  /// Retry button label.
  final String retryLabel;

  /// Optional dismiss button handler (`>= 44dp` target when provided).
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    switch (_variant) {
      case _UniBookAlertVariant.antiScamLevel3:
        return _buildAntiScamLevel3(context);
      case _UniBookAlertVariant.infoRetention:
        return _buildInfoRetention(context);
      case _UniBookAlertVariant.offline:
        return _buildOffline(context);
      case _UniBookAlertVariant.partialError:
        return _buildPartialError(context);
    }
  }

  Widget _buildAntiScamLevel3(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isDark = context.isDarkMode;
    final alert = tokens.alert;

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: alert.bg,
          borderRadius: UniBookRadius.buttonBorderRadius,
          border: Border.all(color: alert.accent, width: 1.5),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: isDark
                  ? UniBookColors.shadowInkDark
                  : UniBookColors.textPrimary.withValues(alpha: 0.10),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: alert.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: UniBookIcon(
                      iconName ?? 'warning',
                      size: 17,
                      color: UniBookColors.surfaceCard,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title ?? 'CẢNH BÁO AN TOÀN • CẤM CHUYỂN KHOẢN',
                    style: text.cardTitle.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: alert.text,
                    ),
                  ),
                ),
                if (onDismiss != null)
                  _BannerDismissButton(
                    color: alert.text,
                    onPressed: onDismiss!,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: text.bodyRegular.copyWith(
                fontSize: 12.5,
                height: 18 / 12.5,
                fontWeight: FontWeight.w500,
                color: alert.text,
              ),
            ),
            if (primaryAction != null || secondaryAction != null) ...<Widget>[
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  if (primaryAction != null)
                    Expanded(
                      child: _BannerActionButton(
                        action: primaryAction!,
                        fillColor: UniBookColors.alertLight.accent,
                        foregroundColor: UniBookColors.surfaceCard,
                        borderColor: UniBookColors.alertLight.accent,
                        filled: true,
                      ),
                    ),
                  if (primaryAction != null && secondaryAction != null)
                    const SizedBox(width: 8),
                  if (secondaryAction != null)
                    Expanded(
                      child: _BannerActionButton(
                        action: secondaryAction!,
                        fillColor: Theme.of(context).colorScheme.surface,
                        foregroundColor: alert.text,
                        borderColor: alert.accent,
                        filled: false,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRetention(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final sand = tokens.sand;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: sand.bg,
        borderRadius: UniBookRadius.buttonBorderRadius,
        border: Border.all(color: sand.accent, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: UniBookIcon(
              iconName ?? 'delete_sweep',
              size: 22,
              color: sand.text,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (title != null) ...<Widget>[
                  Text(
                    title!,
                    style: text.cardTitle.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: sand.text,
                    ).tabularNums,
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  message,
                  style: text.bodyRegular.copyWith(
                    fontSize: 12.5,
                    height: 18 / 12.5,
                    fontWeight: FontWeight.w500,
                    color: sand.text,
                  ).tabularNums,
                ),
                if (primaryAction != null) ...<Widget>[
                  const SizedBox(height: 8),
                  _InlineCompactButton(
                    label: primaryAction!.label,
                    iconName: primaryAction!.iconName,
                    backgroundColor: sand.accent.withValues(alpha: 0.35),
                    foregroundColor: sand.text,
                    onPressed: primaryAction!.onPressed,
                  ),
                ],
              ],
            ),
          ),
          if (onDismiss != null)
            _BannerDismissButton(
              color: sand.text,
              onPressed: onDismiss!,
            ),
        ],
      ),
    );
  }

  Widget _buildOffline(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.peach.bg,
          borderRadius: UniBookRadius.buttonBorderRadius,
          border: Border.all(
            color: tokens.peach.accent,
            width: 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            UniBookIcon(
              iconName ?? 'cloud_off',
              size: 20,
              color: tokens.peach.text,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (title != null) ...<Widget>[
                    Text(
                      title!,
                      style: text.cardTitle.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: tokens.peach.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    message,
                    style: text.badgeMetadata.copyWith(
                      fontWeight: FontWeight.w600,
                      color: tokens.peach.text,
                    ),
                  ),
                ],
              ),
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(width: 8),
              _InlineCompactButton(
                label: retryLabel,
                iconName: 'refresh',
                backgroundColor: Theme.of(context).colorScheme.surface,
                foregroundColor: tokens.brandPrimary,
                borderColor: tokens.borderDefault,
                onPressed: onRetry,
              ),
            ],
            if (onDismiss != null)
              _BannerDismissButton(
                color: tokens.textSecondary,
                onPressed: onDismiss!,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPartialError(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isDark = context.isDarkMode;
    final alert = tokens.alert;
    final surfaceCard = Theme.of(context).colorScheme.surface;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: surfaceCard,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(
          color: alert.accent.withValues(alpha: 0.35),
          width: 1,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: isDark
                ? UniBookColors.shadowInkDark
                : UniBookColors.shadowInkLight,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: alert.bg,
              border: Border(
                bottom: BorderSide(
                  color: alert.accent.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: <Widget>[
                UniBookIcon(
                  'error_outline',
                  size: 15,
                  color: alert.text,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title ?? 'Không thể tải mục này lúc này',
                    style: text.captionTimestamp.copyWith(
                      fontWeight: FontWeight.w700,
                      color: alert.text,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (errorCode != null) ...<Widget>[
                  const SizedBox(width: 8),
                  Text(
                    errorCode!,
                    style: text.captionTimestamp.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: alert.text,
                    ).tabularNums,
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: alert.bg,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: UniBookIcon(
                          iconName ?? 'cloud_off',
                          size: 18,
                          color: alert.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        message,
                        style: text.bodyRegular.copyWith(
                          fontSize: 12.5,
                          height: 18 / 12.5,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (onRetry != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Material(
                    color: alert.bg,
                    shape: RoundedRectangleBorder(
                      borderRadius: UniBookRadius.inputBorderRadius,
                      side: BorderSide(
                        color: alert.accent.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onRetry,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: UniBookSpacing.minTouchTarget,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            UniBookIcon(
                              'refresh',
                              size: 17,
                              color: alert.text,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              retryLabel,
                              style: text.buttonDestructive.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: alert.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerActionButton extends StatelessWidget {
  const _BannerActionButton({
    required this.action,
    required this.fillColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.filled,
  });

  final UniBookBannerAction action;
  final Color fillColor;
  final Color foregroundColor;
  final Color borderColor;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final text = context.uniText;

    return Material(
      color: fillColor,
      shape: RoundedRectangleBorder(
        borderRadius: UniBookRadius.inputBorderRadius,
        side: BorderSide(color: borderColor, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: action.onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: UniBookSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (action.iconName != null) ...<Widget>[
                  UniBookIcon(
                    action.iconName!,
                    size: 16,
                    color: foregroundColor,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    action.label,
                    style: text.badgeMetadata.copyWith(
                      fontWeight: filled ? FontWeight.w700 : FontWeight.w600,
                      color: foregroundColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineCompactButton extends StatelessWidget {
  const _InlineCompactButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.iconName,
    this.borderColor,
    this.onPressed,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final String? iconName;
  final Color? borderColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final text = context.uniText;

    return Material(
      color: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: UniBookRadius.inputBorderRadius,
        side: borderColor != null
            ? BorderSide(color: borderColor!, width: 1)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: UniBookSpacing.minTouchTarget,
            minHeight: UniBookSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (iconName != null) ...<Widget>[
                  UniBookIcon(
                    iconName!,
                    size: 16,
                    color: foregroundColor,
                  ),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.badgeMetadata.copyWith(
                      fontWeight: FontWeight.w700,
                      color: foregroundColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerDismissButton extends StatelessWidget {
  const _BannerDismissButton({
    required this.color,
    required this.onPressed,
  });

  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Đóng thông báo',
      child: InkResponse(
        onTap: onPressed,
        radius: UniBookSpacing.minTouchTarget / 2,
        child: SizedBox(
          width: UniBookSpacing.minTouchTarget,
          height: UniBookSpacing.minTouchTarget,
          child: Center(
            child: UniBookIcon(
              'close',
              size: 18,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}
