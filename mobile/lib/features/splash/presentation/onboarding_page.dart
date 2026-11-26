import 'dart:ui' show lerpDouble;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';

/// Onboarding 3-step carousel (`01-03`, `01-04`, `01-05`) introducing UniBook's
/// textbook transparency, next-semester auto-match & safe trading, and push
/// notification priming before Student Verification (`FLOW-01`, `PT-06`).
class OnboardingPage extends StatefulWidget {
  /// Creates an [OnboardingPage].
  const OnboardingPage({
    super.key,
    required this.onFinishToWelcome,
    required this.onSkip,
    this.onRequestNotifications,
    this.initialPage = 0,
  });

  /// Invoked when the user completes Step 3 (`01-05`) via primary CTA or defer.
  final VoidCallback onFinishToWelcome;

  /// Invoked when the user taps the top-right `"Bỏ qua"` button (`FLOW-01`).
  final VoidCallback onSkip;

  /// Optional OS push-notification permission request invoked by Step 3's
  /// primary CTA before calling [onFinishToWelcome].
  final Future<bool> Function()? onRequestNotifications;

  /// Initial onboarding page index (`0..2`).
  final int initialPage;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with SingleTickerProviderStateMixin {
  static const int _pageCount = 3;

  late final PageController _pageController;
  late final AnimationController _dotController;
  late int _currentPage;
  bool _requestingNotifications = false;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(0, _pageCount - 1);
    _pageController = PageController(initialPage: _currentPage);
    _dotController = AnimationController.unbounded(
      vsync: this,
      value: _currentPage.toDouble(),
    );
  }

  @override
  void dispose() {
    _dotController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _animateDotsTo(int targetPage) {
    if (!mounted) return;
    final target = targetPage.toDouble();
    if (UniBookMotionPolicy.shouldReduceMotion(context)) {
      _dotController.value = target;
      return;
    }
    final simulation = SpringSimulation(
      UniBookMotionTokens.springSnappy,
      _dotController.value,
      target,
      _dotController.velocity,
    );
    _dotController.animateWith(simulation);
  }

  void _handlePageChanged(int index) {
    if (_currentPage == index) return;
    setState(() {
      _currentPage = index;
    });
    UniBookHaptics.selectionClick();
    _animateDotsTo(index);
  }

  Future<void> _animateToPage(int targetPage) async {
    final clamped = targetPage.clamp(0, _pageCount - 1);
    if (!_pageController.hasClients) return;

    if (UniBookMotionPolicy.shouldReduceMotion(context)) {
      _pageController.jumpToPage(clamped);
      return;
    }

    await _pageController.animateToPage(
      clamped,
      duration: const Duration(milliseconds: 420),
      curve: _SpringCurve(UniBookMotionTokens.springSmooth),
    );
  }

  Future<void> _handlePrimaryStep3() async {
    if (_requestingNotifications) return;
    setState(() {
      _requestingNotifications = true;
    });
    try {
      await widget.onRequestNotifications?.call();
    } finally {
      if (mounted) {
        setState(() {
          _requestingNotifications = false;
        });
        widget.onFinishToWelcome();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;

    return UniBookScaffold(
      ambientGlow: true,
      canPop: _currentPage == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _requestingNotifications) return;
        if (_currentPage > 0) {
          _animateToPage(_currentPage - 1);
        }
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _OnboardingTopBar(
            pageController: _pageController,
            currentPage: _currentPage,
            initialPage: widget.initialPage.clamp(0, _pageCount - 1),
            isBusy: _requestingNotifications,
            onBack: () => _animateToPage(_currentPage - 1),
            onSkip: widget.onSkip,
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              onPageChanged: _handlePageChanged,
              children: <Widget>[
                const _StepScrollShell(
                  child: _Step1Transparency(),
                ),
                const _StepScrollShell(
                  child: _Step2NextSemSafety(),
                ),
                const _StepScrollShell(
                  child: _Step3CampusVerify(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              UniBookSpacing.gutter,
              8,
              UniBookSpacing.gutter,
              12,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Semantics(
                  label: 'Bước ${_currentPage + 1} trên $_pageCount',
                  child: _SpringPaginationDots(
                    controller: _dotController,
                    count: _pageCount,
                    activeColor: tokens.brandPrimary,
                    inactiveColor: tokens.borderDefault,
                  ),
                ),
                const SizedBox(height: 18),
                if (_currentPage < _pageCount - 1)
                  UniBookButton(
                    label: 'Tiếp theo',
                    trailingIcon: 'arrow_forward',
                    onPressed: () => _animateToPage(_currentPage + 1),
                  )
                else ...<Widget>[
                  UniBookButton(
                    label: 'Cho phép thông báo & Tiếp tục',
                    leadingIcon: 'notifications_active',
                    isLoading: _requestingNotifications,
                    onPressed: _handlePrimaryStep3,
                  ),
                  const SizedBox(height: 6),
                  _DeferStepButton(
                    enabled: !_requestingNotifications,
                    onPressed: widget.onFinishToWelcome,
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

class _OnboardingTopBar extends StatelessWidget {
  const _OnboardingTopBar({
    required this.pageController,
    required this.currentPage,
    required this.initialPage,
    required this.isBusy,
    required this.onBack,
    required this.onSkip,
  });

  final PageController pageController;
  final int currentPage;
  final int initialPage;
  final bool isBusy;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    return Container(
      constraints: const BoxConstraints(minHeight: UniBookSpacing.topBarHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: UniBookSpacing.gutter,
        vertical: 4,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          AnimatedBuilder(
            animation: pageController,
            builder: (context, child) {
              final double rawPage = pageController.hasClients
                  ? (pageController.page ?? currentPage.toDouble())
                  : initialPage.toDouble();
              final double progress = rawPage.clamp(0.0, 1.0);
              final double scale =
                  reduceMotion ? 1.0 : lerpDouble(0.82, 1.0, progress)!;

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ClipRect(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress,
                      child: IgnorePointer(
                        ignoring: progress < 0.2,
                        child: Opacity(
                          opacity: progress,
                          child: Transform.scale(
                            scale: scale,
                            alignment: Alignment.centerLeft,
                            child: UniBookBackButton(
                              enabled: !isBusy && progress >= 0.2,
                              onPressed: onBack,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12 * progress),
                  child!,
                ],
              );
            },
            child: const UniBookLogo(size: UniBookLogoSize.header36),
          ),
          Semantics(
            button: true,
            enabled: !isBusy,
            label: 'Bỏ qua giới thiệu',
            child: UniBookSpringPressable(
              enabled: !isBusy,
              spring: UniBookMotionTokens.springSnappy,
              enableHaptic: true,
              onTap: isBusy ? null : onSkip,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: UniBookSpacing.minTouchTarget,
                  minHeight: UniBookSpacing.minTouchTarget,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      'Bỏ qua',
                      style: text.cardTitle.copyWith(
                        color: tokens.textSecondary,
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
  }
}

class _StepScrollShell extends StatelessWidget {
  const _StepScrollShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: UniBookSpacing.gutter,
            vertical: 8,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 16).clamp(0.0, double.infinity),
            ),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _Step1Transparency extends StatelessWidget {
  const _Step1Transparency();

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final surfaceCard = Theme.of(context).colorScheme.surface;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 268,
          height: 204,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: <Widget>[
              Positioned.fill(
                top: 10,
                bottom: 10,
                left: 10,
                right: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                      colors: <Color>[
                        tokens.brandPrimarySoft,
                        tokens.peach.bg,
                        surfaceCard,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: tokens.borderSubtle, width: 1),
                  ),
                ),
              ),
              const UniBookBookCover(
                courseCode: 'CO2003',
                shortTitle: 'Cấu trúc dữ liệu & Giải thuật',
                subtitle: 'Tr. 42–48',
                paletteName: 'blue',
                size: UniBookBookCoverSize.hero,
                height: 152,
              ),
              Positioned(
                top: 0,
                left: 4,
                child: UniBookBadge.condition(
                  92,
                  showIcon: true,
                  compact: false,
                ),
              ),
              Positioned(
                top: 18,
                right: 0,
                child: UniBookBadge.highlight(
                  'Tr. 42–48',
                  iconName: 'ink_highlighter',
                  showBorder: true,
                  compact: true,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 6,
                child: UniBookBadge.freebie(
                  'Đồ tặng kèm',
                  showIcon: true,
                  compact: false,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            'Xem rõ trang đánh dấu & đồ tặng kèm',
            textAlign: TextAlign.center,
            style: text.displayHero.copyWith(
              fontSize: 22,
              height: 28 / 22,
            ),
          ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 328),
          child: Text(
            'Biết chính xác độ mới 92% của sách, trang đã highlight (Tr. 42–48) và tài liệu Bundled Freebie được khóa trên tặng kèm.',
            textAlign: TextAlign.center,
            style: text.bodyRegular
                .copyWith(
                  color: tokens.textSecondary,
                  height: 21 / 14,
                )
                .tabularNums,
          ),
        ),
      ],
    );
  }
}

class _Step2NextSemSafety extends StatelessWidget {
  const _Step2NextSemSafety();

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final surfaceCard = Theme.of(context).colorScheme.surface;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 300,
          height: 216,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: <Widget>[
              Positioned.fill(
                top: 12,
                bottom: 24,
                left: 12,
                right: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                      colors: <Color>[
                        tokens.brandPrimarySoft,
                        tokens.mint.bg,
                        surfaceCard,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: tokens.borderSubtle, width: 1),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 104,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: surfaceCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tokens.brandPrimary, width: 1.5),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              UniBookIcon(
                                'calendar_month',
                                size: 14,
                                color: tokens.brandPrimary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'KỲ MỚI 2026',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.captionTimestamp
                                      .copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.brandPrimary,
                                      )
                                      .tabularNums,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Center(
                            child: UniBookBookCover(
                              courseCode: 'MT1005',
                              shortTitle: 'Giải tích 2',
                              paletteName: 'mint',
                              size: UniBookBookCoverSize.list,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    UniBookIcon(
                      'swap_horiz',
                      size: 18,
                      color: tokens.peach.accent,
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 96,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.mint.bg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tokens.mint.accent, width: 1.5),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const UniBookIcon(
                            'shield-anti-scam',
                            semantic: true,
                            size: 40,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '0đ cọc',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.badgeMetadata
                                .copyWith(color: tokens.mint.text)
                                .tabularNums,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 0,
                left: 16,
                child: UniBookBadge.courseCode(
                  'Zero Cold Start • Kỳ tới',
                  compact: false,
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: <Widget>[
                    UniBookBadge.verifiedStudent(
                      'Campus Meetup',
                      showIcon: true,
                      compact: true,
                    ),
                    UniBookBadge.alert(
                      'COD đồng kiểm 0đ cọc',
                      iconName: 'gpp_maybe',
                      showBorder: true,
                      compact: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            'Gợi ý sách kỳ tới & Giao dịch an toàn',
            textAlign: TextAlign.center,
            style: text.displayHero.copyWith(
              fontSize: 22,
              height: 28 / 22,
            ),
          ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 328),
          child: Text(
            'Tự động gợi ý sách theo môn kỳ tới (Zero Cold Start). Giao nhận qua Campus Meetup hoặc COD đồng kiểm 0đ cọc, chặn cảnh báo nếu đòi chuyển khoản.',
            textAlign: TextAlign.center,
            style: text.bodyRegular
                .copyWith(
                  color: tokens.textSecondary,
                  height: 21 / 14,
                )
                .tabularNums,
          ),
        ),
      ],
    );
  }
}

class _Step3CampusVerify extends StatelessWidget {
  const _Step3CampusVerify();

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: tokens.brandPrimarySoft.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const UniBookLogo(size: UniBookLogoSize.hero80),
        ),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            'Sẵn sàng kết nối sinh viên cùng trường',
            textAlign: TextAlign.center,
            style: text.displayHero.copyWith(
              fontSize: 22,
              height: 28 / 22,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _PermissionInfoCard(
          iconName: 'verified_user',
          iconBg: tokens.mint.bg,
          iconColor: tokens.mint.text,
          title: 'Xác minh sinh viên chính chủ',
          description:
              'Dùng email .edu.vn hoặc ảnh Thẻ sinh viên để giữ cộng đồng trao đổi tin cậy.',
        ),
        const SizedBox(height: 10),
        _PermissionInfoCard(
          iconName: 'notifications_active',
          iconBg: tokens.brandPrimarySoft,
          iconColor: tokens.brandPrimary,
          title: 'Nhận gợi ý sách kỳ tới tự động',
          description:
              'Cho phép thông báo để nhận tin nhắn ngay khi khóa trên đăng đúng môn bạn học.',
        ),
      ],
    );
  }
}

class _PermissionInfoCard extends StatelessWidget {
  const _PermissionInfoCard({
    required this.iconName,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.description,
  });

  final String iconName;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isDark = context.isDarkMode;
    final surfaceCard = Theme.of(context).colorScheme.surface;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceCard,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle, width: 1),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: UniBookRadius.inputBorderRadius,
            ),
            alignment: Alignment.center,
            child: UniBookIcon(
              iconName,
              size: 22,
              color: iconColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: text.cardTitle.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: text.badgeMetadata.copyWith(
                    fontWeight: FontWeight.w400,
                    color: tokens.textSecondary,
                    height: 17 / 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeferStepButton extends StatelessWidget {
  const _DeferStepButton({
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Để sau, tiếp tục',
      child: UniBookSpringPressable(
        enabled: enabled,
        spring: UniBookMotionTokens.springSnappy,
        enableHaptic: true,
        onTap: enabled ? onPressed : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: double.infinity,
            minHeight: UniBookSpacing.minTouchTarget,
          ),
          child: Center(
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text(
                'Để sau, tiếp tục',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.cardTitle.copyWith(
                  color: enabled ? tokens.brandPrimary : tokens.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpringPaginationDots extends StatelessWidget {
  const _SpringPaginationDots({
    required this.controller,
    required this.count,
    required this.activeColor,
    required this.inactiveColor,
  });

  final AnimationController controller;
  final int count;
  final Color activeColor;
  final Color inactiveColor;

  static const double _dotDiameter = 6.0;
  static const double _activeWidth = 20.0;
  static const double _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final totalWidth =
        _activeWidth + ((count - 1) * _dotDiameter) + ((count - 1) * _gap);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return CustomPaint(
          size: Size(totalWidth, _dotDiameter),
          painter: _DotsPainter(
            progress: controller.value.clamp(0.0, (count - 1).toDouble()),
            count: count,
            activeColor: activeColor,
            inactiveColor: inactiveColor,
          ),
        );
      },
    );
  }
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter({
    required this.progress,
    required this.count,
    required this.activeColor,
    required this.inactiveColor,
  });

  final double progress;
  final int count;
  final Color activeColor;
  final Color inactiveColor;

  @override
  void paint(Canvas canvas, Size size) {
    const dotSize = _SpringPaginationDots._dotDiameter;
    const activeExtra = _SpringPaginationDots._activeWidth - dotSize;
    const gap = _SpringPaginationDots._gap;

    double cursorX = 0;
    for (int i = 0; i < count; i++) {
      final weight = (1.0 - (progress - i).abs()).clamp(0.0, 1.0);
      final width = dotSize + (activeExtra * weight);
      final paint = Paint()
        ..color = Color.lerp(inactiveColor, activeColor, weight) ?? activeColor;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(cursorX, 0, width, dotSize),
        const Radius.circular(dotSize / 2),
      );
      canvas.drawRRect(rect, paint);
      cursorX += width + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DotsPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.count != count ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}

class _SpringCurve extends Curve {
  const _SpringCurve(this.spring);

  final SpringDescription spring;

  @override
  double transformInternal(double t) {
    final simulation = SpringSimulation(spring, 0.0, 1.0, 0.0);
    return simulation.x(t * 0.45).clamp(0.0, 1.0);
  }
}
