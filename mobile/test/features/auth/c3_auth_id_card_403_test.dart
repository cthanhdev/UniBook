import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/auth/domain/auth_repository.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_email_mssv_page.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_providers.dart';
import 'package:unibook_mobile/features/auth/presentation/id_card_pending_page.dart';
import 'package:unibook_mobile/features/auth/presentation/id_card_rejected_page.dart';
import 'package:unibook_mobile/features/auth/presentation/id_card_upload_page.dart';
import 'package:unibook_mobile/features/auth/presentation/verified_select_courses_page.dart';
import 'package:unibook_mobile/features/auth/presentation/widgets/unverified_action_gate_sheet.dart';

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
  return ProviderScope(
    child: UniBookMotionPolicy(
      reduceMotionOverride: false,
      enableGlassBlur: true,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: UniBookTheme.light(),
        darkTheme: UniBookTheme.dark(),
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
        home: child,
      ),
    ),
  );
}

final PickedIdCardPhoto _samplePhoto = PickedIdCardPhoto(
  id: 'photo-sample-1',
  fileName: 'the-sv-sample.webp',
  sizeKb: 420,
  capturedAt: DateTime(2026, 11, 24, 10, 15),
  autoMaskApplied: true,
);

final IdCardSubmission _samplePendingSubmission = IdCardSubmission(
  submissionId: 'sub-mock-1',
  universityId: 'hcmut',
  universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
  fullName: 'Nguyễn Minh Anh',
  mssv: '2210482',
  status: IdCardReviewStatus.pending24h,
  submittedAt: DateTime(2026, 11, 24, 10, 15),
  expectedReviewBy: DateTime(2026, 11, 25, 10, 15),
  estimatedRemainingText: '~04:15',
  maskedPreviewLabel: 'Đã che vùng số CMND/CCCD & ngày sinh (SEC-01)',
);

final IdCardSubmission _sampleRejectedSubmission = IdCardSubmission(
  submissionId: 'sub-mock-2',
  universityId: 'hcmut',
  universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
  fullName: 'Nguyễn Minh Anh',
  mssv: '2210482',
  status: IdCardReviewStatus.rejected,
  submittedAt: DateTime(2026, 11, 24, 10, 15),
  expectedReviewBy: DateTime(2026, 11, 25, 10, 15),
  estimatedRemainingText: 'Cần chụp lại',
  maskedPreviewLabel: 'Đã che vùng số CMND/CCCD & ngày sinh (SEC-01)',
  rejectionReason: 'Ảnh thẻ bị lóa sáng che mất dãy số MSSV 2210482',
  rejectionTips: const <String>[
    'Tắt đèn flash và chụp dưới ánh sáng tự nhiên tránh bóng lóa.',
    'Đặt thẻ phẳng trong khung hình, rõ họ tên & MSSV 2210482.',
    'Có thể che nhẹ số CCCD (nếu có) để bảo vệ riêng tư.',
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> setViewport(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('Cụm 3 Standalone UI Matrix (Light/Dark, 390x844 & 360x780)', () {
    final configs = <({String themeName, bool isDark, Size viewport})>[
      (themeName: 'Light', isDark: false, viewport: const Size(390, 844)),
      (themeName: 'Light', isDark: false, viewport: const Size(360, 780)),
      (themeName: 'Dark', isDark: true, viewport: const Size(390, 844)),
      (themeName: 'Dark', isDark: true, viewport: const Size(360, 780)),
    ];

    for (final cfg in configs) {
      testWidgets(
        'renders 02-06, 02-10, 02-11 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          // 02-06 empty + picked/timeout states.
          for (final picked in <PickedIdCardPhoto?>[null, _samplePhoto]) {
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: cfg.isDark,
                child: IdCardUploadPage(
                  universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
                  fullName: 'Nguyễn Minh Anh',
                  mssv: '2210482',
                  pickedPhoto: picked,
                  isUploadTimeout15s: picked != null,
                  offlineMessage: picked != null
                      ? 'Quá thời gian tải ảnh 15 giây. Ảnh vẫn được giữ nguyên.'
                      : null,
                  onBack: () {},
                  onPickPhoto: () {},
                  onClearPhoto: () {},
                  onTogglePrivacyMask: () {},
                  onFullNameChanged: (_) {},
                  onMssvChanged: (_) {},
                  onSubmit: () {},
                  onSwitchToEduEmail: () {},
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 120));
            expect(tester.takeException(), isNull);
          }

          // 02-10 Pending 24h SLA.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: IdCardPendingPage(
                submission: _samplePendingSubmission,
                showMockReviewControls: true,
                onBack: () {},
                onEnterReadOnlyPreview: () {},
                onCancelAndUseEduEmail: () {},
                onMockApprove: () {},
                onMockRejectGlare: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 120));
          expect(tester.takeException(), isNull);

          // 02-11 Rejected Glare.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: IdCardRejectedPage(
                submission: _sampleRejectedSubmission,
                onBack: () {},
                onRetakePhoto: () {},
                onSwitchToEduEmail: () {},
                onContactSupport: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 120));
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'UnverifiedActionGateSheet (02-13) renders both unverified & pending24h variants cleanly',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(360, 780));

        await tester.pumpWidget(
          _wrapStandalone(
            isDark: false,
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: UniBookButton(
                    label: 'Open Gate 403',
                    onPressed: () {
                      UnverifiedActionGateSheet.show(
                        context,
                        capabilities: StudentCapabilities(
                          isVerified: false,
                          idCardStatus: IdCardReviewStatus.pending24h,
                          pendingSubmission: _samplePendingSubmission,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Gate 403'));
        await tester.pumpAndSettle();
        expect(find.text('Cần xác minh Sinh viên'), findsOneWidget);
        expect(find.textContaining('Đang duyệt Thẻ SV • Còn ~04:15'), findsOneWidget);
        expect(find.text('Xác minh tức thì bằng Email .edu.vn'), findsOneWidget);
        expect(
          find.text('Lưu bản nháp tin đăng trước (Draft Mode)'),
          findsOneWidget,
        );
        expect(
          find.text('Xem tiến trình duyệt thẻ sinh viên (24h)'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Cụm 3 Anti-Stuck, Rollback & Mock Flow Integration (M-AUTH-06..08)', () {
    testWidgets(
      '02-06 pick + mask SEC-01 -> 02-10 Pending -> /home -> 02-13 Gate 403 Draft Mode',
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
              child: const UniBookApp(initialLocation: AppRoutes.authIdCard),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(IdCardUploadPage), findsOneWidget);

        // Pick front ID card photo + enter valid MSSV.
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_pick_photo_dropzone')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('id_card_preview_card')),
          findsOneWidget,
        );
        expect(find.textContaining('SEC-01'), findsWidgets);

        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('id_card_mssv_field')),
            matching: find.byType(TextField),
          ),
          '2210482',
        );
        await tester.pump();

        // Submit -> 02-10 Pending 24h SLA.
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_submit_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(IdCardPendingPage), findsOneWidget);
        expect(find.text('Đang xét duyệt Thẻ sinh viên (24h)'), findsOneWidget);

        // Enter Read-Only Home (/home).
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_pending_explore_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Đang duyệt Thẻ SV (24h)'), findsOneWidget);

        // Trigger Gate 403 (02-13) from /home.
        await tester.tap(
          find.byKey(const ValueKey<String>('home_test_gate_403_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(UnverifiedActionGateSheet), findsOneWidget);
        expect(find.textContaining('Đang duyệt Thẻ SV • Còn ~04:15'), findsOneWidget);

        // Save draft first (Draft Mode).
        await tester.tap(
          find.byKey(const ValueKey<String>('gate_403_save_draft_button')),
        );
        await tester.pumpAndSettle();
        expect(
          container.read(authFlowControllerProvider).gate403DraftSavedCount,
          1,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Timeout15s on 02-06 preserves picked photo & MSSV (RB-07), then retry succeeds',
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
              child: const UniBookApp(initialLocation: AppRoutes.authIdCard),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_pick_photo_dropzone')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('id_card_mssv_field')),
            matching: find.byType(TextField),
          ),
          '2210482',
        );

        container.read(mockEnvProvider.notifier).setSimulateUploadTimeout15s(true);
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_submit_button')),
        );
        await tester.pumpAndSettle();

        // Still on 02-06 with timeout alert and preserved photo.
        expect(find.byType(IdCardUploadPage), findsOneWidget);
        expect(find.text('Quá thời gian tải ảnh (15 giây)'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('id_card_preview_card')),
          findsOneWidget,
        );

        // Disable timeout -> Retry -> succeeds to 02-10.
        container.read(mockEnvProvider.notifier).setSimulateUploadTimeout15s(false);
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_submit_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(IdCardPendingPage), findsOneWidget);
      },
    );

    testWidgets(
      '02-10 Mock Reject -> 02-11 preserves draft & retakes to 02-06; 02-10 Cancel & Approve paths',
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
            child: const UniBookApp(initialLocation: AppRoutes.authIdCard),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_pick_photo_dropzone')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('id_card_mssv_field')),
            matching: find.byType(TextField),
          ),
          '2210482',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_submit_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(IdCardPendingPage), findsOneWidget);

        // Mock reject -> 02-11.
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('id_card_mock_reject_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_mock_reject_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(IdCardRejectedPage), findsOneWidget);
        expect(find.text('Mẹo chụp rõ nét'), findsOneWidget);

        // Retake returns to 02-06 preserving MSSV 2210482.
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_rejected_retake_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(IdCardUploadPage), findsOneWidget);
        expect(find.text('2210482'), findsWidgets);

        // Pick & submit again, then cancel pending (M-AUTH-07) -> /auth/verify.
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_pick_photo_dropzone')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_submit_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(IdCardPendingPage), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_pending_cancel_edu_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AuthEmailMssvPage), findsOneWidget);
      },
    );

    testWidgets(
      '02-10 Mock Approve routes directly to 02-04 VerifiedSelectCoursesPage',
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
            child: const UniBookApp(initialLocation: AppRoutes.authIdCard),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_pick_photo_dropzone')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('id_card_mssv_field')),
            matching: find.byType(TextField),
          ),
          '2210482',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_submit_button')),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('id_card_mock_approve_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('id_card_mock_approve_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VerifiedSelectCoursesPage), findsOneWidget);
      },
    );
  });
}
