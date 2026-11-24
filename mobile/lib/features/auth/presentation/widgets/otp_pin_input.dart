import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';

/// 6-digit horizontal OTP pin input (`02-03`, `02-09`, `02-12`).
///
/// Renders 6 `46x52dp` (min `>= 44x44`) boxes using `tabularNums`, animated
/// focus halo (`fadeQuick`), paste support, and [UniBookErrorShake] (`< 300ms`,
/// zero happy bounce `PHY-03`) when [errorText] becomes non-empty.
class OtpPinInput extends StatefulWidget {
  /// Creates an [OtpPinInput].
  const OtpPinInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.errorText,
    this.enabled = true,
    this.compact = false,
    this.onCompleted,
  });

  /// Current numeric OTP string (`0..6` chars).
  final String value;

  /// Invoked when the 6-digit string changes.
  final ValueChanged<String> onChanged;

  /// Optional inline error trigger (`02-09`).
  final String? errorText;

  /// Whether input accepts editing.
  final bool enabled;

  /// Slightly narrower sizing when embedded inside `ReauthLockoutSheet` (`02-12`).
  final bool compact;

  /// Optional callback fired as soon as 6 digits are entered.
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpPinInput> createState() => _OtpPinInputState();
}

class _OtpPinInputState extends State<OtpPinInput> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  int _shakeTrigger = 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant OtpPinInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.value) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
    final hadError =
        oldWidget.errorText != null && oldWidget.errorText!.isNotEmpty;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    if (hasError && (!hadError || oldWidget.errorText != widget.errorText)) {
      _shakeTrigger += 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleTextChanged(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final clamped = digits.length > 6 ? digits.substring(0, 6) : digits;
    if (_controller.text != clamped) {
      _controller.value = TextEditingValue(
        text: clamped,
        selection: TextSelection.collapsed(offset: clamped.length),
      );
    }
    widget.onChanged(clamped);
    if (clamped.length == 6) {
      widget.onCompleted?.call(clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final activeIndex = widget.value.length.clamp(0, 5);
    final boxHeight = widget.compact ? 48.0 : 52.0;

    return UniBookErrorShake(
      triggerCount: _shakeTrigger,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? () => _focusNode.requestFocus() : null,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            // Hidden functional TextField receiving keyboard & paste events.
            SizedBox(
              height: boxHeight,
              child: Opacity(
                opacity: 0.01,
                child: Semantics(
                  label: 'Nhập mã xác minh OTP 6 chữ số',
                  textField: true,
                  child: TextField(
                    key: const ValueKey<String>('otp_pin_hidden_field'),
                    controller: _controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    enableSuggestions: false,
                    autocorrect: false,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      counterText: '',
                      border: InputBorder.none,
                    ),
                    onChanged: _handleTextChanged,
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: Row(
                children: List<Widget>.generate(6, (index) {
                  final digit =
                      index < widget.value.length ? widget.value[index] : '';
                  final isFocused = _focusNode.hasFocus &&
                      widget.enabled &&
                      (index == activeIndex ||
                          (widget.value.length == 6 && index == 5));
                  final isFilled = digit.isNotEmpty;

                  final Color borderColor = hasError
                      ? tokens.alert.accent
                      : (isFocused || isFilled)
                          ? tokens.brandPrimary
                          : tokens.borderDefault;

                  final Color fillColor = hasError
                      ? tokens.alert.bg
                      : isFocused
                          ? Theme.of(context).colorScheme.surface
                          : tokens.surfaceSubtle;

                  final gap = widget.compact ? 4.0 : 5.0;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: index == 5 ? 0 : gap),
                      child: AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : UniBookMotionTokens.fadeQuick,
                        curve: UniBookMotionTokens.fadeQuickCurve,
                        height: boxHeight,
                        decoration: BoxDecoration(
                          color: fillColor,
                          borderRadius: UniBookRadius.inputBorderRadius,
                          border: Border.all(
                            color: borderColor,
                            width: (isFocused || hasError || isFilled) ? 1.5 : 1,
                          ),
                          boxShadow: isFocused && !hasError
                              ? <BoxShadow>[
                                  BoxShadow(
                                    color: tokens.brandPrimary
                                        .withValues(alpha: 0.16),
                                    blurRadius: 0,
                                    spreadRadius: 3,
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          digit,
                          style: text.screenTitle.tabularNums.copyWith(
                            fontSize: widget.compact ? 18 : 20,
                            color: hasError
                                ? tokens.alert.text
                                : tokens.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
