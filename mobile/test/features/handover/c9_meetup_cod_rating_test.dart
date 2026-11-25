import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/handover/domain/handover_repository.dart';
import 'package:unibook_mobile/features/handover/presentation/cod_reject_return_page.dart';
import 'package:unibook_mobile/features/handover/presentation/handover_providers.dart';
import 'package:unibook_mobile/features/handover/presentation/rate_transaction_page.dart';
import 'package:unibook_mobile/features/handover/presentation/widgets/campus_meetup_picker_sheet.dart';
import 'package:unibook_mobile/features/handover/presentation/widgets/cod_shipping_setup_sheet.dart';
import 'package:unibook_mobile/features/handover/presentation/widgets/cod_tracking_chat_card.dart';
import 'package:unibook_mobile/features/handover/presentation/widgets/handover_friction_confirm_modal.dart';
import 'package:unibook_mobile/features/handover/presentation/widgets/meetup_exception_sheet.dart';
import 'package:unibook_mobile/features/handover/presentation/widgets/meetup_handover_chat_card.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/safe_chat_providers.dart';

class _PresetMockEnvNotifier extends MockEnvironmentNotifier {
  _PresetMockEnvNotifier(this._initial);

  final MockEnvironmentConfig _initial;

  @override
  MockEnvironmentConfig build() => _initial;
}

class _PresetSafeChatQaNotifier extends SafeChatQaFlagsNotifier {
  _PresetSafeChatQaNotifier(this._initial);

  final SafeChatQaFlags _initial;

  @override
  SafeChatQaFlags build() => _initial;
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

const List<CampusSafePoint> _sampleSafePoints = <CampusSafePoint>[
  CampusSafePoint(
    id: 'sp-1',
    campusId: 'cs1',
    name: 'Thư viện Trung tâm • Cơ sở 1',
    distanceLabel: 'Cách 250m',
    safetyNote: 'Sảnh tự học có camera bảo vệ',
    hasCameraBadge: true,
  ),
  CampusSafePoint(
    id: 'sp-2',
    campusId: 'cs1',
    name: 'Căng-tin Khu B • Dĩ An',
    distanceLabel: 'Cách 680m',
    safetyNote: 'Khuôn viên KTX Khu B (bán kính 2km)',
  ),
];

const MeetupCardData _sampleConfirmedMeetup = MeetupCardData(
  meetupId: 'mu-1',
  threadId: 'th-co2003-01',
  listingId: 'bk-co2003-01',
  courseCode: 'CO2003',
  title: 'Giáo trình CTDL & Giải thuật',
  priceLabel: '45.000đ tiền mặt khi kiểm tra sách',
  safePointId: 'sp-1',
  safePointName: 'Thư viện Trung tâm • Cơ sở 1',
  scheduledAtLabel: 'Ngày mai, 14:00 (Thứ Tư)',
  status: MeetupStatus.confirmed,
  isSellerView: false,
  waitedMinutes: 10,
);

const MeetupCardData _sampleSellerProposedMeetup = MeetupCardData(
  meetupId: 'mu-2',
  threadId: 'th-co2003-01',
  listingId: 'bk-co2003-01',
  courseCode: 'CO2003',
  title: 'Giáo trình CTDL & Giải thuật',
  priceLabel: '45.000đ tiền mặt khi kiểm tra sách',
  safePointId: 'sp-1',
  safePointName: 'Thư viện Trung tâm • Cơ sở 1',
  scheduledAtLabel: 'Ngày mai, 14:00 (Thứ Tư)',
  status: MeetupStatus.proposed,
  isSellerView: true,
  waitedMinutes: 25,
);

const CodOrderCardData _sampleCodOrder = CodOrderCardData(
  orderId: 'cod-1',
  threadId: 'th-co2003-01',
  listingId: 'bk-co2003-01',
  trackingCode: 'UB-COD-84920',
  courseCode: 'CO2003',
  title: 'CTDL & Giải thuật (CO2003)',
  priceVnd: 45000,
  shippingFeeVnd: 15000,
  dormAddress: 'Ký túc xá Khu B ĐHQG',
  carrierName: 'Viettel Post / GHTK',
  status: CodStatus.awaitingDropoff,
  timeline: <CodTimelineStep>[
    CodTimelineStep(title: 'Đã gửi bưu cục', isCompleted: true, isActive: false),
    CodTimelineStep(title: 'Đang tới KTX', isCompleted: false, isActive: true),
    CodTimelineStep(title: 'Đồng kiểm 0đ', isCompleted: false, isActive: false),
  ],
);

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Cụm 9: Light/Dark & 390x844 / 360x780 overflow matrix (9 screens)', () {
    const viewports = <Size>[Size(390, 844), Size(360, 780)];

    for (final size in viewports) {
      for (final isDark in <bool>[false, true]) {
        final modeLabel = isDark ? 'Dark' : 'Light';
        final vpLabel = '${size.width.toInt()}x${size.height.toInt()}';

        testWidgets(
          '06-04, 06-05, 06-11, 06-14 Meetup widgets render 0 overflow ($modeLabel $vpLabel)',
          (WidgetTester tester) async {
            await tester.binding.setSurfaceSize(size);
            addTearDown(() => tester.binding.setSurfaceSize(null));

            // 06-04
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: Scaffold(
                  body: CampusMeetupPickerSheet(
                    safePoints: _sampleSafePoints,
                    onConfirmMeetup: (_, _) async {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 06-05 + 06-11
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: <Widget>[
                        MeetupHandoverChatCard(
                          meetup: _sampleConfirmedMeetup,
                          onSellerAccept: () {},
                          onReschedule: () {},
                          onCancelRollbackActive: () {},
                          onManageException: () {},
                          onConfirmHandover: () {},
                          onRateCounterparty: () {},
                        ),
                        const SizedBox(height: 12),
                        MeetupHandoverChatCard(
                          meetup: _sampleSellerProposedMeetup,
                          onSellerAccept: () {},
                          onReschedule: () {},
                          onCancelRollbackActive: () {},
                          onManageException: () {},
                          onConfirmHandover: () {},
                          onRateCounterparty: () {},
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 06-14 (both locked <20m and unlocked >=20m)
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: Scaffold(
                  body: MeetupExceptionSheet(
                    meetup: _sampleSellerProposedMeetup,
                    onPingDelay10m: () {},
                    onReschedule: () {},
                    onCancelRollbackActive: () {},
                    onReportNoShow: () {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          '06-09, 06-10, 06-15, 06-16, 07-03 COD, Friction & Rating render 0 overflow ($modeLabel $vpLabel)',
          (WidgetTester tester) async {
            await tester.binding.setSurfaceSize(size);
            addTearDown(() => tester.binding.setSurfaceSize(null));

            // 06-09
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: Scaffold(
                  body: CodShippingSetupSheet(
                    courseCode: 'CO2003',
                    priceVnd: 45000,
                    onCreateCod: ({required dormAddress, required carrierName}) async => true,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 06-10
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: CodTrackingChatCard(
                      order: _sampleCodOrder,
                      onConfirmInspectionPass: () {},
                      onRejectInspectionReturn0d: () {},
                      onCancelBeforePickupFree: () {},
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 06-15
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: CodRejectReturnPage(
                  orderId: 'cod-1',
                  trackingCode: 'UB-COD-84920',
                  totalCodVnd: 60000,
                  onPickEvidencePhoto: () async => null,
                  onSubmitReject: ({required reason, required evidencePhotos, note}) async =>
                      (feeChargedVnd: 0, ticketId: 'MOD-1'),
                  onBack: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 06-16
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: Scaffold(
                  body: HandoverFrictionConfirmModal(
                    courseCode: 'CO2003',
                    title: 'CTDL & Giải thuật',
                    conditionLabel: '92% • Highlight: Tr. 42–48',
                    paymentLabel: '45.000đ tiền mặt',
                    onConfirmComplete: () async => true,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 07-03
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: RateTransactionPage(
                  transactionId: 'tx-1',
                  targetUserId: 'usr-nam-01',
                  targetUserName: 'Trần Hoàng Nam',
                  courseCode: 'CO2003',
                  bookTitle: 'Giáo trình CTDL & Giải thuật',
                  priceLabel: '45.000đ',
                  onSubmitReview: (_) async => const SubmittedReviewResult(
                    reviewId: 'rev-1',
                    createdAtLabel: 'Vừa xong',
                  ),
                  onDoneBack: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('Cụm 9 E2E Flows (Meetup + No-show + Friction + Rating + COD 0đ)', () {
    testWidgets(
      '06-04 -> 06-11 Seller Accept -> 06-14 No-show gate <20m -> 06-16 Friction 3 checks -> 07-03 5★',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final container = ProviderContainer(
          overrides: [
            mockEnvProvider.overrideWith(
              () => _PresetMockEnvNotifier(
                const MockEnvironmentConfig(simulatedLatency: Duration.zero),
              ),
            ),
            safeChatQaFlagsProvider.overrideWith(
              () => _PresetSafeChatQaNotifier(
                const SafeChatQaFlags(enableAutoReplyBot: false),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const UniBookApp(initialLocation: '/chats/th-mt2013-02'),
          ),
        );
        await tester.pumpAndSettle();

        // 06-04 Meetup Picker
        final meetupChip = find.byKey(const ValueKey<String>('chat_quick_meetup_chip'));
        await tester.ensureVisible(meetupChip);
        await tester.tap(meetupChip);
        await tester.pumpAndSettle();

        final sheetScroll = find
            .descendant(
              of: find.byKey(const ValueKey<String>('meetup_picker_sheet_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
        final confirmMeetupBtn = find.byKey(
          const ValueKey<String>('meetup_picker_confirm_button'),
        );
        await tester.scrollUntilVisible(confirmMeetupBtn, 200, scrollable: sheetScroll);
        await tester.tap(confirmMeetupBtn);
        await tester.pumpAndSettle();

        // Card is embedded in chat_messages_scroll
        expect(find.byType(MeetupHandoverChatCard), findsOneWidget);

        // Seller approves -> confirmed state
        container.read(handoverQaFlagsProvider.notifier).setSimulateSellerView(true);
        await tester.pumpAndSettle();
        final acceptBtn = find.text('Chấp nhận lịch hẹn');
        expect(acceptBtn, findsOneWidget);
        await tester.tap(acceptBtn);
        await tester.pumpAndSettle();
        expect(find.text('ĐÃ XÁC NHẬN'), findsOneWidget);

        // Open 06-14 Exception Sheet -> No-show locked at < 20 min, test 10m ping
        await tester.tap(find.text('Quản lý / Báo sự cố (06-14)'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Đang khóa: Cần chờ đủ 20 phút'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<String>('meetup_exc_ping_delay_button')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Đã gửi báo tới trễ ~10 phút'), findsAtLeastNWidgets(1));

        // Clear snackbar before tapping Friction Confirm
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Open 06-16 Friction Confirm -> button locked until all 3 checkboxes ticked
        await tester.tap(find.text('Xác nhận đã nhận sách & Đánh giá'));
        await tester.pumpAndSettle();

        final frictionSubmit = find.byKey(
          const ValueKey<String>('friction_confirm_submit_button'),
        );
        expect(
          tester.widget<UniBookButton>(frictionSubmit).onPressed,
          isNull,
        );

        final frictionScroll = find
            .descendant(
              of: find.byKey(const ValueKey<String>('friction_confirm_sheet_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
        for (var i = 0; i < 3; i++) {
          final cb = find.byKey(ValueKey<String>('friction_checkbox_$i'));
          await tester.scrollUntilVisible(cb, 120, scrollable: frictionScroll);
          await tester.tap(cb);
          await tester.pumpAndSettle();
        }

        expect(
          tester.widget<UniBookButton>(frictionSubmit).onPressed,
          isNotNull,
        );
        await tester.scrollUntilVisible(frictionSubmit, 120, scrollable: frictionScroll);
        await tester.tap(frictionSubmit);
        await tester.pumpAndSettle();

        // Navigated to 07-03 Rate Transaction
        expect(find.byType(RateTransactionPage), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey<String>('rate_submit_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('rate_success_card')), findsOneWidget);
      },
    );

    testWidgets(
      '06-09 COD 0đ setup -> 06-10 tracking -> 06-15 reject shake without photo -> attach & return 0đ',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(simulatedLatency: Duration.zero),
                ),
              ),
              safeChatQaFlagsProvider.overrideWith(
                () => _PresetSafeChatQaNotifier(
                  const SafeChatQaFlags(enableAutoReplyBot: false),
                ),
              ),
            ],
            child: const UniBookApp(initialLocation: '/chats/th-mt2013-02'),
          ),
        );
        await tester.pumpAndSettle();

        // Open 06-09 COD Shipping Setup Sheet
        final codChip = find.byKey(const ValueKey<String>('chat_quick_cod_chip'));
        await tester.ensureVisible(codChip);
        await tester.tap(codChip);
        await tester.pumpAndSettle();

        final inspectSwitch = tester.widget<Switch>(
          find.byKey(const ValueKey<String>('cod_mandatory_inspect_switch')),
        );
        expect(inspectSwitch.value, isTrue);
        expect(inspectSwitch.onChanged, isNull);

        final codSheetScroll = find
            .descendant(
              of: find.byKey(const ValueKey<String>('cod_setup_sheet_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
        final submitCodBtn = find.byKey(const ValueKey<String>('cod_setup_submit_button'));
        await tester.scrollUntilVisible(submitCodBtn, 200, scrollable: codSheetScroll);
        await tester.tap(submitCodBtn);
        await tester.pumpAndSettle();

        // 06-10 Tracking card with UB-COD-84920 appears
        expect(find.byType(CodTrackingChatCard), findsOneWidget);
        expect(find.text('Mã vận đơn: UB-COD-84920'), findsOneWidget);

        // Wait out creation snackbar
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Tap 06-15 Reject & Return 0đ
        final rejectBtn = find.text('Từ chối nhận & Hoàn trả 0đ (06-15)');
        await tester.ensureVisible(rejectBtn);
        await tester.tap(rejectBtn);
        await tester.pumpAndSettle();
        expect(find.byType(CodRejectReturnPage), findsOneWidget);

        // Submitting without photo triggers validation error & shake
        await tester.tap(find.byKey(const ValueKey<String>('cod_reject_submit_button')));
        await tester.pumpAndSettle();

        final rejectScroll = find
            .descendant(
              of: find.byKey(const ValueKey<String>('cod_reject_form_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
        final photoErrFinder = find.textContaining('Vui lòng chụp ít nhất 1 ảnh đối chiếu');
        await tester.scrollUntilVisible(photoErrFinder, 200, scrollable: rejectScroll);
        expect(photoErrFinder, findsOneWidget);

        // Attach 1 evidence photo and submit
        final addPhotoBtn = find.byKey(const ValueKey<String>('cod_reject_add_photo_button'));
        await tester.scrollUntilVisible(addPhotoBtn, 200, scrollable: rejectScroll);
        await tester.tap(addPhotoBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('cod_reject_submit_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('cod_reject_success_card')), findsOneWidget);
        expect(find.text('Đã hoàn hàng miễn phí 0đ'), findsOneWidget);
      },
    );
  });
}
