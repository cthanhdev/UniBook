import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_colors.dart';
import '../../theme/unibook_motion.dart';
import '../../theme/unibook_spacing.dart';
import '../../theme/unibook_theme.dart';
import '../../theme/unibook_typography.dart';
import '../icons/unibook_icon.dart';
import '../motion/unibook_error_shake.dart';
import '../motion/unibook_spring_pressable.dart';

/// Standard labeled text input enforcing `FORM-01` (always-visible label above
/// field), `48dp` min height, `r12` corners, focus halo ring, and `A11Y-04`
/// inline error row (icon + text, never color alone).
class UniBookTextField extends StatefulWidget {
  /// Creates a [UniBookTextField].
  const UniBookTextField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.hintText,
    this.helperText,
    this.errorText,
    this.isRequired = false,
    this.labelTrailing,
    this.prefixIconName,
    this.prefix,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.maxLength,
    this.tabularNums = false,
    this.onChanged,
    this.onSubmitted,
    this.onBlur,
    this.onTap,
  });

  /// Always-visible field label rendered above the input (`FORM-01`).
  final String label;

  /// Optional controller for the underlying [TextField].
  final TextEditingController? controller;

  /// Optional external [FocusNode].
  final FocusNode? focusNode;

  /// Placeholder text displayed when empty.
  final String? hintText;

  /// Optional helper caption displayed when [errorText] is `null`.
  final String? helperText;

  /// Inline validation error message (`A11Y-04` with leading error icon).
  final String? errorText;

  /// Appends a required asterisk indicator next to [label].
  final bool isRequired;

  /// Optional trailing widget on the label header row.
  final Widget? labelTrailing;

  /// Optional leading [UniBookIcon] name inside the input container.
  final String? prefixIconName;

  /// Optional custom leading widget inside the input container.
  final Widget? prefix;

  /// Optional trailing widget inside the input container (e.g. `'VNĐ'`).
  final Widget? suffix;

  /// Keyboard type forwarded to [TextField].
  final TextInputType? keyboardType;

  /// Keyboard action button forwarded to [TextField].
  final TextInputAction? textInputAction;

  /// Optional input formatters.
  final List<TextInputFormatter>? inputFormatters;

  /// Obscures text entry (e.g. passwords).
  final bool obscureText;

  /// Whether input is enabled.
  final bool enabled;

  /// Whether input is read-only.
  final bool readOnly;

  /// Autofocus flag forwarded to [TextField].
  final bool autofocus;

  /// Maximum lines (`1` for standard `48dp` single-line fields).
  final int maxLines;

  /// Optional character limit.
  final int? maxLength;

  /// Enables `tabular-nums` font features for prices, MSSV, OTP, and counts.
  final bool tabularNums;

  /// Called on every text change.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits from the keyboard.
  final ValueChanged<String>? onSubmitted;

  /// Called when the field loses focus after being focused (`FORM-02`).
  final VoidCallback? onBlur;

  /// Called when the field is tapped (useful for read-only pickers).
  final VoidCallback? onTap;

  @override
  State<UniBookTextField> createState() => _UniBookTextFieldState();
}

class _UniBookTextFieldState extends State<UniBookTextField> {
  FocusNode? _ownedFocusNode;
  bool _hasFocus = false;
  bool _hadFocus = false;

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _effectiveFocusNode.addListener(_handleFocusChange);
    _hasFocus = _effectiveFocusNode.hasFocus;
    _hadFocus = _hasFocus;
  }

  @override
  void didUpdateWidget(covariant UniBookTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)
          ?.removeListener(_handleFocusChange);
      _effectiveFocusNode.addListener(_handleFocusChange);
      _hasFocus = _effectiveFocusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    (widget.focusNode ?? _ownedFocusNode)?.removeListener(_handleFocusChange);
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    final nowFocused = _effectiveFocusNode.hasFocus;
    if (_hadFocus && !nowFocused) {
      widget.onBlur?.call();
    }
    if (nowFocused) {
      _hadFocus = true;
    }
    if (mounted && _hasFocus != nowFocused) {
      setState(() => _hasFocus = nowFocused);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final surfaceCard = Theme.of(context).colorScheme.surface;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    final Color fillColor;
    if (!widget.enabled) {
      fillColor = tokens.surfaceSubtle;
    } else if (hasError) {
      fillColor = Color.alphaBlend(
        tokens.alert.bg.withValues(alpha: 0.25),
        surfaceCard,
      );
    } else {
      fillColor = surfaceCard;
    }

    final Color borderColor = hasError
        ? tokens.alert.accent
        : (_hasFocus ? tokens.brandPrimary : tokens.inputBorder);
    final double borderWidth = (hasError || _hasFocus) ? 1.5 : 1.0;

    final List<BoxShadow>? boxShadow = _hasFocus
        ? <BoxShadow>[
            BoxShadow(
              color: (hasError ? tokens.alert.accent : tokens.brandPrimary)
                  .withValues(alpha: 0.15),
              spreadRadius: 3,
              blurRadius: 0,
            ),
          ]
        : null;

    final baseStyle = widget.tabularNums
        ? text.bodyRegular.tabularNums
        : text.bodyRegular;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: ExcludeSemantics(
                child: Text.rich(
                  TextSpan(
                    text: widget.label,
                    style: text.badgeMetadata.copyWith(
                      fontSize: 13,
                      color: hasError ? tokens.alert.text : tokens.textPrimary,
                    ),
                    children: <InlineSpan>[
                      if (widget.isRequired)
                        TextSpan(
                          text: ' *',
                          style: text.badgeMetadata.copyWith(
                            fontSize: 13,
                            color: tokens.alert.text,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (widget.labelTrailing != null) widget.labelTrailing!,
          ],
        ),
        const SizedBox(height: 6),
        UniBookErrorShake(
          shakeKey: hasError ? widget.errorText : null,
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : UniBookMotionTokens.fadeQuick,
            curve: UniBookMotionTokens.fadeQuickCurve,
            constraints: const BoxConstraints(
              minHeight: UniBookSpacing.controlHeight,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: UniBookSpacing.inputHorizontalPadding,
            ),
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: UniBookRadius.inputBorderRadius,
              border: Border.all(color: borderColor, width: borderWidth),
              boxShadow: boxShadow,
            ),
            alignment: Alignment.center,
            child: Row(
              children: <Widget>[
                if (widget.prefix != null) ...<Widget>[
                  widget.prefix!,
                  const SizedBox(width: 8),
                ] else if (widget.prefixIconName != null) ...<Widget>[
                  UniBookIcon(
                    widget.prefixIconName!,
                    size: 18,
                    color: hasError
                        ? tokens.alert.text
                        : (_hasFocus ? tokens.brandPrimary : tokens.textMuted),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Semantics(
                    textField: true,
                    enabled: widget.enabled,
                    label: widget.isRequired
                        ? '${widget.label}, bắt buộc'
                        : widget.label,
                    hint: widget.hintText,
                    child: TextField(
                    controller: widget.controller,
                    focusNode: _effectiveFocusNode,
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    inputFormatters: widget.inputFormatters,
                    obscureText: widget.obscureText,
                    enabled: widget.enabled,
                    readOnly: widget.readOnly,
                    autofocus: widget.autofocus,
                    maxLines: widget.maxLines,
                    maxLength: widget.maxLength,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    onTap: widget.onTap,
                    style: baseStyle.copyWith(
                      color: widget.enabled
                          ? tokens.textPrimary
                          : tokens.textMuted,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      hintText: widget.hintText,
                      hintStyle: baseStyle.copyWith(color: tokens.textMuted),
                      counterText: '',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: widget.maxLines > 1 ? 12 : 10,
                      ),
                    ),
                  ),
                ),
                ),
                if (widget.suffix != null) ...<Widget>[
                  const SizedBox(width: 8),
                  widget.suffix!,
                ],
              ],
            ),
          ),
        ),
        if (hasError) ...<Widget>[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: UniBookIcon(
                    'error',
                    size: 16,
                    color: tokens.alert.text,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.errorText!,
                    style: text.badgeMetadata.copyWith(
                      color: tokens.alert.text,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else if (widget.helperText != null &&
            widget.helperText!.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            widget.helperText!,
            style: text.captionTimestamp.copyWith(color: tokens.textSecondary),
          ),
        ],
      ],
    );
  }
}

/// UniBook search bar (`48dp` height, `r12`) supporting both tap-trigger
/// mode ([UniBookSearchBar.trigger]) and live editable mode, plus a `tune`
/// filter action button.
class UniBookSearchBar extends StatefulWidget {
  /// Editable search bar constructor.
  const UniBookSearchBar({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText = 'Tìm tên sách, mã môn học...',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onFilterTap,
    this.activeFilterCount = 0,
    this.autofocus = false,
  })  : _isTrigger = false,
        onTap = null;

  /// Read-only tap-trigger constructor (e.g. Home Explore Feed opening
  /// Search & Filter Bottom Sheet `03-02`).
  const UniBookSearchBar.trigger({
    super.key,
    required VoidCallback this.onTap,
    this.hintText = 'Tìm tên sách, mã môn học...',
    this.onFilterTap,
    this.activeFilterCount = 0,
  })  : _isTrigger = true,
        controller = null,
        focusNode = null,
        onChanged = null,
        onSubmitted = null,
        onClear = null,
        autofocus = false;

  final bool _isTrigger;

  /// Optional controller for editable mode.
  final TextEditingController? controller;

  /// Optional focus node for editable mode.
  final FocusNode? focusNode;

  /// Placeholder prompt text.
  final String hintText;

  /// Tap callback for [UniBookSearchBar.trigger].
  final VoidCallback? onTap;

  /// Live query change callback for editable mode.
  final ValueChanged<String>? onChanged;

  /// Keyboard submit callback for editable mode.
  final ValueChanged<String>? onSubmitted;

  /// Optional callback when the clear (`close`) button is pressed.
  final VoidCallback? onClear;

  /// Optional callback for the trailing `tune` filter button.
  final VoidCallback? onFilterTap;

  /// Number of active filters; displays a count dot/badge on `tune` when `> 0`.
  final int activeFilterCount;

  /// Autofocus flag for editable mode.
  final bool autofocus;

  @override
  State<UniBookSearchBar> createState() => _UniBookSearchBarState();
}

class _UniBookSearchBarState extends State<UniBookSearchBar> {
  TextEditingController? _ownedController;
  FocusNode? _ownedFocusNode;
  bool _hasFocus = false;

  TextEditingController get _effectiveController =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    if (!widget._isTrigger) {
      _effectiveFocusNode.addListener(_onFocusChange);
      _effectiveController.addListener(_onTextChange);
    }
  }

  @override
  void didUpdateWidget(covariant UniBookSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget._isTrigger && oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownedController)
          ?.removeListener(_onTextChange);
      _effectiveController.addListener(_onTextChange);
    }
    if (!widget._isTrigger && oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)
          ?.removeListener(_onFocusChange);
      _effectiveFocusNode.addListener(_onFocusChange);
    }
  }

  @override
  void dispose() {
    (widget.focusNode ?? _ownedFocusNode)?.removeListener(_onFocusChange);
    (widget.controller ?? _ownedController)?.removeListener(_onTextChange);
    _ownedFocusNode?.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() => _hasFocus = _effectiveFocusNode.hasFocus);
    }
  }

  void _onTextChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isDark = context.isDarkMode;
    final surfaceCard = Theme.of(context).colorScheme.surface;

    final borderColor =
        _hasFocus ? tokens.brandPrimary : tokens.borderDefault;
    final borderWidth = _hasFocus ? 1.5 : 1.0;

    final Widget? filterButton = widget.onFilterTap == null
        ? null
        : Semantics(
            button: true,
            label: widget.activeFilterCount > 0
                ? 'Bộ lọc (${widget.activeFilterCount} đang bật)'
                : 'Bộ lọc nâng cao',
            child: InkResponse(
              onTap: widget.onFilterTap,
              radius: UniBookSpacing.minTouchTarget / 2,
              child: SizedBox(
                width: UniBookSpacing.minTouchTarget,
                height: UniBookSpacing.minTouchTarget,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: widget.activeFilterCount > 0
                            ? tokens.brandPrimarySoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: UniBookIcon(
                        'tune',
                        size: 20,
                        color: tokens.brandPrimary,
                      ),
                    ),
                    if (widget.activeFilterCount > 0)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: tokens.brandPrimary,
                            shape: BoxShape.circle,
                            border: Border.all(color: surfaceCard, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );

    final Widget searchContent = widget._isTrigger
        ? Row(
            children: <Widget>[
              const SizedBox(width: UniBookSpacing.inputHorizontalPadding),
              Expanded(
                child: Semantics(
                  button: true,
                  label: widget.hintText,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onTap,
                    child: SizedBox(
                      height: UniBookSpacing.controlHeight,
                      child: Row(
                        children: <Widget>[
                          UniBookIcon(
                            'search',
                            size: 18,
                            color: tokens.textMuted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.hintText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyRegular.copyWith(
                                color: tokens.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (filterButton != null) ...<Widget>[
                filterButton,
                const SizedBox(width: 4),
              ] else
                const SizedBox(width: UniBookSpacing.inputHorizontalPadding),
            ],
          )
        : Row(
            children: <Widget>[
              const SizedBox(width: UniBookSpacing.inputHorizontalPadding),
              UniBookIcon(
                'search',
                size: 18,
                color: _hasFocus ? tokens.brandPrimary : tokens.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _effectiveController,
                  focusNode: _effectiveFocusNode,
                  autofocus: widget.autofocus,
                  textInputAction: TextInputAction.search,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  style: text.bodyRegular.copyWith(color: tokens.textPrimary),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    hintText: widget.hintText,
                    hintStyle: text.bodyRegular.copyWith(
                      color: tokens.textMuted,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (_effectiveController.text.isNotEmpty)
                Semantics(
                  button: true,
                  label: 'Xóa từ khóa tìm kiếm',
                  child: InkResponse(
                    onTap: () {
                      _effectiveController.clear();
                      widget.onChanged?.call('');
                      widget.onClear?.call();
                    },
                    radius: UniBookSpacing.minTouchTarget / 2,
                    child: SizedBox(
                      width: UniBookSpacing.minTouchTarget,
                      height: UniBookSpacing.minTouchTarget,
                      child: Center(
                        child: UniBookIcon(
                          'close',
                          size: 18,
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              if (filterButton != null) ...<Widget>[
                filterButton,
                const SizedBox(width: 4),
              ] else
                const SizedBox(width: 8),
            ],
          );

    return Container(
      constraints: const BoxConstraints(
        minHeight: UniBookSpacing.controlHeight,
      ),
      decoration: BoxDecoration(
        color: surfaceCard,
        borderRadius: UniBookRadius.inputBorderRadius,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: isDark
            ? null
            : <BoxShadow>[
                BoxShadow(
                  color: UniBookColors.textPrimary.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: searchContent,
    );
  }
}

/// Pill filter chip (`36dp` visual height inside `>= 44dp` minimum tap target,
/// `tabularNums` enabled) matching DESIGN.md Sec 6.
class UniBookFilterChip extends StatelessWidget {
  /// Creates a [UniBookFilterChip].
  const UniBookFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.leadingIconName,
    this.semanticsLabel,
  });

  /// Chip text label.
  final String label;

  /// Whether the chip is currently active.
  final bool selected;

  /// Tap callback.
  final VoidCallback? onTap;

  /// Optional trailing numeric count formatted with `tabular-nums`.
  final int? count;

  /// Optional leading [UniBookIcon] name.
  final String? leadingIconName;

  /// Optional accessibility label override.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final surfaceCard = Theme.of(context).colorScheme.surface;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    final displayLabel = count != null ? '$label ($count)' : label;
    final fg = selected ? tokens.brandPrimary : tokens.textPrimary;
    final bg = selected ? tokens.brandPrimarySoft : surfaceCard;
    final borderColor = selected ? tokens.brandPrimary : tokens.borderDefault;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel ?? displayLabel,
      child: UniBookSpringPressable(
        enabled: onTap != null,
        spring: UniBookMotionTokens.springSnappy,
        pressedScale: UniBookMotionTokens.pressScaleButton,
        enableHaptic: false,
        onTap: onTap == null
            ? null
            : () {
                UniBookHaptics.selectionClick();
                onTap!();
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: UniBookSpacing.minTouchTarget,
            minHeight: UniBookSpacing.minTouchTarget,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : UniBookMotionTokens.fadeQuick,
              curve: UniBookMotionTokens.fadeQuickCurve,
              constraints: const BoxConstraints(
                minHeight: UniBookSpacing.chipHeight,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: UniBookRadius.pillBorderRadius,
                border: Border.all(
                  color: borderColor,
                  width: selected ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (leadingIconName != null) ...<Widget>[
                    UniBookIcon(
                      leadingIconName!,
                      size: 15,
                      color: fg,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      displayLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.badgeMetadata.copyWith(color: fg).tabularNums,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tab entry descriptor for [UniBookSegmentedTabs].
@immutable
class UniBookTabItem {
  /// Creates a [UniBookTabItem].
  const UniBookTabItem({
    required this.label,
    this.count,
    this.iconName,
  });

  /// Visible tab label.
  final String label;

  /// Optional count badge / suffix rendered with `tabular-nums`.
  final int? count;

  /// Optional leading [UniBookIcon] name.
  final String? iconName;
}

enum _SegmentedTabsVariant { segmented, scrollablePills }

/// Tab switcher supporting both:
/// - [UniBookSegmentedTabs.segmented]: Pill-container segmented control
///   (e.g. `05-01` listing mode, `05-10` My Listings tabs).
/// - [UniBookSegmentedTabs.scrollablePills]: Horizontal scrollable pill tab bar
///   with optional count badges (e.g. `05-11` trash/listings tabs).
class UniBookSegmentedTabs extends StatefulWidget {
  /// Equal-width segmented control inside a `surfaceSubtle` pill container.
  const UniBookSegmentedTabs.segmented({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    this.roundedPill = true,
  })  : _variant = _SegmentedTabsVariant.segmented,
        padding = EdgeInsets.zero;

  /// Horizontal scrollable row of individual pill tabs (`36dp` visual inside
  /// `44dp` min tap target).
  const UniBookSegmentedTabs.scrollablePills({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    this.padding = UniBookSpacing.screenHorizontal,
  })  : _variant = _SegmentedTabsVariant.scrollablePills,
        roundedPill = true;

  final _SegmentedTabsVariant _variant;

  /// Ordered tab descriptors.
  final List<UniBookTabItem> items;

  /// Currently selected tab index (`0 .. items.length - 1`).
  final int selectedIndex;

  /// Called when the user selects a tab index.
  final ValueChanged<int> onChanged;

  /// For [UniBookSegmentedTabs.segmented]: uses full pill corners when `true`
  /// (`05-01`) or `r12` (`05-10`) when `false`.
  final bool roundedPill;

  /// Outer horizontal scroll padding for [UniBookSegmentedTabs.scrollablePills].
  final EdgeInsetsGeometry padding;

  @override
  State<UniBookSegmentedTabs> createState() => _UniBookSegmentedTabsState();
}

class _UniBookSegmentedTabsState extends State<UniBookSegmentedTabs>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pillController;

  int get _clampedSelectedIndex => widget.items.isEmpty
      ? 0
      : widget.selectedIndex.clamp(0, widget.items.length - 1);

  @override
  void initState() {
    super.initState();
    _pillController = AnimationController.unbounded(
      vsync: this,
      value: _clampedSelectedIndex.toDouble(),
    );
  }

  @override
  void didUpdateWidget(covariant UniBookSegmentedTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isEmpty) {
      return;
    }

    final target = _clampedSelectedIndex.toDouble();
    final selectionChanged = widget.selectedIndex != oldWidget.selectedIndex;
    final lengthChanged = widget.items.length != oldWidget.items.length;

    if (!selectionChanged && !lengthChanged) {
      return;
    }

    if (widget._variant != _SegmentedTabsVariant.segmented ||
        UniBookMotionPolicy.shouldReduceMotion(context)) {
      _pillController.value = target;
      return;
    }

    final simulation = SpringSimulation(
      UniBookMotionTokens.springSnappy,
      _pillController.value,
      target,
      _pillController.velocity,
    );
    _pillController.animateWith(simulation);
  }

  @override
  void dispose() {
    _pillController.dispose();
    super.dispose();
  }

  void _selectIndex(int index) {
    UniBookHaptics.selectionClick();
    widget.onChanged(index);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }

    return switch (widget._variant) {
      _SegmentedTabsVariant.segmented => _buildSegmented(context),
      _SegmentedTabsVariant.scrollablePills => _buildScrollablePills(context),
    };
  }

  Widget _buildSegmented(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    final disableSystemAnimations = MediaQuery.disableAnimationsOf(context);

    final outerRadius = widget.roundedPill
        ? UniBookRadius.pillBorderRadius
        : UniBookRadius.inputBorderRadius;
    final innerRadius = widget.roundedPill
        ? UniBookRadius.pillBorderRadius
        : BorderRadius.circular(10);

    final pillDecoration = BoxDecoration(
      color: tokens.brandCta,
      borderRadius: innerRadius,
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: tokens.brandCta.withValues(alpha: 0.22),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ],
    );

    return Container(
      constraints: const BoxConstraints(
        minHeight: UniBookSpacing.minTouchTarget,
      ),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: outerRadius,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / widget.items.length;
          final maxLeft = math.max(0.0, constraints.maxWidth - segmentWidth);

          return Stack(
            children: <Widget>[
              if (!reduceMotion)
                AnimatedBuilder(
                  animation: _pillController,
                  builder: (context, child) {
                    final left =
                        (_pillController.value * segmentWidth).clamp(0.0, maxLeft);
                    return Positioned(
                      left: left,
                      top: 0,
                      bottom: 0,
                      width: segmentWidth,
                      child: child!,
                    );
                  },
                  child: DecoratedBox(decoration: pillDecoration),
                ),
              Row(
                children: List<Widget>.generate(widget.items.length, (index) {
                  final item = widget.items[index];
                  final selected = index == _clampedSelectedIndex;
                  final displayLabel = item.count != null
                      ? '${item.label} (${item.count})'
                      : item.label;

                  final segmentContent = Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        if (item.iconName != null) ...<Widget>[
                          UniBookIcon(
                            item.iconName!,
                            size: 14,
                            color: selected
                                ? UniBookColors.surfaceCard
                                : tokens.textSecondary,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            displayLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.badgeMetadata
                                .copyWith(
                                  color: selected
                                      ? UniBookColors.surfaceCard
                                      : tokens.textSecondary,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                )
                                .tabularNums,
                          ),
                        ),
                      ],
                    ),
                  );

                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected,
                      label: displayLabel,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          borderRadius: innerRadius,
                          onTap: () => _selectIndex(index),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: UniBookSpacing.minTouchTarget - 8,
                            ),
                            child: reduceMotion
                                ? AnimatedContainer(
                                    duration: disableSystemAnimations
                                        ? Duration.zero
                                        : UniBookMotionTokens.fadeQuick,
                                    curve: UniBookMotionTokens.fadeQuickCurve,
                                    decoration: selected
                                        ? pillDecoration
                                        : BoxDecoration(
                                            color: Colors.transparent,
                                            borderRadius: innerRadius,
                                          ),
                                    child: Center(
                                      widthFactor: 1,
                                      heightFactor: 1,
                                      child: segmentContent,
                                    ),
                                  )
                                : Center(
                                    widthFactor: 1,
                                    heightFactor: 1,
                                    child: segmentContent,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildScrollablePills(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final surfaceCard = Theme.of(context).colorScheme.surface;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: widget.padding,
      child: Row(
        children: List<Widget>.generate(widget.items.length, (index) {
          final item = widget.items[index];
          final selected = index == _clampedSelectedIndex;

          return Padding(
            padding:
                EdgeInsets.only(right: index < widget.items.length - 1 ? 8 : 0),
            child: Semantics(
              button: true,
              selected: selected,
              label: item.count != null
                  ? '${item.label} (${item.count})'
                  : item.label,
              child: UniBookSpringPressable(
                spring: UniBookMotionTokens.springSnappy,
                pressedScale: UniBookMotionTokens.pressScaleButton,
                enableHaptic: false,
                onTap: () => _selectIndex(index),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: UniBookSpacing.minTouchTarget,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : UniBookMotionTokens.fadeQuick,
                      curve: UniBookMotionTokens.fadeQuickCurve,
                      constraints: const BoxConstraints(
                        minHeight: UniBookSpacing.chipHeight,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? tokens.brandCta : surfaceCard,
                        borderRadius: UniBookRadius.pillBorderRadius,
                        border: selected
                            ? null
                            : Border.all(color: tokens.borderSubtle, width: 1),
                        boxShadow: selected
                            ? <BoxShadow>[
                                BoxShadow(
                                  color: tokens.brandCta.withValues(alpha: 0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (item.iconName != null) ...<Widget>[
                            UniBookIcon(
                              item.iconName!,
                              size: 15,
                              color: selected
                                  ? UniBookColors.surfaceCard
                                  : tokens.textSecondary,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            item.label,
                            style: text.badgeMetadata.copyWith(
                              color: selected
                                  ? UniBookColors.surfaceCard
                                  : tokens.textSecondary,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w500,
                            ),
                          ),
                          if (item.count != null) ...<Widget>[
                            const SizedBox(width: 6),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: selected ? 6 : 0,
                                vertical: selected ? 1 : 0,
                              ),
                              decoration: selected
                                  ? BoxDecoration(
                                      color: UniBookColors.surfaceCard
                                          .withValues(alpha: 0.2),
                                      borderRadius:
                                          UniBookRadius.pillBorderRadius,
                                    )
                                  : null,
                              child: Text(
                                selected ? '${item.count}' : '(${item.count})',
                                style: text.captionTimestamp
                                    .copyWith(
                                      color: selected
                                          ? UniBookColors.surfaceCard
                                          : tokens.textSecondary,
                                      fontWeight: FontWeight.w700,
                                    )
                                    .tabularNums,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Interactive confirmation checkbox tile (`minHeight: 48dp`, `r12`) designed
/// for Tier-3 friction confirmation gates (`06-16`, `RB-04`).
class UniBookCheckboxTile extends StatelessWidget {
  /// Creates a [UniBookCheckboxTile].
  const UniBookCheckboxTile({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
    this.subtitle,
    this.enabled = true,
    this.hasError = false,
  });

  /// Current checked state.
  final bool value;

  /// Primary confirmation text.
  final String label;

  /// Optional secondary explanation text.
  final String? subtitle;

  /// Callback invoked with the toggled boolean value.
  final ValueChanged<bool>? onChanged;

  /// Whether the tile is interactive.
  final bool enabled;

  /// Highlights the tile border in alert accent when validation failed.
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final surfaceCard = Theme.of(context).colorScheme.surface;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    final isInteractive = enabled && onChanged != null;

    final Color containerBg = value
        ? tokens.brandPrimarySoft
        : tokens.surfaceSubtle;
    final Color borderColor = hasError && !value
        ? tokens.alert.accent
        : (value
            ? tokens.brandPrimary.withValues(alpha: 0.45)
            : tokens.inputBorder);

    return Semantics(
      checked: value,
      enabled: isInteractive,
      label: label,
      child: UniBookSpringPressable(
        enabled: isInteractive,
        spring: UniBookMotionTokens.springSnappy,
        pressedScale: UniBookMotionTokens.pressScaleCard,
        enableHaptic: false,
        onTap: isInteractive
            ? () {
                UniBookHaptics.selectionClick();
                onChanged!(!value);
              }
            : null,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : UniBookMotionTokens.fadeQuick,
          curve: UniBookMotionTokens.fadeQuickCurve,
          constraints: const BoxConstraints(
            minHeight: UniBookSpacing.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: containerBg,
            borderRadius: UniBookRadius.inputBorderRadius,
            border: Border.all(
              color: borderColor,
              width: (value || hasError) ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : UniBookMotionTokens.fadeQuick,
                curve: UniBookMotionTokens.fadeQuickCurve,
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: value ? tokens.brandCta : surfaceCard,
                  borderRadius: BorderRadius.circular(6),
                  border: value
                      ? null
                      : Border.all(
                          color: hasError
                              ? tokens.alert.accent
                              : tokens.inputBorder,
                          width: 1.5,
                        ),
                ),
                alignment: Alignment.center,
                child: value
                    ? const UniBookIcon(
                        'check',
                        size: 14,
                        color: UniBookColors.surfaceCard,
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      label,
                      style: text.badgeMetadata
                          .copyWith(
                            color: enabled
                                ? tokens.textPrimary
                                : tokens.textMuted,
                            fontWeight: FontWeight.w700,
                          )
                          .tabularNums,
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: text.captionTimestamp
                            .copyWith(color: tokens.textSecondary)
                            .tabularNums,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
