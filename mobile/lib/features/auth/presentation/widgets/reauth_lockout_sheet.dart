import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../auth_providers.dart';
import 'otp_pin_input.dart';

/// Formats [totalSeconds] as `MM:SS` for `tabularNums` OTP & lockout timers.
String formatMinutesSeconds(int totalSeconds) {
  final safe = totalSeconds < 0 ? 0 : totalSeconds;
  final mins = (safe ~/ 60).toString().padLeft(2, '0');
  final secs = (safe % 60).toString().padLeft(2, '0');
  return '$mins:$secs';
}

/// Modal Bottom Sheet representing `02-12`:
/// 1. In-place `401` Re-Authentication preserving active form drafts (`FLOW-11`).
/// 2. `15:00` OTP Lockout after 5 failed attempts (`SEC-03`), providing an
///    immediate escape hatch to Student ID Card upload (`/auth/id-card`) or
///    Support (`SLA 2h`).
class ReauthLockoutSheet extends StatefulWidget {
  /// Creates a [ReauthLockoutSheet].
  const ReauthLockoutSheet({
    super.key,
    required this.email,
    required this.draftSummary,
    required this.draftTimeLabel,
    required this.lockoutSeconds,
    required this.onSwitchToIdCard,
    required this.onContactSupport,
    this.onSubmitReauth,
    this.onRequestReauthOtp,
    this.errorText,
  });

  /// Student `.edu.vn` email receiving the re-auth OTP.
  final String email;

  /// Preserved draft label (e.g. `"anh.nguyen2210482@hcmut.edu.vn • 2210482"`).
  final String draftSummary;

  /// Saved timestamp (`"11:42"`).
  final String draftTimeLabel;

  /// Remaining lockout seconds (`> 0` switches sheet to Lockout `15:00` mode).
  final int lockoutSeconds;

  /// Escape route to Student ID Card verification (`02-06`).
  final VoidCallback onSwitchToIdCard;

  /// Support contact fallback (`SLA 2h`).
  final VoidCallback onContactSupport;

  /// Submits 6-digit OTP when in `401` Re-Auth mode.
  final Future<bool> Function(String otp)? onSubmitReauth;

  /// Requests a `REAUTH` OTP challenge before entering the 6-digit code.
  final Future<bool> Function()? onRequestReauthOtp;

  /// Optional inline OTP error text.
  final String? errorText;

  /// Shows [ReauthLockoutSheet] inside [UniBookBottomSheet.show].
  static Future<void> show(
    BuildContext context, {
    required String email,
    required String draftSummary,
    required String draftTimeLabel,
    required int lockoutSeconds,
    required VoidCallback onSwitchToIdCard,
    required VoidCallback onContactSupport,
    Future<bool> Function(String otp)? onSubmitReauth,
    Future<bool> Function()? onRequestReauthOtp,
    String? errorText,
  }) {
    final isLocked = lockoutSeconds > 0;
    return UniBookBottomSheet.show<void>(
      context: context,
      scrollable: true,
      title: isLocked ? 'Tạm khóa xác thực OTP' : 'Phiên đã hết hạn',
      subtitle: isLocked
          ? 'Bảo vệ tài khoản sau 5 lần nhập sai'
          : 'Dữ liệu form đang nhập đã được giữ lại',
      builder: (_) => ReauthLockoutSheet(
        email: email,
        draftSummary: draftSummary,
        draftTimeLabel: draftTimeLabel,
        lockoutSeconds: lockoutSeconds,
        onSwitchToIdCard: onSwitchToIdCard,
        onContactSupport: onContactSupport,
        onSubmitReauth: onSubmitReauth,
        onRequestReauthOtp: onRequestReauthOtp,
        errorText: errorText,
      ),
    );
  }

  @override
  State<ReauthLockoutSheet> createState() => _ReauthLockoutSheetState();
}

class _ReauthLockoutSheetState extends State<ReauthLockoutSheet> {
  String _otp = '';
  bool _submitting = false;
  bool _requestingOtp = false;
  String? _localError;
  ProviderSubscription<AuthFlowState>? _authSub;
  AuthFlowState? _liveAuthState;

  @override
  void initState() {
    super.initState();
    _localError = widget.errorText;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_authSub == null) {
      try {
        final container = ProviderScope.containerOf(context, listen: false);
        _liveAuthState = container.read(authFlowControllerProvider);
        _authSub = container.listen<AuthFlowState>(
          authFlowControllerProvider,
          (_, next) {
            if (!mounted) return;
            setState(() {
              _liveAuthState = next;
              if (next.otpError != null) {
                _localError = next.otpError;
              }
            });
          },
        );
        final useMockApi = container.read(mockEnvProvider).useMockApi;
        final hasChallenge =
            (_liveAuthState?.otpChallenge?.otpSessionId.isNotEmpty ?? false);
        if (!useMockApi &&
            !hasChallenge &&
            widget.lockoutSeconds <= 0 &&
            widget.onRequestReauthOtp != null &&
            (_liveAuthState?.email.trim().isNotEmpty ?? false) &&
            (_liveAuthState?.mssv.trim().isNotEmpty ?? false)) {
          Future<void>.microtask(_handleRequestOtp);
        }
      } on StateError {
        // Standalone rendering without an enclosing ProviderScope.
      }
    }
  }

  @override
  void dispose() {
    _authSub?.close();
    super.dispose();
  }

  Future<void> _handleRequestOtp() async {
    if (_requestingOtp || widget.onRequestReauthOtp == null) return;
    setState(() {
      _requestingOtp = true;
      _localError = null;
    });
    final ok = await widget.onRequestReauthOtp!();
    if (!mounted) return;
    setState(() {
      _requestingOtp = false;
      if (!ok) {
        _localError = _liveAuthState?.otpError ?? _localError;
      }
    });
  }

  Future<void> _handleConfirmReauth() async {
    if (_submitting || _otp.length < 6) {
      if (_otp.length < 6) {
        setState(() {
          _localError = 'Vui lòng nhập đủ 6 chữ số OTP đã gửi tới email .edu.vn.';
        });
      }
      return;
    }
    setState(() {
      _submitting = true;
      _localError = null;
    });
    final ok = await (widget.onSubmitReauth?.call(_otp) ?? Future.value(true));
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    final providerError = _liveAuthState?.otpError;
    setState(() {
      _submitting = false;
      _localError = providerError ??
          'Mã OTP tái xác thực chưa đúng. Vui lòng kiểm tra lại email .edu.vn.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final effectiveLockoutSeconds =
        (_liveAuthState?.lockoutRemainingSeconds ?? 0) > 0
            ? _liveAuthState!.lockoutRemainingSeconds
            : widget.lockoutSeconds;
    final isLocked = effectiveLockoutSeconds > 0;

    if (isLocked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.alert.bg,
              borderRadius: UniBookRadius.buttonBorderRadius,
              border: Border.all(color: tokens.alert.accent, width: 1.5),
            ),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    UniBookIcon(
                      'lock_clock',
                      size: 22,
                      color: tokens.alert.text,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tạm khóa nhập OTP trong 15 phút',
                        style: text.cardTitle.copyWith(
                          color: tokens.alert.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  formatMinutesSeconds(effectiveLockoutSeconds),
                  style: text.displayHero.tabularNums.copyWith(
                    fontSize: 30,
                    color: tokens.alert.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Bản nháp của bạn vẫn được giữ an toàn. Bạn có thể chuyển ngay sang xác minh bằng Thẻ sinh viên để không phải chờ.',
                  textAlign: TextAlign.center,
                  style: text.bodyRegular.copyWith(
                    fontSize: 12.5,
                    color: tokens.alert.text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          UniBookButton(
            key: const ValueKey<String>('lockout_switch_id_card_button'),
            label: 'Xác minh bằng ảnh Thẻ sinh viên',
            leadingIcon: 'photo_camera',
            onPressed: () {
              Navigator.of(context).pop();
              widget.onSwitchToIdCard();
            },
          ),
          const SizedBox(height: 8),
          UniBookButton(
            key: const ValueKey<String>('lockout_support_button'),
            label: 'Liên hệ BQT hỗ trợ (SLA 2h)',
            variant: UniBookButtonVariant.outline,
            leadingIcon: 'support_agent',
            onPressed: () {
              Navigator.of(context).pop();
              widget.onContactSupport();
            },
          ),
        ],
      );
    }

    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: tokens.mint.bg,
            borderRadius: UniBookRadius.inputBorderRadius,
            border: Border.all(
              color: tokens.mint.accent.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              UniBookIcon('check_circle', size: 20, color: tokens.mint.text),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bản nháp "${widget.draftSummary}" đã được lưu tự động lúc ${widget.draftTimeLabel} — xác minh lại để tiếp tục ngay tại đây.',
                  style: text.bodyRegular.tabularNums.copyWith(
                    fontSize: 12.5,
                    color: tokens.mint.text,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: tokens.surfaceSubtle,
            borderRadius: UniBookRadius.buttonBorderRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Nhập OTP xác thực nhanh • Gửi tới ${widget.email}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.badgeMetadata.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              OtpPinInput(
                compact: true,
                value: _otp,
                errorText: _localError,
                onChanged: (v) {
                  setState(() {
                    _otp = v;
                    _localError = null;
                  });
                },
              ),
              if (_localError != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  _localError!,
                  style: text.badgeMetadata.copyWith(color: tokens.alert.text),
                ),
              ],
              if (widget.onRequestReauthOtp != null) ...<Widget>[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const ValueKey<String>('reauth_request_otp_button'),
                    onPressed: _requestingOtp ? null : _handleRequestOtp,
                    child: Text(
                      _requestingOtp
                          ? 'Đang gửi mã OTP...'
                          : ((_liveAuthState?.otpChallenge != null)
                              ? 'Gửi lại mã OTP xác thực lại'
                              : 'Gửi mã OTP xác thực lại'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        UniBookButton(
          key: const ValueKey<String>('reauth_confirm_button'),
          label: 'Xác thực lại & Tiếp tục',
          isLoading: _submitting,
          onPressed: _handleConfirmReauth,
        ),
        ],
      ),
    );
  }
}
