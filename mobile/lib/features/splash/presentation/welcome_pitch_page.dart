import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';

/// Welcome & Campus Pitch screen (`02-01`) presented after Onboarding or when
/// unauthenticated users enter the verification gate (`FLOW-01`).
class WelcomePitchPage extends StatelessWidget {
  /// Creates a [WelcomePitchPage].
  const WelcomePitchPage({
    super.key,
    required this.onVerifyStudent,
    required this.onSignIn,
    required this.onGuestPreview,
  });

  /// Primary CTA (`"Xác minh sinh viên ngay"`).
  final VoidCallback onVerifyStudent;

  /// Outline CTA (`"Đã có tài khoản? Đăng nhập"`).
  final VoidCallback onSignIn;

  /// Secondary read-only entry (`"Xem thử giáo trình (Chỉ đọc)"`).
  final VoidCallback onGuestPreview;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookScaffold(
      ambientGlow: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: UniBookSpacing.gutter,
              vertical: 10,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    (constraints.maxHeight - 20).clamp(0.0, double.infinity),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            UniBookLogoSize.hero80.borderRadius,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: context.isDarkMode
                                  ? UniBookColors.shadowInkDark
                                  : UniBookColors.shadowInkLight,
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const UniBookLogo(
                          size: UniBookLogoSize.hero80,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'UniBook',
                        style: text.displayHero.copyWith(
                          fontSize: 22,
                          height: 28 / 22,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.brandPrimarySoft.withValues(alpha: 0.8),
                          borderRadius: UniBookRadius.pillBorderRadius,
                        ),
                        child: Text(
                          'CAMPUS EXCHANGE',
                          style: text.captionTimestamp.copyWith(
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                            color: tokens.brandPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const _WelcomeCampusSpotIllustration(),
                  const SizedBox(height: 10),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 332),
                        child: Text(
                          'Trao đổi & Mua lại giáo trình ngay trong trường',
                          textAlign: TextAlign.center,
                          style: text.displayHero.copyWith(
                            fontSize: 22,
                            height: 29 / 22,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 332),
                        child: Text(
                          'Kết nối sinh viên khóa trên, xem rõ trang đánh dấu, đồ tặng kèm và nhận gợi ý sách tự động cho kỳ tới.',
                          textAlign: TextAlign.center,
                          style: text.bodyRegular.copyWith(
                            color: tokens.textSecondary,
                            height: 20 / 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          UniBookBadge.verifiedStudent(
                            'Verified Student',
                            showIcon: true,
                            compact: false,
                          ),
                          UniBookBadge.alert(
                            'Không chuyển cọc',
                            iconName: 'money_off',
                            showBorder: true,
                            compact: false,
                          ),
                          const _CampusMeetupBadge(),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      UniBookButton(
                        label: 'Xác minh sinh viên ngay',
                        trailingIcon: 'arrow_forward',
                        variant: UniBookButtonVariant.primary,
                        onPressed: onVerifyStudent,
                      ),
                      const SizedBox(height: 10),
                      UniBookButton(
                        label: 'Đã có tài khoản? Đăng nhập',
                        variant: UniBookButtonVariant.outline,
                        onPressed: onSignIn,
                      ),
                      const SizedBox(height: 4),
                      Semantics(
                        button: true,
                        label: 'Xem thử giáo trình (Chỉ đọc)',
                        child: UniBookSpringPressable(
                          spring: UniBookMotionTokens.springSnappy,
                          enableHaptic: true,
                          onTap: onGuestPreview,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: double.infinity,
                              minHeight: UniBookSpacing.minVisualTarget,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  UniBookIcon(
                                    'visibility',
                                    size: 16,
                                    color: tokens.brandPrimary,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Xem thử giáo trình (Chỉ đọc)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.cardTitle.copyWith(
                                        color: tokens.brandPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CampusMeetupBadge extends StatelessWidget {
  const _CampusMeetupBadge();

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.brandPrimarySoft,
        borderRadius: UniBookRadius.pillBorderRadius,
        border: Border.all(color: tokens.borderDefault, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          UniBookIcon(
            'location_on',
            size: 14,
            color: tokens.textPrimary,
          ),
          const SizedBox(width: 4),
          Text(
            'Gặp tại cơ sở trường',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.badgeMetadata.copyWith(color: tokens.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _WelcomeCampusSpotIllustration extends StatelessWidget {
  const _WelcomeCampusSpotIllustration();

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final surfaceCard = Theme.of(context).colorScheme.surface;
    final isDark = context.isDarkMode;

    return Semantics(
      label: 'Minh họa hai sinh viên trao đổi giáo trình trong trường',
      child: SizedBox(
        width: 240,
        height: 144,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Positioned(
              left: 0,
              top: 12,
              child: Container(
                width: 168,
                height: 118,
                decoration: BoxDecoration(
                  color: tokens.brandPrimarySoft.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(80),
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 6,
              child: Container(
                width: 136,
                height: 104,
                decoration: BoxDecoration(
                  color: tokens.peach.bg.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(72),
                ),
              ),
            ),
            CustomPaint(
              size: const Size(240, 144),
              painter: _CampusExchangePainter(
                inkColor: tokens.textPrimary,
                cardColor: surfaceCard,
                groundColor: tokens.borderSubtle,
                brandCta: tokens.brandCta,
                brandAccent: tokens.brandPrimary,
                mintSurface: tokens.mint.bg,
                mintAccent: tokens.mint.accent,
                peachSurface: tokens.peach.bg,
                peachAccent: UniBookColors.peachLight.accent,
                peachInk: tokens.peach.text,
                sandAccent: tokens.sand.accent,
                hairColor: isDark ? tokens.borderSubtle : tokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CampusExchangePainter extends CustomPainter {
  const _CampusExchangePainter({
    required this.inkColor,
    required this.cardColor,
    required this.groundColor,
    required this.brandCta,
    required this.brandAccent,
    required this.mintSurface,
    required this.mintAccent,
    required this.peachSurface,
    required this.peachAccent,
    required this.peachInk,
    required this.sandAccent,
    required this.hairColor,
  });

  final Color inkColor;
  final Color cardColor;
  final Color groundColor;
  final Color brandCta;
  final Color brandAccent;
  final Color mintSurface;
  final Color mintAccent;
  final Color peachSurface;
  final Color peachAccent;
  final Color peachInk;
  final Color sandAccent;
  final Color hairColor;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 240.0;
    final sy = size.height / 156.0;
    canvas.save();
    canvas.scale(sx, sy);

    final stroke = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final thickArm = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    // Campus ground line
    canvas.drawLine(
      const Offset(24, 108),
      const Offset(216, 108),
      Paint()
        ..color = groundColor
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // Floating heart above exchanged book
    final heartPath = Path()
      ..moveTo(120, 28)
      ..cubicTo(116, 22, 101, 22, 101, 30.5)
      ..cubicTo(101, 37, 113, 46, 120, 50)
      ..cubicTo(127, 46, 139, 37, 139, 30.5)
      ..cubicTo(139, 22, 124, 22, 120, 28)
      ..close();
    canvas.drawPath(heartPath, Paint()..color = peachAccent);
    canvas.drawPath(heartPath, stroke);

    // Left student (Senior)
    _drawStudentLeft(canvas, stroke, thickArm);

    // Right student (Junior)
    _drawStudentRight(canvas, stroke, thickArm);

    // Center textbook with highlight & gift tag
    _drawBook(canvas, stroke);

    // Two subtle sparkles
    _drawSparkle(canvas, const Offset(87, 40), 6.5, sandAccent);
    _drawSparkle(canvas, const Offset(153.5, 45.5), 5.5, brandAccent);

    canvas.restore();
  }

  void _drawStudentLeft(Canvas canvas, Paint stroke, Paint thickArm) {
    // Head
    canvas.drawCircle(const Offset(56, 52), 17, Paint()..color = mintSurface);
    canvas.drawCircle(const Offset(56, 52), 17, stroke);

    // Hair cap
    final hair = Path()
      ..moveTo(42, 50)
      ..quadraticBezierTo(44, 37, 56, 37)
      ..quadraticBezierTo(68, 37, 70, 50)
      ..quadraticBezierTo(63, 46, 56, 46)
      ..quadraticBezierTo(49, 46, 42, 50)
      ..close();
    canvas.drawPath(hair, Paint()..color = hairColor);
    canvas.drawPath(hair, stroke..strokeWidth = 1.2);
    stroke.strokeWidth = 1.75;

    // Eyes & smile
    final dot = Paint()..color = inkColor;
    canvas.drawCircle(const Offset(52, 53), 1.5, dot);
    canvas.drawCircle(const Offset(61, 53), 1.5, dot);
    final smile = Path()
      ..moveTo(53, 58)
      ..quadraticBezierTo(56, 60.5, 59, 58);
    canvas.drawPath(
      smile,
      Paint()
        ..color = inkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );

    // Shirt
    final shirt = Path()
      ..moveTo(37, 96)
      ..cubicTo(37, 77, 44, 71, 56, 71)
      ..cubicTo(68, 71, 75, 77, 75, 96);
    canvas.drawPath(shirt, Paint()..color = brandCta);
    canvas.drawPath(shirt, stroke);

    // Student ID lanyard & card
    final lanyard = Path()
      ..moveTo(51, 71)
      ..lineTo(54, 84)
      ..lineTo(57, 71);
    canvas.drawPath(
      lanyard,
      Paint()
        ..color = peachAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final idCard = RRect.fromRectAndRadius(
      const Rect.fromLTWH(52, 84, 7, 9),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(idCard, Paint()..color = cardColor);
    canvas.drawRRect(
      idCard,
      Paint()
        ..color = inkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Arm extending book
    canvas.drawLine(const Offset(72, 82), const Offset(96, 88), thickArm);
  }

  void _drawStudentRight(Canvas canvas, Paint stroke, Paint thickArm) {
    // Head
    canvas.drawCircle(const Offset(184, 52), 17, Paint()..color = peachSurface);
    canvas.drawCircle(const Offset(184, 52), 17, stroke);

    // Hair & ponytail
    final hair = Path()
      ..moveTo(170, 53)
      ..quadraticBezierTo(172, 36, 185, 36)
      ..quadraticBezierTo(197, 36, 199, 53)
      ..quadraticBezierTo(191, 47, 184, 47)
      ..quadraticBezierTo(177, 47, 170, 53)
      ..close();
    canvas.drawPath(hair, Paint()..color = hairColor);
    canvas.drawPath(hair, stroke..strokeWidth = 1.2);

    final ponytail = Path()
      ..moveTo(198, 48)
      ..quadraticBezierTo(207, 46, 205, 57)
      ..quadraticBezierTo(202, 61, 198, 58)
      ..close();
    canvas.drawPath(ponytail, Paint()..color = hairColor);
    canvas.drawPath(ponytail, stroke);
    stroke.strokeWidth = 1.75;

    // Eyes & smile
    final dot = Paint()..color = inkColor;
    canvas.drawCircle(const Offset(180, 53), 1.5, dot);
    canvas.drawCircle(const Offset(189, 53), 1.5, dot);
    final smile = Path()
      ..moveTo(181, 58)
      ..quadraticBezierTo(184, 60.5, 187, 58);
    canvas.drawPath(
      smile,
      Paint()
        ..color = inkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );

    // Shirt
    final shirt = Path()
      ..moveTo(165, 96)
      ..cubicTo(165, 77, 172, 71, 184, 71)
      ..cubicTo(196, 71, 203, 77, 203, 96);
    canvas.drawPath(shirt, Paint()..color = mintAccent);
    canvas.drawPath(shirt, stroke);

    // Arm receiving book
    canvas.drawLine(const Offset(167, 82), const Offset(144, 88), thickArm);
  }

  void _drawBook(Canvas canvas, Paint stroke) {
    final cover = RRect.fromRectAndRadius(
      const Rect.fromLTWH(100, 74, 40, 28),
      const Radius.circular(3),
    );
    canvas.drawRRect(cover, Paint()..color = cardColor);
    canvas.drawRRect(cover, stroke);

    // Spine
    final spine = RRect.fromRectAndRadius(
      const Rect.fromLTWH(103, 76, 6, 24),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(spine, Paint()..color = brandCta);

    // Highlight stripes
    canvas.drawLine(
      const Offset(113, 84),
      const Offset(133, 84),
      Paint()
        ..color = sandAccent
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      const Offset(113, 91),
      const Offset(128, 91),
      Paint()
        ..color = brandAccent
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // Bundled gift tag
    canvas.drawCircle(const Offset(134, 79), 5, Paint()..color = peachAccent);
    final plusPaint = Paint()
      ..color = peachInk
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(132, 79), const Offset(136, 79), plusPaint);
    canvas.drawLine(const Offset(134, 77), const Offset(134, 81), plusPaint);
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius * 0.28, center.dy - radius * 0.28)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx + radius * 0.28, center.dy + radius * 0.28)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius * 0.28, center.dy + radius * 0.28)
      ..lineTo(center.dx - radius, center.dy)
      ..lineTo(center.dx - radius * 0.28, center.dy - radius * 0.28)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _CampusExchangePainter oldDelegate) {
    return oldDelegate.inkColor != inkColor ||
        oldDelegate.cardColor != cardColor ||
        oldDelegate.groundColor != groundColor ||
        oldDelegate.brandCta != brandCta ||
        oldDelegate.brandAccent != brandAccent ||
        oldDelegate.mintSurface != mintSurface ||
        oldDelegate.mintAccent != mintAccent ||
        oldDelegate.peachSurface != peachSurface ||
        oldDelegate.peachAccent != peachAccent ||
        oldDelegate.peachInk != peachInk ||
        oldDelegate.sandAccent != sandAccent ||
        oldDelegate.hairColor != hairColor;
  }
}
