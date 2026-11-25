import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/auth/data/mock_auth_repository.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_providers.dart';
import 'package:unibook_mobile/features/auth/presentation/widgets/unverified_action_gate_sheet.dart';
import 'package:unibook_mobile/features/book_detail/presentation/book_detail_page.dart';
import 'package:unibook_mobile/features/discovery/domain/discovery_repository.dart';
import 'package:unibook_mobile/features/listing_wizard/domain/listing_wizard_repository.dart';
import 'package:unibook_mobile/features/listing_wizard/presentation/listing_success_page.dart';
import 'package:unibook_mobile/features/listing_wizard/presentation/listing_wizard_page.dart';
import 'package:unibook_mobile/features/listing_wizard/presentation/listing_wizard_providers.dart';
import 'package:unibook_mobile/features/listing_wizard/presentation/my_drafts_and_sold_page.dart';
import 'package:unibook_mobile/features/splash/data/mock_session_bootstrap_repository.dart';
import 'package:unibook_mobile/features/splash/domain/session_bootstrap_repository.dart';
import 'package:unibook_mobile/features/splash/presentation/splash_providers.dart';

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

const CoursePriceGuide _sampleGuide = CoursePriceGuide(
  courseCode: 'MT1005',
  courseName: 'Giải tích 2',
  minVnd: 30000,
  maxVnd: 50000,
  suggestedVnd: 45000,
  demandCount: 14,
);

const List<PickedListingPhoto> _samplePhotos = <PickedListingPhoto>[
  PickedListingPhoto(
    id: 'photo-1',
    label: 'Ảnh bìa trước',
    isCover: true,
    sizeKb: 210,
  ),
  PickedListingPhoto(
    id: 'photo-2',
    label: 'Trang highlight #2',
    isCover: false,
    sizeKb: 185,
  ),
];

const ListingWizardDraft _sampleSellDraft = ListingWizardDraft(
  draftId: 'draft-test-1',
  mode: ListingExchangeMode.sell,
  courseCode: 'MT1005',
  title: 'Giáo trình Giải tích 2 — NXB ĐHQG',
  priceVnd: 45000,
  conditionPercent: 90,
  conditionNote: 'Bìa phẳng, chỉ sờn nhẹ gáy sách',
  highlightTags: <String>['Chương 2 (Tr. 45–60)', 'Chương 4 (Tr. 112)'],
  freebieDescription: 'Tặng kèm 1 tập đề cương viết tay + 3 đề thi',
  campusSpotIds: <String>['cs1'],
  photos: _samplePhotos,
);

const ListingWizardDraft _sampleSwapDraft = ListingWizardDraft(
  draftId: 'draft-swap-1',
  mode: ListingExchangeMode.swap,
  courseCode: 'CO2003',
  title: 'Cấu trúc dữ liệu & Giải thuật',
  priceVnd: 0,
  swapTargetCourse: 'Xác suất Thống kê (MT2013)',
  swapDeltaVnd: 10000,
  conditionPercent: 95,
  photos: _samplePhotos,
);

const ListingWizardDraft _sampleFreebieDraft = ListingWizardDraft(
  draftId: 'draft-freebie-1',
  mode: ListingExchangeMode.freebie,
  courseCode: 'PH1003',
  title: 'Bài tập Vật lý Đại cương 1',
  priceVnd: 0,
  conditionPercent: 85,
  photos: _samplePhotos,
);

final List<MyListingEntry> _sampleDraftEntries = <MyListingEntry>[
  const MyListingEntry(
    id: 'draft-mt1005-offline',
    courseCode: 'MT1005',
    title: 'Giáo trình Giải tích 2 — NXB ĐHQG',
    paletteName: 'blue',
    mode: ListingExchangeMode.sell,
    priceVnd: 45000,
    conditionPercent: 90,
    lifecycle: MyListingLifecycle.draft,
    statusCaption: 'Lưu ngoại tuyến • Còn thiếu bước 2',
    draftPayload: _sampleSellDraft,
  ),
];

final List<MyListingEntry> _sampleSoldEntries = <MyListingEntry>[
  const MyListingEntry(
    id: 'bk-sold-01',
    courseCode: 'CO2003',
    title: 'Cấu trúc dữ liệu & Giải thuật',
    paletteName: 'blue',
    mode: ListingExchangeMode.sell,
    priceVnd: 45000,
    conditionPercent: 92,
    lifecycle: MyListingLifecycle.sold,
    statusCaption: 'Đã giao cho bạn cùng trường • 2 ngày trước',
    completedCountLabel: 'Xem đánh giá 5.0 ★',
  ),
];

Widget _buildWizardWidget(
  ListingWizardDraft draft, {
  int step = 1,
  Map<String, String> errors = const <String, String>{},
  int errorShakeEpoch = 0,
  bool isUploading = false,
  UploadProgressSnapshot? uploadProgress,
  bool isOfflineFallback = false,
}) {
  return ListingWizardPage(
    step: step,
    draft: draft,
    priceGuide: _sampleGuide,
    validationErrors: errors,
    firstErrorField: errors.isEmpty ? null : errors.keys.first,
    errorShakeEpoch: errorShakeEpoch,
    isUploading: isUploading,
    uploadProgress: uploadProgress,
    isOfflineOrTimeoutFallback: isOfflineFallback,
    fallbackBannerMessage: isOfflineFallback
        ? 'Tải ảnh vượt quá ngưỡng an toàn 15s. Toàn bộ ảnh & thông tin được giữ trong Bản nháp.'
        : null,
    isRunningInBackground: false,
    onClose: () {},
    onBackToStep1: () {},
    onPickPhoto: (_) {},
    onRemovePhoto: (_) {},
    onModeChanged: (_) {},
    onCourseSelected: (_) {},
    onTitleChanged: (_) {},
    onPriceChanged: (_) {},
    onApplySuggestedPrice: () {},
    onSwapTargetChanged: (_) {},
    onSwapDeltaChanged: (_) {},
    onConditionPercentChanged: (_) {},
    onConditionNoteChanged: (_) {},
    onAddHighlightTag: (_) {},
    onRemoveHighlightTag: (_) {},
    onFreebieChanged: (_) {},
    onToggleCampusSpot: (_) {},
    onNextStep: () {},
    onSubmit: () {},
    onCancelUpload: () {},
    onContinueInBackground: () {},
    onRetryUpload: () {},
    onSaveOfflineDraft: () {},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> setViewport(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  group('Cụm 6 Standalone UI Matrix (Light/Dark, 390x844 & 360x780)', () {
    final configs = <({String themeName, bool isDark, Size viewport})>[
      (themeName: 'Light', isDark: false, viewport: const Size(390, 844)),
      (themeName: 'Light', isDark: false, viewport: const Size(360, 780)),
      (themeName: 'Dark', isDark: true, viewport: const Size(390, 844)),
      (themeName: 'Dark', isDark: true, viewport: const Size(360, 780)),
    ];

    for (final cfg in configs) {
      testWidgets(
        'renders 05-01, 05-04, 05-07, 05-02 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          // 05-01 Step 1 Basic Info.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: _buildWizardWidget(_sampleSellDraft, step: 1),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            find.byKey(const ValueKey<String>('wizard_step1_scroll_view')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 05-04 Validation Error + Shake.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: _buildWizardWidget(
                const ListingWizardDraft(draftId: 'draft-err'),
                step: 1,
                errors: const <String, String>{
                  'photos': 'Cần ít nhất 1 ảnh thật (bìa hoặc trang highlight).',
                  'title': 'Vui lòng nhập tên giáo trình rõ ràng.',
                  'priceVnd': 'Nhập giá bán hợp lệ (ví dụ: 45.000đ).',
                },
                errorShakeEpoch: 1,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 280));
          expect(
            find.byKey(
              const ValueKey<String>('listing_validation_summary_banner'),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 05-07 Swap & Freebie Step 1 variants.
          for (final modeDraft in <ListingWizardDraft>[
            _sampleSwapDraft,
            _sampleFreebieDraft,
          ]) {
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: cfg.isDark,
                child: _buildWizardWidget(modeDraft, step: 1),
              ),
            );
            await tester.pump(const Duration(milliseconds: 160));
            expect(tester.takeException(), isNull);
          }

          // 05-02 Step 2 Condition, Highlights & Freebies.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: _buildWizardWidget(_sampleSellDraft, step: 2),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            find.byKey(const ValueKey<String>('wizard_step2_scroll_view')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'renders 05-05, 05-06, 05-03, 05-10 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          // 05-05 Upload Progress.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: _buildWizardWidget(
                _sampleSellDraft,
                step: 2,
                isUploading: true,
                uploadProgress: const UploadProgressSnapshot(
                  percent: 72,
                  completedCount: 1,
                  totalCount: 2,
                  statusLabel: 'Đang tối ưu & tải ảnh trang đánh dấu (2/2) • 72%',
                  uploadedMbLabel: 'Tập tin 1.4 MB / 1.9 MB',
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 160));
          expect(
            find.byKey(const ValueKey<String>('listing_upload_progress_overlay')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 05-06 Timeout 15s / Offline Fallback Draft.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: _buildWizardWidget(
                _sampleSellDraft,
                step: 2,
                isOfflineFallback: true,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 160));
          expect(
            find.byKey(const ValueKey<String>('listing_offline_draft_view')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 05-03 Listing Published Success.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: ListingSuccessPage(
                result: const PublishListingResult(
                  listingId: 'bk-mt1005-new-1',
                  draft: _sampleSellDraft,
                  autoMatchedStudentsCount: 14,
                  campusLabel: 'ĐH Bách Khoa • Cơ sở 1',
                ),
                onViewListing: () {},
                onBackHome: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byKey(
              const ValueKey<String>('listing_success_view_post_button'),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 05-10 Drafts, Sold & Empty State.
          for (var tab = 0; tab <= 1; tab++) {
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: cfg.isDark,
                child: MyDraftsAndSoldPage(
                  selectedTabIndex: tab,
                  draftEntries: _sampleDraftEntries,
                  soldEntries: _sampleSoldEntries,
                  isLoading: false,
                  onBack: () {},
                  onCreateNew: () {},
                  onSelectTab: (_) {},
                  onResumeDraft: (_) {},
                  onDeleteDraft: (_) {},
                  onRestoreDraft: (_, _) {},
                  onReopenListing: (_) async => true,
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 160));
            expect(tester.takeException(), isNull);
          }

          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: MyDraftsAndSoldPage(
                selectedTabIndex: 0,
                draftEntries: const <MyListingEntry>[],
                soldEntries: const <MyListingEntry>[],
                isLoading: false,
                onBack: () {},
                onCreateNew: () {},
                onSelectTab: (_) {},
                onResumeDraft: (_) {},
                onDeleteDraft: (_) {},
                onRestoreDraft: (_, _) {},
                onReopenListing: (_) async => true,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 160));
          expect(
            find.byKey(const ValueKey<String>('my_drafts_sold_empty_state')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Cụm 6 E2E Flows & Edge Cases', () {
    testWidgets(
      '05-04 validation error -> 05-07 swap/freebie -> 05-02 -> 05-05 upload & RB-08 cancel',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(
                    simulatedLatency: Duration(milliseconds: 120),
                  ),
                ),
              ),
            ],
            child: Consumer(
              builder: (context, ref, child) {
                container = ProviderScope.containerOf(context);
                return child!;
              },
              child: const UniBookApp(initialLocation: AppRoutes.listingCreate),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Clear default draft fields to trigger Step 1 validation error (05-04).
        await tester.enterText(
          find.byKey(const ValueKey<String>('wizard_title_input')),
          '',
        );
        final priceInputFinder = find.byKey(
          const ValueKey<String>('wizard_price_input'),
        );
        await tester.ensureVisible(priceInputFinder);
        await tester.enterText(priceInputFinder, '');
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('wizard_step1_next_button')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.byKey(
            const ValueKey<String>('listing_validation_summary_banner'),
          ),
          findsOneWidget,
        );
        expect(
          container.read(listingWizardControllerProvider).errorShakeEpoch,
          1,
        );

        // Pick an extra cover photo & highlight photo (`1` default + `2` picked = `3`).
        final addCoverFinder = find.byKey(
          const ValueKey<String>('wizard_add_cover_photo_button'),
        );
        await tester.ensureVisible(addCoverFinder);
        await tester.tap(addCoverFinder);
        await tester.pumpAndSettle();
        final addHighlightFinder = find.byKey(
          const ValueKey<String>('wizard_add_highlight_photo_button'),
        );
        await tester.ensureVisible(addHighlightFinder);
        await tester.tap(addHighlightFinder);
        await tester.pumpAndSettle();
        expect(
          container.read(listingWizardControllerProvider).draft.photos.length,
          3,
        );

        // Fill title & apply suggested price guide (M-LIST-01).
        final titleInputFinder = find.byKey(
          const ValueKey<String>('wizard_title_input'),
        );
        await tester.ensureVisible(titleInputFinder);
        await tester.enterText(
          titleInputFinder,
          'Giáo trình Giải tích 2 ĐHQG',
        );
        await tester.pumpAndSettle();

        final applyGuideFinder = find.byKey(
          const ValueKey<String>('wizard_apply_price_guide'),
        );
        await tester.ensureVisible(applyGuideFinder);
        await tester.tap(applyGuideFinder);
        await tester.pumpAndSettle();
        expect(
          container.read(listingWizardControllerProvider).draft.priceVnd,
          45000,
        );

        // Switch to Đổi 1–1 (`05-07`), configure target & ±15.000đ preset.
        final swapTabFinder = find.text('Đổi 1–1');
        await tester.ensureVisible(swapTabFinder);
        await tester.tap(swapTabFinder);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('wizard_swap_target_input')),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('wizard_swap_target_input')),
          'MT2013',
        );
        final swapDeltaFinder = find.byKey(
          const ValueKey<String>('swap_delta_15000'),
        );
        await tester.ensureVisible(swapDeltaFinder);
        await tester.tap(swapDeltaFinder);
        await tester.pumpAndSettle();
        expect(
          container.read(listingWizardControllerProvider).draft.swapDeltaVnd,
          15000,
        );

        // Switch to Tặng 0đ (`05-07`).
        final freebieTabFinder = find.text('Tặng 0đ');
        await tester.ensureVisible(freebieTabFinder);
        await tester.tap(freebieTabFinder);
        await tester.pumpAndSettle();
        expect(
          container.read(listingWizardControllerProvider).draft.mode,
          ListingExchangeMode.freebie,
        );

        // Switch back to Bán lại and advance to Step 2 (05-02).
        final sellTabFinder = find.text('Bán lại');
        await tester.ensureVisible(sellTabFinder);
        await tester.tap(sellTabFinder);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('wizard_step1_next_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('wizard_step2_scroll_view')),
          findsOneWidget,
        );

        // Pick 95% condition, add freebie & submit to inspect 05-05 Upload overlay, then cancel (RB-08).
        await tester.tap(
          find.byKey(const ValueKey<String>('condition_pct_95')),
        );
        await tester.pumpAndSettle();

        final publishFinder = find.byKey(
          const ValueKey<String>('wizard_publish_button'),
        );
        await tester.tap(publishFinder);
        await tester.pump(const Duration(milliseconds: 40));

        expect(
          find.byKey(const ValueKey<String>('listing_upload_progress_overlay')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('upload_cancel_now_button')),
        );
        await tester.pumpAndSettle();

        // Remains safely on Step 2 with photos & condition preserved.
        expect(
          find.byKey(const ValueKey<String>('wizard_step2_scroll_view')),
          findsOneWidget,
        );
        expect(
          container.read(listingWizardControllerProvider).draft.photos.length,
          3,
        );
        expect(
          container
              .read(listingWizardControllerProvider)
              .draft
              .conditionPercent,
          95,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '05-06 Timeout15sException retains 100% form & saves draft into 05-10',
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
              child: const UniBookApp(initialLocation: AppRoutes.listingCreate),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Setup valid Step 1 & advance to Step 2.
        await tester.tap(
          find.byKey(const ValueKey<String>('wizard_add_cover_photo_button')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('wizard_title_input')),
          'Giải tích 2 Timeout Draft',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('wizard_apply_price_guide')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('wizard_step1_next_button')),
        );
        await tester.pumpAndSettle();

        // Enable 15s timeout QA flag and publish.
        container
            .read(listingWizardQaFlagsProvider.notifier)
            .setSimulateUploadTimeout15s(true);

        await tester.tap(
          find.byKey(const ValueKey<String>('wizard_publish_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('listing_offline_draft_view')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('listing_offline_timeout_banner')),
          findsOneWidget,
        );
        expect(
          container.read(listingWizardControllerProvider).draft.title,
          'Giải tích 2 Timeout Draft',
        );

        // Save draft & open My Drafts (05-10).
        await tester.tap(
          find.byKey(const ValueKey<String>('offline_draft_save_exit_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MyDraftsAndSoldPage), findsOneWidget);
        expect(
          find.text('Giải tích 2 Timeout Draft'),
          findsAtLeastNWidgets(1),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Clean publish -> 05-03 Auto-match Success -> /books/:id navigation',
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
            child: const UniBookApp(initialLocation: AppRoutes.listingCreate),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('wizard_add_cover_photo_button')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('wizard_title_input')),
          'Giáo trình Giải tích 2 Mới 92%',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('wizard_apply_price_guide')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('wizard_step1_next_button')),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('wizard_publish_button')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ListingSuccessPage), findsOneWidget);
        expect(find.textContaining('14 sinh viên'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('listing_success_view_post_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BookDetailPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '05-10 Draft delete + Undo 8s (RB-02), Resume draft & Sold 1-tap relist (M-LIST-04)',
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
            child: const UniBookApp(initialLocation: AppRoutes.myDraftsSold),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MyDraftsAndSoldPage), findsOneWidget);
        expect(
          find.byKey(
            const ValueKey<String>('my_listing_card_draft-mt1005-offline'),
          ),
          findsOneWidget,
        );

        // Delete draft & verify Undo 8s snackbar restores it.
        await tester.tap(
          find.byKey(
            const ValueKey<String>('delete_draft_button_draft-mt1005-offline'),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          find.byKey(
            const ValueKey<String>('my_listing_card_draft-mt1005-offline'),
          ),
          findsNothing,
        );
        expect(find.text('Hoàn tác'), findsOneWidget);

        await tester.tap(find.text('Hoàn tác'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('my_listing_card_draft-mt1005-offline'),
          ),
          findsOneWidget,
        );

        // Switch to Sold tab and tap 1-tap relist (M-LIST-04).
        await tester.tap(find.textContaining('Đã bán/Đổi'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('relist_button_bk-sold-01')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Đang mở bán'), findsOneWidget);

        // Switch back to Drafts and tap Resume Draft.
        await tester.tap(find.textContaining('Bản nháp'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const ValueKey<String>('resume_draft_button_draft-mt1005-offline'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ListingWizardPage), findsOneWidget);
        expect(find.text('Giáo trình Giải tích 2 — NXB ĐHQG'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '/home bottom nav (+) opens 02-13 gate for Guest & /listings/new for Verified Student',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        // Unverified Guest -> opens 02-13 gate sheet.
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(simulatedLatency: Duration.zero),
                ),
              ),
            ],
            child: const UniBookApp(initialLocation: AppRoutes.home),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Đăng sách'));
        await tester.pumpAndSettle();
        expect(find.byType(UnverifiedActionGateSheet), findsOneWidget);

        // Verified Student -> routes directly into /listings/new.
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('verified_home_scope'),
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(simulatedLatency: Duration.zero),
                ),
              ),
              sessionBootstrapRepositoryProvider.overrideWith(
                (ref) => MockSessionBootstrapRepository(
                  ref,
                  notificationAdapter: ref.watch(
                    notificationPermissionAdapterProvider,
                  ),
                  initialStatus: const SessionBootstrapStatus(
                    startupState: SessionStartupState.authenticated,
                    hasCompletedOnboarding: true,
                    isVerifiedStudent: true,
                  ),
                ),
              ),
              authRepositoryProvider.overrideWith(
                (ref) => MockAuthRepository(
                  readEnv: () => ref.read(mockEnvProvider),
                  initialVerified: true,
                ),
              ),
            ],
            child: const UniBookApp(initialLocation: AppRoutes.home),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Đăng sách'));
        await tester.pump();
        expect(find.text('Không gian Đăng sách (+)'), findsNothing);
        await tester.pumpAndSettle();
        expect(find.text('Không gian Đăng sách (+)'), findsNothing);
        expect(find.byType(ListingWizardPage), findsOneWidget);

        // Pull down to dismiss the modal bottom-up wizard back to Home.
        await tester.drag(find.text('Đăng sách mới'), const Offset(0, 320));
        await tester.pumpAndSettle();
        expect(find.byType(ListingWizardPage), findsNothing);
        expect(find.text('Không gian Đăng sách (+)'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
