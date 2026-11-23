import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/icons.dart';

/// Controller for dismissing an active [UniBookUndoSnackbar] presented via
/// [UniBookUndoSnackbar.show].
class UniBookUndoSnackbarController {
  UniBookUndoSnackbarController._(this._dismissCallback);

  final VoidCallback _dismissCallback;
  bool _isActive = true;

  /// Whether the snackbar is currently visible on screen.
  bool get isActive => _isActive;

  /// Programmatically dismisses the snackbar.
  void dismiss() {
    if (!_isActive) {
      return;
    }
    _isActive = false;
    _dismissCallback();
  }

  void _markClosed() {
    _isActive = false;
  }
}

/// Tier-1 Optimistic Undo Snackbar (`UX.md` Sec 3.1 `RB-02`, `FB-03`).
///
/// Displays a floating `#1E2438` (or dark `#1C2338`) `r14` container with a
/// Mint `check_circle` icon, [message], optional [subtitle], a live `tabular-nums`
/// countdown (e.g. `Tự ẩn sau 08s`), and a `>= 44dp` `"Hoàn tác"` button.
class UniBookUndoSnackbar extends StatefulWidget {
  /// Creates a Tier-1 Undo Snackbar widget.
  const UniBookUndoSnackbar({
    super.key,
    required this.message,
    this.subtitle,
    this.actionLabel = 'Hoàn tác',
    this.duration = defaultDuration,
    this.remainingSeconds,
    this.onUndo,
    this.onDismissed,
    this.autoStartTimer = true,
  });

  /// Default Tier-1 undo window (`8 seconds`, minimum 5s per `FB-03`).
  static const Duration defaultDuration = Duration(seconds: 8);

  /// Primary confirmation text (e.g. `"Đã chuyển 'Giải tích 2 (MT1005)' vào thùng rác"`).
  final String message;

  /// Optional secondary hint displayed before the countdown dot separator
  /// (e.g. `"Được lưu giữ 30 ngày"`).
  final String? subtitle;

  /// Action button label. Defaults to `'Hoàn tác'`.
  final String actionLabel;

  /// Total visibility countdown duration when [remainingSeconds] is omitted.
  final Duration duration;

  /// Optional externally controlled countdown seconds for static previews/tests.
  final int? remainingSeconds;

  /// Invoked when the user taps the `"Hoàn tác"` button.
  final VoidCallback? onUndo;

  /// Invoked when the countdown reaches zero or the snackbar is dismissed.
  final VoidCallback? onDismissed;

  /// Whether to run an internal 1-second ticker when [remainingSeconds] is null.
  final bool autoStartTimer;

  static UniBookUndoSnackbarController? _activeController;

  /// Presents a floating [UniBookUndoSnackbar] on the root [Overlay],
  /// replacing any currently active undo snackbar so banners never stack.
  static UniBookUndoSnackbarController show(
    BuildContext context, {
    required String message,
    String? subtitle,
    String actionLabel = 'Hoàn tác',
    Duration duration = defaultDuration,
    VoidCallback? onUndo,
    VoidCallback? onDismissed,
    double bottomMargin = 12,
  }) {
    _activeController?.dismiss();

    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    late UniBookUndoSnackbarController controller;
    var removed = false;

    void removeEntry() {
      if (removed) {
        return;
      }
      removed = true;
      controller._markClosed();
      if (_activeController == controller) {
        _activeController = null;
      }
      if (entry.mounted) {
        entry.remove();
      }
    }

    controller = UniBookUndoSnackbarController._(removeEntry);
    _activeController = controller;

    entry = OverlayEntry(
      builder: (overlayContext) {
        return _AnimatedUndoSnackbarOverlay(
          message: message,
          subtitle: subtitle,
          actionLabel: actionLabel,
          duration: duration,
          bottomMargin: bottomMargin,
          onUndo: () {
            onUndo?.call();
          },
          onFinished: () {
            removeEntry();
            onDismissed?.call();
          },
        );
      },
    );

    overlay.insert(entry);
    return controller;
  }

  @override
  State<UniBookUndoSnackbar> createState() => _UniBookUndoSnackbarState();
}

class _UniBookUndoSnackbarState extends State<UniBookUndoSnackbar> {
  Timer? _timer;
  late int _secondsLeft;
  bool _handledAction = false;

  @override
  void initState() {
    super.initState();
    _secondsLeft = _initialSeconds();
    if (widget.remainingSeconds == null && widget.autoStartTimer) {
      _startTimer();
    }
  }

  @override
  void didUpdateWidget(covariant UniBookUndoSnackbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.remainingSeconds != oldWidget.remainingSeconds &&
        widget.remainingSeconds != null) {
      _secondsLeft = widget.remainingSeconds!;
    } else if (widget.duration != oldWidget.duration &&
        widget.remainingSeconds == null) {
      _timer?.cancel();
      _secondsLeft = _initialSeconds();
      if (widget.autoStartTimer) {
        _startTimer();
      }
    }
  }

  int _initialSeconds() {
    if (widget.remainingSeconds != null) {
      return widget.remainingSeconds!.clamp(0, 999);
    }
    return widget.duration.inSeconds.clamp(1, 999);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _secondsLeft = 0;
        });
        if (!_handledAction) {
          widget.onDismissed?.call();
        }
      } else {
        setState(() {
          _secondsLeft -= 1;
        });
      }
    });
  }

  void _handleUndoTap() {
    if (_handledAction) {
      return;
    }
    _handledAction = true;
    _timer?.cancel();
    widget.onUndo?.call();
    widget.onDismissed?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final tokens = context.uniTokens;
    final text = context.uniText;

    final surfaceColor =
        isDark ? UniBookColors.darkSurfaceSubtle : UniBookColors.textPrimary;
    final borderColor = isDark
        ? tokens.borderDefault
        : UniBookColors.surfaceCard.withValues(alpha: 0.10);
    final titleColor =
        isDark ? UniBookColors.darkTextPrimary : UniBookColors.surfaceCard;
    final subtitleColor = UniBookColors.darkTextSecondary;
    final mintAccent = UniBookColors.mintDark.text;
    final buttonBg = isDark
        ? UniBookColors.darkBrandPrimarySoft
        : UniBookColors.surfaceCard.withValues(alpha: 0.12);
    final buttonFg =
        isDark ? UniBookColors.darkTextPrimary : UniBookColors.brandPrimarySoft;

    final formattedSeconds = _secondsLeft.toString().padLeft(2, '0');
    final countdownLabel = 'Tự ẩn sau ${formattedSeconds}s';

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: UniBookRadius.buttonBorderRadius,
          border: Border.all(color: borderColor, width: 1),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: isDark
                  ? UniBookColors.shadowInkDark
                  : UniBookColors.textPrimary.withValues(alpha: 0.22),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            UniBookIcon(
              'check_circle',
              size: 22,
              color: mintAccent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    widget.message,
                    style: text.cardTitle.copyWith(
                      fontSize: 12.5,
                      height: 16 / 12.5,
                      color: titleColor,
                    ).tabularNums,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 2,
                    children: <Widget>[
                      if (widget.subtitle != null &&
                          widget.subtitle!.isNotEmpty) ...<Widget>[
                        Text(
                          widget.subtitle!,
                          style: text.captionTimestamp
                              .copyWith(color: subtitleColor)
                              .tabularNums,
                        ),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: subtitleColor.withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                      Text(
                        countdownLabel,
                        style: text.captionTimestamp.copyWith(
                          color: mintAccent,
                          fontWeight: FontWeight.w700,
                        ).tabularNums,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: buttonBg,
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _handleUndoTap,
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: UniBookSpacing.minVisualTarget,
                    minHeight: UniBookSpacing.minVisualTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        widget.actionLabel,
                        style: text.buttonPrimary.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: buttonFg,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedUndoSnackbarOverlay extends StatefulWidget {
  const _AnimatedUndoSnackbarOverlay({
    required this.message,
    required this.subtitle,
    required this.actionLabel,
    required this.duration,
    required this.bottomMargin,
    required this.onUndo,
    required this.onFinished,
  });

  final String message;
  final String? subtitle;
  final String actionLabel;
  final Duration duration;
  final double bottomMargin;
  final VoidCallback onUndo;
  final VoidCallback onFinished;

  @override
  State<_AnimatedUndoSnackbarOverlay> createState() =>
      _AnimatedUndoSnackbarOverlayState();
}

class _AnimatedUndoSnackbarOverlayState
    extends State<_AnimatedUndoSnackbarOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isClosing = false;

  static final SpringDescription _sheetSpring =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 171,
    ratio: 0.88,
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      value: 0,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final disableAnimations = MediaQuery.disableAnimationsOf(context);
      if (disableAnimations) {
        _controller.value = 1;
      } else {
        _controller.animateWith(
          SpringSimulation(_sheetSpring, 0, 1, 0),
        );
      }
    });
  }

  Future<void> _close() async {
    if (_isClosing) {
      return;
    }
    _isClosing = true;
    final disableAnimations =
        mounted ? MediaQuery.disableAnimationsOf(context) : true;
    if (!disableAnimations && mounted) {
      await _controller.animateTo(
        0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;

    return Positioned(
      left: UniBookSpacing.gutter,
      right: UniBookSpacing.gutter,
      bottom: safeBottom + viewInsetsBottom + widget.bottomMargin,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value.clamp(0.0, 1.0);
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, (1 - _controller.value) * 28),
              child: child,
            ),
          );
        },
        child: Dismissible(
          key: const ValueKey<String>('unibook_undo_snackbar'),
          direction: DismissDirection.down,
          onDismissed: (_) {
            if (!_isClosing) {
              _isClosing = true;
              widget.onFinished();
            }
          },
          child: UniBookUndoSnackbar(
            message: widget.message,
            subtitle: widget.subtitle,
            actionLabel: widget.actionLabel,
            duration: widget.duration,
            onUndo: widget.onUndo,
            onDismissed: _close,
          ),
        ),
      ),
    );
  }
}
