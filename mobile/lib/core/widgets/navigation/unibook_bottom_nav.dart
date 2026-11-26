import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_colors.dart';
import '../../theme/unibook_motion.dart';
import '../../theme/unibook_spacing.dart';
import '../../theme/unibook_theme.dart';
import '../../theme/unibook_typography.dart';
import '../icons/unibook_icon.dart';
import '../motion/unibook_spring_pressable.dart';

/// Canonical 5-tab bottom navigation bar (`64dp` content height + dynamic
/// bottom [SafeArea]) matching DESIGN.md Sec 6 & UX.md Sec 1.1:
/// 0: Khám phá | 1: Gợi ý kỳ tới | 2: Elevated `+` (Đăng sách) | 3: Tin nhắn | 4: Cá nhân.
class UniBookBottomNav5Tab extends StatelessWidget {
  /// Creates a [UniBookBottomNav5Tab].
  const UniBookBottomNav5Tab({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    this.onPostPressed,
    this.unreadCount = 0,
    this.hasNextSemesterDot = false,
    this.enableBlur = true,
  });

  /// Currently selected tab index (`0..4`).
  final int currentIndex;

  /// Called when a tab (`0..4`) is tapped. If [onPostPressed] is `null`,
  /// tapping the center `+` button invokes `onTabSelected(2)`.
  final ValueChanged<int> onTabSelected;

  /// Optional dedicated callback for the center elevated `+` (Đăng sách) button.
  final VoidCallback? onPostPressed;

  /// Unread message badge count displayed on the `Tin nhắn` tab (tab `3`).
  final int unreadCount;

  /// Whether to show a subtle peach dot on the `Gợi ý kỳ tới` tab (tab `1`).
  final bool hasNextSemesterDot;

  /// Enables frosted `BackdropFilter` blur on the glass bar (`PERF-05`).
  final bool enableBlur;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final isDark = context.isDarkMode;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final barDecoration = BoxDecoration(
      color: tokens.stickyGlass,
      border: Border(
        top: BorderSide(color: tokens.borderSubtle, width: 1),
      ),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: isDark
              ? UniBookColors.shadowInkDark
              : UniBookColors.shadowInkLight,
          blurRadius: 20,
          offset: const Offset(0, -4),
        ),
      ],
    );

    final useBlur =
        enableBlur && UniBookMotionPolicy.of(context).enableGlassBlur;

    final Widget glassBackdrop = useBlur
        ? ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: DecoratedBox(decoration: barDecoration),
            ),
          )
        : DecoratedBox(decoration: barDecoration);

    return SizedBox(
      height: UniBookSpacing.bottomNavHeight + 16 + bottomInset,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            top: 16,
            left: 0,
            right: 0,
            bottom: 0,
            child: glassBackdrop,
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: UniBookSpacing.bottomNavHeight + 16,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: _NavTabButton(
                      label: 'Khám phá',
                      iconName: 'explore',
                      selected: currentIndex == 0,
                      onTap: () => onTabSelected(0),
                    ),
                  ),
                  Expanded(
                    child: _NavTabButton(
                      label: 'Gợi ý kỳ tới',
                      iconName: 'auto_awesome',
                      selected: currentIndex == 1,
                      showDot: hasNextSemesterDot,
                      onTap: () => onTabSelected(1),
                    ),
                  ),
                  Expanded(
                    child: _CenterPostButton(
                      onTap: onPostPressed ?? () => onTabSelected(2),
                    ),
                  ),
                  Expanded(
                    child: _NavTabButton(
                      label: 'Tin nhắn',
                      iconName: currentIndex == 3
                          ? 'chat_bubble'
                          : 'chat_bubble_outline',
                      selected: currentIndex == 3,
                      badgeCount: unreadCount,
                      onTap: () => onTabSelected(3),
                    ),
                  ),
                  Expanded(
                    child: _NavTabButton(
                      label: 'Cá nhân',
                      iconName: 'person',
                      selected: currentIndex == 4,
                      onTap: () => onTabSelected(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.label,
    required this.iconName,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
    this.showDot = false,
  });

  final String label;
  final String iconName;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final surfaceCard = Theme.of(context).colorScheme.surface;
    final color = selected ? tokens.brandPrimary : tokens.textMuted;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    final badgeText = badgeCount > 99 ? '99+' : '$badgeCount';
    final semanticsLabel = <String>[
      label,
      if (badgeCount > 0) '$badgeCount tin chưa đọc',
      if (showDot) 'Có gợi ý kỳ tới mới',
    ].join(', ');

    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      child: UniBookSpringPressable(
        spring: UniBookMotionTokens.springSnappy,
        enableHaptic: false,
        onTap: () {
          UniBookHaptics.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 18, 0, 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              AnimatedScale(
                scale: selected && !reduceMotion ? 1.06 : 1.0,
                duration: reduceMotion
                    ? Duration.zero
                    : UniBookMotionTokens.fadeQuick,
                curve: UniBookMotionTokens.fadeQuickCurve,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: <Widget>[
                    UniBookIcon(
                      iconName,
                      size: 22,
                      color: color,
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        top: -5,
                        right: -11,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: tokens.peach.accent,
                            borderRadius: UniBookRadius.pillBorderRadius,
                            border: Border.all(color: surfaceCard, width: 1.5),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            badgeText,
                            style: text.captionTimestamp
                                .copyWith(
                                  fontSize: 11,
                                  height: 1.1,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.peach.text,
                                )
                                .tabularNums,
                          ),
                        ),
                      )
                    else if (showDot)
                      Positioned(
                        top: -2,
                        right: -4,
                        child: Semantics(
                          label: 'Có cập nhật mới',
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: tokens.peach.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: surfaceCard, width: 1),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.captionTimestamp.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterPostButton extends StatefulWidget {
  const _CenterPostButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_CenterPostButton> createState() => _CenterPostButtonState();
}

class _CenterPostButtonState extends State<_CenterPostButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    return Semantics(
      button: true,
      label: 'Đăng sách',
      child: UniBookSpringPressable(
        spring: UniBookMotionTokens.springSnappy,
        enableHaptic: true,
        onTap: widget.onTap,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => setState(() => _pressed = true),
          onPointerUp: (_) {
            if (_pressed) {
              setState(() => _pressed = false);
            }
          },
          onPointerCancel: (_) {
            if (_pressed) {
              setState(() => _pressed = false);
            }
          },
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: <Widget>[
              Positioned(
                top: 0,
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : UniBookMotionTokens.fadeQuick,
                  curve: UniBookMotionTokens.fadeQuickCurve,
                  width: UniBookSpacing.minTouchTarget,
                  height: UniBookSpacing.minTouchTarget,
                  decoration: BoxDecoration(
                    color: _pressed ? tokens.brandCtaPressed : tokens.brandCta,
                    borderRadius: UniBookRadius.cardBorderRadius,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: tokens.brandCta.withValues(alpha: 0.32),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const UniBookIcon(
                    'add',
                    size: 26,
                    color: UniBookColors.surfaceCard,
                  ),
                ),
              ),
              Positioned(
                bottom: 6,
                left: 0,
                right: 0,
                child: Text(
                  'Đăng sách',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: text.captionTimestamp.copyWith(
                    color: tokens.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
