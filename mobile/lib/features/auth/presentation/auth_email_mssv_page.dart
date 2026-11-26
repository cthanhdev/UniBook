import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../domain/auth_repository.dart';
import 'widgets/university_picker_sheet.dart';

/// Covers `02-02` (New Student Verification), `02-05` (Email `.edu.vn` Error),
/// `02-07` (Offline Local Draft with `"Đã lưu lúc HH:MM"` + Retry), and
/// `02-08` (Returning Student Sign-In).
class AuthEmailMssvPage extends StatefulWidget {
  /// Creates an [AuthEmailMssvPage].
  const AuthEmailMssvPage({
    super.key,
    required this.mode,
    required this.universities,
    required this.selectedUniversityId,
    required this.email,
    required this.mssv,
    this.emailError,
    this.mssvError,
    this.draftSavedAt,
    this.isOffline = false,
    this.offlineMessage,
    this.isSubmitting = false,
    required this.onBack,
    required this.onUniversityChanged,
    required this.onEmailChanged,
    required this.onMssvChanged,
    required this.onEmailBlur,
    required this.onMssvBlur,
    required this.onClearEmail,
    required this.onSwitchMode,
    required this.onSwitchToIdCard,
    required this.onSubmit,
    this.onRetryOffline,
  });

  /// Register (`02-02`) vs Returning Sign-In (`02-08`).
  final AuthFormMode mode;

  /// Supported university options (`M-AUTH-01`).
  final List<UniversityOption> universities;

  /// Currently selected university ID.
  final String selectedUniversityId;

  /// Current email text (preserved across Back `FLOW-05`).
  final String email;

  /// Current MSSV text (preserved across Back `FLOW-05`).
  final String mssv;

  /// Inline `.edu.vn` validation error (`02-05`).
  final String? emailError;

  /// Inline MSSV validation error.
  final String? mssvError;

  /// Autosave timestamp rendered as `"Đã lưu lúc HH:MM"` (`FLOW-06`, `RB-07`).
  final DateTime? draftSavedAt;

  /// Whether offline draft banner (`02-07`) should be displayed.
  final bool isOffline;

  /// Optional offline banner copy.
  final String? offlineMessage;

  /// Locks primary CTA during request (`FLOW-12`).
  final bool isSubmitting;

  /// Back navigation callback.
  final VoidCallback onBack;

  /// University selection callback.
  final ValueChanged<String> onUniversityChanged;

  /// Email input callback.
  final ValueChanged<String> onEmailChanged;

  /// MSSV input callback.
  final ValueChanged<String> onMssvChanged;

  /// Email `onBlur` validation callback (`FORM-02`).
  final VoidCallback onEmailBlur;

  /// MSSV `onBlur` validation callback (`FORM-02`).
  final VoidCallback onMssvBlur;

  /// Clears email field (`02-05`).
  final VoidCallback onClearEmail;

  /// Toggles between register (`02-02`) and sign-in (`02-08`).
  final ValueChanged<AuthFormMode> onSwitchMode;

  /// Escape route to Student ID Card upload (`02-06`).
  final VoidCallback onSwitchToIdCard;

  /// Primary submit CTA (`Gửi mã xác minh (OTP)` / `Nhận mã đăng nhập (OTP)`).
  final VoidCallback onSubmit;

  /// Retry callback for `02-07` offline banner.
  final VoidCallback? onRetryOffline;

  @override
  State<AuthEmailMssvPage> createState() => _AuthEmailMssvPageState();
}

class _AuthEmailMssvPageState extends State<AuthEmailMssvPage> {
  late final TextEditingController _emailController;
  late final TextEditingController _mssvController;
  late final FocusNode _emailFocusNode;
  late final FocusNode _mssvFocusNode;
  final GlobalKey _emailFieldKey = GlobalKey();
  final GlobalKey _mssvFieldKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.email);
    _mssvController = TextEditingController(text: widget.mssv);
    _emailFocusNode = FocusNode();
    _mssvFocusNode = FocusNode();
  }

  void _scrollToFirstError(GlobalKey fieldKey) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = fieldKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: UniBookMotionTokens.fadeQuick,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        );
      }
    });
  }

  void _handleSubmitPressed() {
    widget.onSubmit();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.emailError != null && widget.emailError!.isNotEmpty) {
        _scrollToFirstError(_emailFieldKey);
        _emailFocusNode.requestFocus();
      } else if (widget.mssvError != null && widget.mssvError!.isNotEmpty) {
        _scrollToFirstError(_mssvFieldKey);
        _mssvFocusNode.requestFocus();
      }
    });
  }

  @override
  void didUpdateWidget(covariant AuthEmailMssvPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_emailController.text != widget.email) {
      _emailController.value = TextEditingValue(
        text: widget.email,
        selection: TextSelection.collapsed(offset: widget.email.length),
      );
    }
    if (_mssvController.text != widget.mssv) {
      _mssvController.value = TextEditingValue(
        text: widget.mssv,
        selection: TextSelection.collapsed(offset: widget.mssv.length),
      );
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _mssvController.dispose();
    _emailFocusNode.dispose();
    _mssvFocusNode.dispose();
    super.dispose();
  }

  UniversityOption? get _selectedUniversity {
    for (final uni in widget.universities) {
      if (uni.id == widget.selectedUniversityId) return uni;
    }
    return widget.universities.isNotEmpty ? widget.universities.first : null;
  }

  String _formatTime(DateTime time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _openUniversityPicker() async {
    if (widget.universities.isEmpty) return;
    final picked = await UniversityPickerSheet.show(
      context,
      universities: widget.universities,
      selectedId: widget.selectedUniversityId,
    );
    if (picked != null) {
      widget.onUniversityChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isSignIn = widget.mode == AuthFormMode.signIn;
    final uni = _selectedUniversity;
    final domainHint = uni?.allowedEmailDomain ?? 'hcmut.edu.vn';
    final hasEmailError =
        widget.emailError != null && widget.emailError!.isNotEmpty;
    final emailLooksValid = !hasEmailError &&
        widget.email.trim().toLowerCase().endsWith('@$domainHint');

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: '',
        onBack: widget.onBack,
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
            'Bước 1/2',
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
            UniBookButton(
              key: const ValueKey<String>('auth_submit_otp_button'),
              label: isSignIn
                  ? 'Nhận mã đăng nhập (OTP)'
                  : 'Gửi mã xác minh (OTP)',
              trailingIcon: 'arrow_forward',
              isLoading: widget.isSubmitting,
              onPressed: _handleSubmitPressed,
            ),
            const SizedBox(height: 4),
            Center(
              child: Semantics(
                button: true,
                label: isSignIn
                    ? 'Mất quyền truy cập email trường? Chụp Thẻ sinh viên'
                    : 'Chưa có email trường? Xác minh bằng ảnh Thẻ sinh viên',
                child: UniBookSpringPressable(
                  onTap: widget.onSwitchToIdCard,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: UniBookSpacing.minTouchTarget,
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          isSignIn
                              ? 'Đổi thiết bị hoặc mất quyền truy cập email trường?'
                              : 'Chưa có email trường? Xác minh bằng ảnh Thẻ SV →',
                          textAlign: TextAlign.center,
                          style: text.badgeMetadata.copyWith(
                            color: tokens.brandPrimary,
                          ),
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
                  isSignIn
                      ? 'Đăng nhập tài khoản sinh viên'
                      : 'Xác minh tài khoản sinh viên',
                  style: text.screenTitle,
                ),
                const SizedBox(height: 6),
                Text(
                  isSignIn
                      ? 'Nhập email .edu.vn và MSSV đã đăng ký để nhận mã OTP 6 chữ số.'
                      : 'Giai đoạn đầu ưu tiên sinh viên cùng trường để đảm bảo cộng đồng trao đổi an toàn.',
                  style: text.bodyRegular.copyWith(
                    fontSize: 13.5,
                    color: tokens.textSecondary,
                  ),
                ),
                if (widget.isOffline) ...<Widget>[
                  const SizedBox(height: 12),
                  UniBookAlertBanner.offline(
                    title: 'Đang ngoại tuyến — Đã lưu bản nháp an toàn',
                    message: widget.offlineMessage ??
                        'Không thể kết nối. Thông tin trường, email và MSSV của bạn vẫn được giữ lại.',
                    retryLabel: 'Thử lại',
                    onRetry: widget.onRetryOffline ?? widget.onSubmit,
                  ),
                ],
                const SizedBox(height: 14),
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
                      // Field 1: University selector
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Trường đại học',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.badgeMetadata,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            fit: FlexFit.loose,
                            child: UniBookBadge.verifiedStudent('Đã hỗ trợ'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        button: true,
                        label: 'Chọn trường đại học',
                        child: UniBookSpringPressable(
                          key: const ValueKey<String>(
                            'auth_university_selector',
                          ),
                          onTap: _openUniversityPicker,
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: UniBookSpacing.controlHeight,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.surfaceSubtle,
                              borderRadius: UniBookRadius.inputBorderRadius,
                              border: Border.all(color: tokens.borderDefault),
                            ),
                            child: Row(
                              children: <Widget>[
                                UniBookIcon(
                                  'school',
                                  size: 18,
                                  color: tokens.brandPrimary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    uni?.name ?? 'ĐH Bách Khoa - ĐHQG TP.HCM',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.cardTitle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                UniBookIcon(
                                  'keyboard_arrow_down',
                                  size: 20,
                                  color: tokens.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Field 2: Student Email (.edu.vn)
                      KeyedSubtree(
                        key: _emailFieldKey,
                        child: UniBookTextField(
                          key: const ValueKey<String>('auth_email_field'),
                          label: 'Email sinh viên (.edu.vn)',
                          controller: _emailController,
                          focusNode: _emailFocusNode,
                        hintText: 'ten.sv@$domainHint',
                        helperText: hasEmailError
                            ? null
                            : 'Đuôi email hợp lệ: @$domainHint',
                        errorText: widget.emailError,
                        prefixIconName: 'mail',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        labelTrailing: Text(
                          hasEmailError ? 'Không hợp lệ' : 'Nhận mã OTP',
                          style: text.captionTimestamp.copyWith(
                            color: hasEmailError
                                ? tokens.alert.text
                                : tokens.brandPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        suffix: hasEmailError
                            ? IconButton(
                                key: const ValueKey<String>(
                                  'auth_clear_email_button',
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: UniBookSpacing.minTouchTarget,
                                  minHeight: UniBookSpacing.minTouchTarget,
                                ),
                                onPressed: widget.onClearEmail,
                                icon: UniBookIcon(
                                  'close',
                                  size: 16,
                                  color: tokens.alert.text,
                                ),
                              )
                            : emailLooksValid
                                ? Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: tokens.mint.bg,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: UniBookIcon(
                                      'check',
                                      size: 13,
                                      color: tokens.mint.text,
                                    ),
                                  )
                                : null,
                        onChanged: widget.onEmailChanged,
                        onBlur: widget.onEmailBlur,
                      ),
                      ),
                      const SizedBox(height: 14),

                      // Field 3: MSSV
                      KeyedSubtree(
                        key: _mssvFieldKey,
                        child: UniBookTextField(
                          key: const ValueKey<String>('auth_mssv_field'),
                          label: 'Mã số sinh viên (MSSV)',
                          controller: _mssvController,
                          focusNode: _mssvFocusNode,
                        hintText: 'VD: 2210482',
                        errorText: widget.mssvError,
                        prefixIconName: 'badge',
                        tabularNums: true,
                        textInputAction: TextInputAction.done,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[A-Za-z0-9]'),
                          ),
                        ],
                        labelTrailing: Text(
                          'Bảo mật',
                          style: text.captionTimestamp.copyWith(
                            color: tokens.textMuted,
                          ),
                        ),
                        suffix: widget.mssv.trim().length >= 5 &&
                                widget.mssvError == null
                            ? UniBookBadge.verifiedStudent('Hợp lệ')
                            : null,
                        onChanged: widget.onMssvChanged,
                        onBlur: widget.onMssvBlur,
                        onSubmitted: (_) => widget.onSubmit(),
                      ),
                      ),

                      if (widget.draftSavedAt != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.sand.bg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: <Widget>[
                              UniBookIcon(
                                'save',
                                size: 15,
                                color: tokens.sand.text,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Đã lưu bản nháp cục bộ lúc ${_formatTime(widget.draftSavedAt!)}',
                                  style: text.captionTimestamp.tabularNums
                                      .copyWith(color: tokens.sand.text),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: UniBookSpringPressable(
                    key: const ValueKey<String>('auth_switch_mode_button'),
                    onTap: () => widget.onSwitchMode(
                      isSignIn ? AuthFormMode.register : AuthFormMode.signIn,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: UniBookSpacing.minTouchTarget,
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            isSignIn
                                ? 'Chưa có tài khoản? Xác minh sinh viên mới'
                                : 'Đã có tài khoản? Đăng nhập ngay',
                            style: text.badgeMetadata.copyWith(
                              color: tokens.brandPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
