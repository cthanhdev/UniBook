import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import 'widgets/otp_pin_input.dart';
import 'widgets/reauth_lockout_sheet.dart';

/// Covers `02-03` (6-digit OTP Verification with `tabularNums` countdown),
/// `02-09` (OTP Error / Expired 5 minutes with Spam hints & Resend), and
/// triggers `02-12` (`ReauthLockoutSheet`) on 5 wrong attempts (`SEC-03`).
class OtpVerificationPage extends StatelessWidget {
  /// Creates an [OtpVerificationPage].
  const OtpVerificationPage({
    super.key,
    required this.email,
    required this.otpCode,
    required this.resendRemainingSeconds,
    this.lockoutRemainingSeconds = 0,
    this.otpError,
    this.isOffline = false,
    this.isSubmitting = false,
    required this.onBackSwitchEmail,
    required this.onOtpChanged,
    required this.onVerify,
    required this.onResendOtp,
    required this.onOpenLockoutSheet,
  });

  /// Target `.edu.vn` email address.
  final String email;

  /// Current 6-digit OTP value.
  final String otpCode;

  /// Remaining seconds before resend OTP unlocks (`01:59` -> `00:00`).
  final int resendRemainingSeconds;

  /// Remaining lockout seconds (`> 0` when locked for `15:00`, `SEC-03`).
  final int lockoutRemainingSeconds;

  /// Inline error message (`02-09`).
  final String? otpError;

  /// Whether device/mock is offline (`ST-08`).
  final bool isOffline;

  /// Single-flight submit guard (`FLOW-12`).
  final bool isSubmitting;

  /// Back / `"Đổi Email / MSSV"` callback (`FLOW-05` + `RB-08`).
  final VoidCallback onBackSwitchEmail;

  /// OTP input changed callback.
  final ValueChanged<String> onOtpChanged;

  /// Primary CTA verify OTP callback (`M-AUTH-03`).
  final VoidCallback onVerify;

  /// Resend OTP callback (`M-AUTH-05`).
  final VoidCallback onResendOtp;

  /// Opens `ReauthLockoutSheet` (`02-12`).
  final VoidCallback onOpenLockoutSheet;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final hasError = otpError != null && otpError!.isNotEmpty;
    final isLocked = lockoutRemainingSeconds > 0;
    final canResend = resendRemainingSeconds <= 0 && !isSubmitting && !isLocked;

    return UniBookScaffold(
      ambientGlow: true,
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !isSubmitting) {
          onBackSwitchEmail();
        }
      },
      topBar: UniBookTopBar.subpage(
        title: '',
        onBack: onBackSwitchEmail,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: tokens.brandPrimarySoft,
            borderRadius: UniBookRadius.pillBorderRadius,
            border: Border.all(
              color: tokens.borderDefault.withValues(alpha: 0.6),
            ),
          ),
          child: Text(
            'Bước 2/2',
            style: text.badgeMetadata.tabularNums.copyWith(
              color: tokens.textPrimary,
            ),
          ),
        ),
      ),
      bottomBar: UniBookStickyBottomBar(
        enableBlur: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (isLocked)
              UniBookButton(
                key: const ValueKey<String>('otp_open_lockout_sheet_button'),
                label:
                    'Tạm khóa ${formatMinutesSeconds(lockoutRemainingSeconds)} • Xem lối thoát',
                variant: UniBookButtonVariant.destructive,
                leadingIcon: 'lock_clock',
                onPressed: onOpenLockoutSheet,
              )
            else if (hasError)
              UniBookButton(
                key: const ValueKey<String>('otp_resend_primary_button'),
                label: canResend
                    ? 'Gửi lại mã OTP mới'
                    : 'Gửi lại sau ${formatMinutesSeconds(resendRemainingSeconds)}',
                leadingIcon: 'refresh',
                isLoading: isSubmitting,
                onPressed: canResend ? onResendOtp : null,
              )
            else
              UniBookButton(
                key: const ValueKey<String>('otp_verify_submit_button'),
                label: 'Xác nhận mã OTP',
                trailingIcon: 'arrow_forward',
                isLoading: isSubmitting,
                onPressed: (otpCode.length == 6 && !isSubmitting)
                    ? onVerify
                    : null,
              ),
            const SizedBox(height: 8),
            UniBookButton(
              key: const ValueKey<String>('otp_switch_email_button'),
              label: 'Đổi Email / MSSV',
              variant: UniBookButtonVariant.outline,
              leadingIcon: 'edit',
              onPressed: onBackSwitchEmail,
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              UniBookSpacing.gutter,
              6,
              UniBookSpacing.gutter,
              16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  hasError
                      ? 'Mã OTP chưa đúng hoặc hết hạn'
                      : 'Nhập mã xác minh OTP',
                  style: text.screenTitle,
                ),
                const SizedBox(height: 6),
                Text(
                  'Mã 6 chữ số đã được gửi tới $email',
                  style: text.bodyRegular.copyWith(
                    fontSize: 13.5,
                    color: tokens.textSecondary,
                  ),
                ),
                if (isOffline) ...<Widget>[
                  const SizedBox(height: 12),
                  UniBookAlertBanner.offline(
                    title: 'Không thể kết nối mạng',
                    message:
                        'Email và MSSV đã được lưu tạm. Kiểm tra mạng rồi thử xác nhận lại.',
                    retryLabel: 'Thử lại',
                    onRetry: onVerify,
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: UniBookRadius.cardBorderRadius,
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      OtpPinInput(
                        value: otpCode,
                        errorText: otpError,
                        enabled: !isLocked && !isSubmitting,
                        onChanged: onOtpChanged,
                      ),
                      const SizedBox(height: 14),
                      if (hasError) ...<Widget>[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.alert.bg,
                            borderRadius: UniBookRadius.inputBorderRadius,
                            border: Border.all(color: tokens.alert.accent),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              UniBookIcon(
                                'error',
                                size: 20,
                                color: tokens.alert.accent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      otpError!,
                                      style: text.badgeMetadata.copyWith(
                                        color: tokens.alert.text,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Mã cũ sẽ tự hủy khi bạn yêu cầu mã mới hoặc đổi email.',
                                      style: text.captionTimestamp.copyWith(
                                        color: tokens.alert.text,
                                      ),
                                    ),
                                  ],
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
                            borderRadius: UniBookRadius.inputBorderRadius,
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  UniBookIcon(
                                    'tips_and_updates',
                                    size: 16,
                                    color: tokens.brandPrimary,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Gợi ý giải quyết nhanh:',
                                      style: text.badgeMetadata,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '• Kiểm tra thư mục Thư rác (Spam) trong hộp thư trường.\n• Mã mới có hiệu lực trong 05:00 (gợi ý mock: 123456).',
                                style: text.captionTimestamp.tabularNums.copyWith(
                                  color: tokens.textSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...<Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Row(
                                children: <Widget>[
                                  UniBookIcon(
                                    'timer',
                                    size: 16,
                                    color: tokens.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      resendRemainingSeconds > 0
                                          ? 'Gửi lại sau ${formatMinutesSeconds(resendRemainingSeconds)}'
                                          : 'Có thể gửi lại mã mới',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.captionTimestamp.tabularNums
                                          .copyWith(
                                        color: tokens.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            UniBookSpringPressable(
                              key: const ValueKey<String>(
                                'otp_inline_resend_button',
                              ),
                              enabled: canResend,
                              onTap: canResend ? onResendOtp : null,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: UniBookSpacing.minTouchTarget,
                                ),
                                child: Center(
                                  widthFactor: 1,
                                  child: Text(
                                    'Gửi lại mã',
                                    style: text.badgeMetadata.copyWith(
                                      color: canResend
                                          ? tokens.brandPrimary
                                          : tokens.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (kDebugMode) ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            'Mã kiểm thử: nhập 123456 để xác minh, 000000 để thử hết hạn.',
                            style: text.captionTimestamp.tabularNums.copyWith(
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                if (hasError && !isLocked && otpCode.length == 6) ...<Widget>[
                  const SizedBox(height: 12),
                  UniBookButton(
                    key: const ValueKey<String>('otp_retry_verify_button'),
                    label: 'Thử xác nhận lại mã vừa nhập',
                    variant: UniBookButtonVariant.secondary,
                    isLoading: isSubmitting,
                    onPressed: onVerify,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
