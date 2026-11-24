import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/auth/domain/auth_repository.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_email_mssv_page.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_providers.dart';
import 'package:unibook_mobile/features/auth/presentation/otp_verification_page.dart';
import 'package:unibook_mobile/features/auth/presentation/verified_select_courses_page.dart';
import 'package:unibook_mobile/features/auth/presentation/widgets/reauth_lockout_sheet.dart';

class _PresetMockEnvNotifier extends MockEnvironmentNotifier {
  _PresetMockEnvNotifier(this._initial);

  final MockEnvironmentConfig _initial;

  @override
  MockEnvironmentConfig build() => _initial;
}

Widget _wrapStandalone({
  required Widget child,
  required bool isDark,
}) {
  return MaterialApp(
    theme: isDark ? UniBookTheme.dark() : UniBookTheme.light(),
    builder: (context, appChild) {
      return UniBookMotionPolicy(
        child: appChild ?? const SizedBox.shrink(),
      );
    },
    home: child,
  );
}

const List<UniversityOption> _sampleUniversities = <UniversityOption>[
  UniversityOption(
    id: 'hcmut',
    name: 'ĐH Bách Khoa - ĐHQG TP.HCM',
    shortCode: 'HCMUT',
    allowedEmailDomain: 'hcmut.edu.vn',
  ),
];

const List<CourseOption> _sampleCourses = <CourseOption>[
  CourseOption(
    code: 'CO2003',
    name: 'Cấu trúc dữ liệu & Giải thuật',
    credits: 4,
    semesterLabel: 'Kỳ 2 (2026–2027)',
    matchedListingsCount: 12,
  ),
  CourseOption(
    code: 'MT1005',
    name: 'Giải tích 2',
    credits: 4,
    semesterLabel: 'Kỳ 2 (2026–2027)',
    matchedListingsCount: 9,
  ),
];

const AuthVerifiedStudent _sampleStudent = AuthVerifiedStudent(
  studentId: 'sv-1',
  fullName: 'Nguyễn Minh Anh',
  cohort: 'K22',
  universityId: 'hcmut',
  universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
  email: 'anh.nguyen2210482@hcmut.edu.vn',
  mssv: '2210482',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> setViewport(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  final matrix = <({String themeName, bool isDark, Size viewport})>[
    (themeName: 'Light', isDark: false, viewport: const Size(390, 844)),
    (themeName: 'Light', isDark: false, viewport: const Size(360, 780)),
    (themeName: 'Dark', isDark: true, viewport: const Size(390, 844)),
    (themeName: 'Dark', isDark: true, viewport: const Size(360, 780)),
  ];

  group('Cụm 2 Standalone UI Matrix (Light/Dark, 390x844 & 360x780)', () {
    for (final cfg in matrix) {
      testWidgets(
        'renders 02-02, 02-05, 02-07, 02-08 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          for (final mode in AuthFormMode.values) {
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: cfg.isDark,
                child: AuthEmailMssvPage(
                  mode: mode,
                  universities: _sampleUniversities,
                  selectedUniversityId: 'hcmut',
                  email: 'minhanh@gmail.com',
                  mssv: '2210482',
                  emailError: 'Vui lòng dùng email đuôi .edu.vn.',
                  draftSavedAt: DateTime(2026, 11, 24, 10, 15),
                  isOffline: mode == AuthFormMode.register,
                  onBack: () {},
                  onUniversityChanged: (_) {},
                  onEmailChanged: (_) {},
                  onMssvChanged: (_) {},
                  onEmailBlur: () {},
                  onMssvBlur: () {},
                  onClearEmail: () {},
                  onSwitchMode: (_) {},
                  onSwitchToIdCard: () {},
                  onSubmit: () {},
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 120));
            expect(tester.takeException(), isNull);
          }
        },
      );

      testWidgets(
        'renders 02-03, 02-09, 02-04 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: OtpVerificationPage(
                email: 'anh.nguyen@hcmut.edu.vn',
                otpCode: '12345',
                resendRemainingSeconds: 95,
                otpError: 'Mã OTP không chính xác hoặc đã hết hạn sau 5 phút.',
                onBackSwitchEmail: () {},
                onOtpChanged: (_) {},
                onVerify: () {},
                onResendOtp: () {},
                onOpenLockoutSheet: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 120));
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: VerifiedSelectCoursesPage(
                student: _sampleStudent,
                courses: _sampleCourses,
                selectedCourseCodes: const <String>['CO2003'],
                onToggleCourse: (_) {},
                onComplete: () {},
                onDefer: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'ReauthLockoutSheet (02-12) renders both 401 Re-Auth and 15:00 Lockout cleanly',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          _wrapStandalone(
            isDark: false,
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: UniBookButton(
                    label: 'Open 401',
                    onPressed: () {
                      ReauthLockoutSheet.show(
                        context,
                        email: 'anh@hcmut.edu.vn',
                        draftSummary: 'anh@hcmut.edu.vn • 2210482',
                        draftTimeLabel: '10:20',
                        lockoutSeconds: 0,
                        onSwitchToIdCard: () {},
                        onContactSupport: () {},
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open 401'));
        await tester.pumpAndSettle();
        expect(find.text('Phiên đã hết hạn'), findsOneWidget);
        expect(find.text('Xác thực lại & Tiếp tục'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.bySemanticsLabel('Đóng'));
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          _wrapStandalone(
            isDark: true,
            child: SingleChildScrollView(
              child: ReauthLockoutSheet(
                email: 'anh@hcmut.edu.vn',
                draftSummary: 'anh@hcmut.edu.vn • 2210482',
                draftTimeLabel: '10:20',
                lockoutSeconds: 900,
                onSwitchToIdCard: () {},
                onContactSupport: () {},
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('15:00'), findsOneWidget);
        expect(find.text('Xác minh bằng ảnh Thẻ sinh viên'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Cụm 2 Anti-Stuck, Rollback & Mock Flow Integration (M-AUTH-01..05)', () {
    testWidgets(
      'Happy path: 02-02 -> 02-03 OTP (123456) -> 02-04 Select Courses -> /home Verified',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(simulatedLatency: Duration.zero),
                ),
              ),
            ],
            child: const UniBookApp(initialLocation: AppRoutes.authVerify),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Xác minh tài khoản sinh viên'), findsOneWidget);

        // Enter valid .edu.vn email & MSSV.
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('auth_email_field')),
            matching: find.byType(TextField),
          ),
          'anh.nguyen2210482@hcmut.edu.vn',
        );
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('auth_mssv_field')),
            matching: find.byType(TextField),
          ),
          '2210482',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('auth_submit_otp_button')),
        );
        await tester.pumpAndSettle();

        // Arrives at 02-03 OTP Verification.
        expect(find.text('Nhập mã xác minh OTP'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey<String>('otp_pin_hidden_field')),
          '123456',
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey<String>('otp_verify_submit_button')),
        );
        await tester.pumpAndSettle();

        // Arrives at 02-04 Verified + Select Courses.
        expect(find.text('Đã xác minh SV'), findsOneWidget);
        expect(find.text('Chọn môn học Kỳ 2 (2026–2027)'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('verified_complete_courses_button')),
        );
        await tester.pumpAndSettle();

        // Arrives at /home Verified Student.
        expect(find.text('UniBook Campus Home (Verified)'), findsOneWidget);
      },
    );

    testWidgets(
      'FLOW-05 & RB-08: Going back from 02-03 preserves form and invalidates old OTP',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(simulatedLatency: Duration.zero),
                ),
              ),
            ],
            child: Consumer(
              builder: (context, ref, child) {
                container = ProviderScope.containerOf(context);
                return child!;
              },
              child: const UniBookApp(initialLocation: AppRoutes.authVerify),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('auth_email_field')),
            matching: find.byType(TextField),
          ),
          'sv.k22@hcmut.edu.vn',
        );
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('auth_mssv_field')),
            matching: find.byType(TextField),
          ),
          '2210999',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('auth_submit_otp_button')),
        );
        await tester.pumpAndSettle();

        final challengeId =
            container.read(authFlowControllerProvider).otpChallenge!.otpSessionId;
        final repo = container.read(authRepositoryProvider);
        expect(repo.isOtpSessionActive(challengeId), isTrue);

        // Tap "Đổi Email / MSSV" -> goes back, preserves inputs, invalidates OTP.
        await tester.tap(
          find.byKey(const ValueKey<String>('otp_switch_email_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Xác minh tài khoản sinh viên'), findsOneWidget);
        expect(find.text('sv.k22@hcmut.edu.vn'), findsOneWidget);
        expect(find.text('2210999'), findsOneWidget);
        expect(repo.isOtpSessionActive(challengeId), isFalse);
      },
    );

    testWidgets(
      'FORM-02 (02-05), ST-08 Offline Draft (02-07), and SEC-03 Lockout 15:00 (02-12)',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(simulatedLatency: Duration.zero),
                ),
              ),
            ],
            child: Consumer(
              builder: (context, ref, child) {
                container = ProviderScope.containerOf(context);
                return child!;
              },
              child: const UniBookApp(initialLocation: AppRoutes.authVerify),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 02-05: Non-.edu.vn email triggers inline validation error.
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('auth_email_field')),
            matching: find.byType(TextField),
          ),
          'minhanh@gmail.com',
        );
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('auth_mssv_field')),
            matching: find.byType(TextField),
          ),
          '2210482',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('auth_submit_otp_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Không hợp lệ'), findsOneWidget);

        // Fix email, then simulate offline (02-07).
        await tester.tap(
          find.byKey(const ValueKey<String>('auth_clear_email_button')),
        );
        await tester.pump();
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('auth_email_field')),
            matching: find.byType(TextField),
          ),
          'minhanh@hcmut.edu.vn',
        );
        container.read(mockEnvProvider.notifier).setSimulateOffline(true);
        await tester.tap(
          find.byKey(const ValueKey<String>('auth_submit_otp_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Đang ngoại tuyến — Đã lưu bản nháp an toàn'),
          findsOneWidget,
        );

        // Recover network and retry -> reaches 02-03.
        container.read(mockEnvProvider.notifier).setSimulateOffline(false);
        await tester.tap(find.text('Thử lại'));
        await tester.pumpAndSettle();
        expect(find.text('Nhập mã xác minh OTP'), findsOneWidget);

        // Enter wrong OTP 5 times -> triggers 15:00 Lockout sheet (02-12).
        for (var i = 0; i < 5; i++) {
          await tester.enterText(
            find.byKey(const ValueKey<String>('otp_pin_hidden_field')),
            '999999',
          );
          await tester.pump();
          if (i == 0) {
            await tester.tap(
              find.byKey(const ValueKey<String>('otp_verify_submit_button')),
            );
          } else {
            await tester.tap(
              find.byKey(const ValueKey<String>('otp_retry_verify_button')),
            );
          }
          await tester.pumpAndSettle();
        }

        expect(find.text('Tạm khóa xác thực OTP'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('lockout_switch_id_card_button')),
          findsOneWidget,
        );

        // Escape to ID Card screen 02-06 (Zero Dead-End).
        await tester.tap(
          find.byKey(const ValueKey<String>('lockout_switch_id_card_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tải lên ảnh Thẻ sinh viên'), findsOneWidget);
      },
    );

    testWidgets(
      'FLOW-11 (02-12): 401 session expiry opens in-place ReauthLockoutSheet preserving draft',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(simulatedLatency: Duration.zero),
                ),
              ),
            ],
            child: Consumer(
              builder: (context, ref, child) {
                container = ProviderScope.containerOf(context);
                return child!;
              },
              child: const UniBookApp(initialLocation: AppRoutes.authVerify),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('auth_email_field')),
            matching: find.byType(TextField),
          ),
          'anh.nguyen@hcmut.edu.vn',
        );
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('auth_mssv_field')),
            matching: find.byType(TextField),
          ),
          '2210482',
        );

        container.read(mockEnvProvider.notifier).setSimulate401Expired(true);
        await tester.tap(
          find.byKey(const ValueKey<String>('auth_submit_otp_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Phiên đã hết hạn'), findsOneWidget);
        expect(find.text('anh.nguyen@hcmut.edu.vn'), findsOneWidget);
        expect(find.text('2210482'), findsOneWidget);

        // Re-authenticate in place with valid mock OTP 123456.
        container.read(mockEnvProvider.notifier).setSimulate401Expired(false);
        await tester.enterText(
          find.descendant(
            of: find.byType(ReauthLockoutSheet),
            matching: find.byKey(const ValueKey<String>('otp_pin_hidden_field')),
          ),
          '123456',
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('reauth_confirm_button')),
        );
        await tester.pumpAndSettle();

        // Sheet closes and form draft remains intact.
        expect(find.text('Phiên đã hết hạn'), findsNothing);
        expect(find.text('anh.nguyen@hcmut.edu.vn'), findsOneWidget);
      },
    );
  });
}
