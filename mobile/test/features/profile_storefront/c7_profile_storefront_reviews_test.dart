import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/discovery/domain/discovery_repository.dart';
import 'package:unibook_mobile/features/listing_wizard/domain/listing_wizard_repository.dart';
import 'package:unibook_mobile/features/profile_storefront/domain/profile_storefront_repository.dart';
import 'package:unibook_mobile/features/profile_storefront/presentation/all_student_reviews_page.dart';
import 'package:unibook_mobile/features/profile_storefront/presentation/my_storefront_page.dart';
import 'package:unibook_mobile/features/profile_storefront/presentation/profile_storefront_providers.dart';
import 'package:unibook_mobile/features/profile_storefront/presentation/public_seller_profile_page.dart';
import 'package:unibook_mobile/features/profile_storefront/presentation/student_profile_hub_page.dart';
import 'package:unibook_mobile/features/profile_storefront/presentation/widgets/edit_listing_hide_delete_sheet.dart';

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

const StudentProfileSummary _sampleSummary = StudentProfileSummary(
  userId: 'usr-minhanh-01',
  displayName: 'Nguyễn Minh Anh',
  initials: 'MA',
  universityBadge: 'Đã xác minh SV • ĐH Bách Khoa (K22)',
  isVerified: true,
  ratingAvg: 4.9,
  reviewCount: 16,
  semesterLabel: 'Kỳ 2 Năm học 2024-2025',
  activeCount: 3,
  soldCount: 2,
  favoriteCount: 3,
  featuredListingTitle: 'Giáo trình Giải tích 2',
  featuredCourseCode: 'MT1005',
  featuredPriceLabel: '45.000đ',
  featuredConditionPercent: 90,
);

const StudentProfileSummary _newMemberSummary = StudentProfileSummary(
  userId: 'usr-minhanh-01',
  displayName: 'Nguyễn Minh Anh',
  initials: 'MA',
  universityBadge: 'Đã xác minh SV • ĐH Bách Khoa (K22)',
  isVerified: true,
  ratingAvg: 0.0,
  reviewCount: 0,
  semesterLabel: 'Thành viên mới • Chưa có đánh giá',
  activeCount: 0,
  soldCount: 0,
  favoriteCount: 0,
);

final List<StorefrontListingItem> _sampleStorefrontItems = <StorefrontListingItem>[
  const StorefrontListingItem(
    id: 'bk-mt1005-active',
    courseCode: 'MT1005',
    title: 'Giáo trình Giải tích 2 — NXB ĐHQG',
    paletteName: 'blue',
    mode: ListingExchangeMode.sell,
    priceVnd: 45000,
    conditionPercent: 90,
    tab: StorefrontTab.active,
    freebieSummary: 'Tặng đề cương',
    photos: <PickedListingPhoto>[
      PickedListingPhoto(id: 'p1', label: 'Bìa trước', isCover: true, sizeKb: 200),
    ],
    highlightTags: <String>['Chương 2 (Tr. 45–60)'],
  ),
  const StorefrontListingItem(
    id: 'bk-trash-mt1005',
    courseCode: 'MT1005',
    title: 'Giáo trình Giải tích 2 — NXB ĐHQG',
    paletteName: 'blue',
    mode: ListingExchangeMode.sell,
    priceVnd: 45000,
    conditionPercent: 90,
    tab: StorefrontTab.trash,
    daysRemainingInTrash: 29,
    statusCaption: 'Còn 29 ngày để khôi phục',
  ),
];

const List<StudentReviewItem> _sampleReviews = <StudentReviewItem>[
  StudentReviewItem(
    id: 'rev-1',
    reviewerName: 'Nguyễn Minh Anh',
    reviewerInitials: 'MA',
    reviewerCohortBadge: 'Đã xác minh SV • K22',
    rating: 5.0,
    timeAgoLabel: '2 ngày trước',
    courseCode: 'CO2003',
    handoffBadgeLabel: 'Thư viện CS1',
    isSwap: false,
    isSellerRole: true,
    comment: 'Sách đẹp, giao đúng giờ tại Thư viện CS1.',
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> setViewport(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  group('Cụm 7 Standalone UI Matrix (Light/Dark, 390x844 & 360x780)', () {
    final configs = <({String themeName, bool isDark, Size viewport})>[
      (themeName: 'Light', isDark: false, viewport: const Size(390, 844)),
      (themeName: 'Light', isDark: false, viewport: const Size(360, 780)),
      (themeName: 'Dark', isDark: true, viewport: const Size(390, 844)),
      (themeName: 'Dark', isDark: true, viewport: const Size(360, 780)),
    ];

    for (final cfg in configs) {
      testWidgets(
        'renders 07-01, 07-08, 07-09, 07-10 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          for (final caseArgs in <({bool loading, bool offline, StudentProfileSummary? summary})>[
            (loading: true, offline: false, summary: null),
            (loading: false, offline: false, summary: _sampleSummary),
            (loading: false, offline: false, summary: _newMemberSummary),
            (loading: false, offline: true, summary: _sampleSummary),
          ]) {
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: cfg.isDark,
                child: StudentProfileHubPage(
                  isLoading: caseArgs.loading,
                  isOffline: caseArgs.offline,
                  isVerifiedStudent: true,
                  isIdCardPending24h: false,
                  summary: caseArgs.summary,
                  onVerifyTap: () {},
                  onCreateFirstListing: () {},
                  onRetryConnect: () {},
                  onOpenStorefront: () {},
                  onOpenFavorites: () {},
                  onOpenCourseSettings: () {},
                  onOpenReviews: () {},
                  onOpenSafetyCenter: () {},
                  onOpenSettings: () {},
                  onOpenDevComponents: () {},
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 200));
            expect(tester.takeException(), isNull);
          }
        },
      );

      testWidgets(
        'renders 07-02, 05-09, 05-11, 07-06, 08-04 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          for (final tab in <StorefrontTab>[
            StorefrontTab.active,
            StorefrontTab.trash,
          ]) {
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: cfg.isDark,
                child: MyStorefrontPage(
                  selectedTab: tab,
                  allItems: _sampleStorefrontItems,
                  isLoading: false,
                  onBack: () {},
                  onCreateNew: () {},
                  onSelectTab: (_) {},
                  onDismissConflictBanner: () {},
                  onSaveEdit: ({
                    required listingId,
                    required priceVnd,
                    required photos,
                    required highlightTags,
                  }) async =>
                      true,
                  onToggleHidden: ({required listingId, required hidden}) async =>
                      true,
                  onMarkSold: ({required listingId, required sold}) async => true,
                  onSoftDelete: (_) async => null,
                  onRestoreFromTrash: (_) async => true,
                  onPermanentDelete: ({
                    required listingId,
                    required confirmCourseCode,
                  }) async =>
                      null,
                  onResumeDraft: (_) {},
                  onDeleteDraft: (_) {},
                  onRestoreDraft: (_) {},
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 200));
            expect(tester.takeException(), isNull);
          }

          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: Scaffold(
                body: EditListingHideDeleteSheet(
                  item: _sampleStorefrontItems.first,
                  onSaveChanges: ({
                    required priceVnd,
                    required photos,
                    required highlightTags,
                  }) async =>
                      true,
                  onToggleHidden: () {},
                  onMoveToTrash: () {},
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 180));
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: PublicSellerProfilePage(
                isLoading: false,
                profile: PublicSellerProfileData(
                  sellerId: 'usr-nam-01',
                  displayName: 'Trần Hoàng Nam',
                  initials: 'TN',
                  campusCohortBadge: 'Đã xác minh SV • ĐH Bách Khoa (K21)',
                  isVerified: true,
                  ratingAvg: 4.9,
                  reviewCount: 18,
                  completedDealsCount: 22,
                  updatedAgoLabel: 'Cập nhật 2 giờ trước',
                  activeListings: _sampleStorefrontItems.take(1).toList(),
                  recentReviews: _sampleReviews,
                ),
                onBack: () {},
                onGoHome: () {},
                onRetry: () {},
                onReportSeller: () {},
                onOpenListing: (_) {},
                onChatListing: (_) {},
                onOpenAllReviews: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 180));
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: AllStudentReviewsPage(
                isLoading: false,
                selectedFilter: ReviewRoleFilter.all,
                data: const StudentReviewsData(
                  sellerId: 'usr-nam-01',
                  ratingAvg: 4.9,
                  totalCount: 18,
                  fiveStarCount: 16,
                  fourStarCount: 2,
                  sellerRoleCount: 14,
                  buyerRoleCount: 4,
                  swapCount: 5,
                  items: _sampleReviews,
                ),
                filteredItems: _sampleReviews,
                onBack: () {},
                onSelectFilter: (_) {},
                onRetryReviewsList: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 180));
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Cụm 7 E2E Storefront, 30d Trash & Seller Reviews', () {
    testWidgets(
      '05-09 Edit & Hide Undo 8s, 409 active deal block RB-05, Soft-delete 30d -> Restore -> Permanent delete Tier 3',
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
            child: const UniBookApp(initialLocation: AppRoutes.myStorefront),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MyStorefrontPage), findsOneWidget);

        // Open Edit sheet 05-09 on active listing bk-mt1005-active & temporary hide (Tier 1 Undo 8s).
        await tester.tap(
          find.byKey(const ValueKey<String>('storefront_edit_bk-mt1005-active')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Chỉnh sửa tin đăng'), findsOneWidget);

        final hideBtn = find.byKey(
          const ValueKey<String>('edit_toggle_hide_button'),
        );
        await tester.ensureVisible(hideBtn);
        await tester.tap(hideBtn);
        await tester.pumpAndSettle();
        expect(find.text('Đang tạm ẩn'), findsOneWidget);
        expect(find.text('Hoàn tác'), findsOneWidget);
        await tester.tap(find.text('Hoàn tác'));
        await tester.pumpAndSettle();
        expect(find.text('Đang tạm ẩn'), findsNothing);

        // Try soft-deleting bk-co2003-locked (hasActiveDeal == true) -> RB-05 409 Conflict blocks deletion!
        final lockedEditFinder = find.byKey(
          const ValueKey<String>('storefront_edit_bk-co2003-locked'),
        );
        await tester.ensureVisible(lockedEditFinder);
        await tester.tap(lockedEditFinder);
        await tester.pumpAndSettle();
        final moveTrashLocked = find.byKey(
          const ValueKey<String>('edit_move_to_trash_button'),
        );
        await tester.ensureVisible(moveTrashLocked);
        await tester.tap(moveTrashLocked);
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('storefront_conflict_409_banner'),
          ),
          findsOneWidget,
        );

        // Soft-delete bk-mt1005-active -> switches into 30d Trash -> Restore & Tier 3 Purge.
        final activeEditFinder = find.byKey(
          const ValueKey<String>('storefront_edit_bk-mt1005-active'),
        );
        await tester.ensureVisible(activeEditFinder);
        await tester.tap(activeEditFinder);
        await tester.pumpAndSettle();
        final moveTrashActive = find.byKey(
          const ValueKey<String>('edit_move_to_trash_button'),
        );
        await tester.ensureVisible(moveTrashActive);
        await tester.tap(moveTrashActive);
        await tester.pumpAndSettle();

        final trashTabFinder = find.byKey(
          const ValueKey<String>('storefront_tab_trash'),
        );
        await tester.ensureVisible(trashTabFinder);
        await tester.tap(trashTabFinder);
        await tester.pump(const Duration(seconds: 9));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('trash_30d_retention_banner')),
          findsOneWidget,
        );

        // Restore bk-trash-ph1003 in 1 tap (Tier 2).
        final restorePhFinder = find.byKey(
          const ValueKey<String>('trash_restore_button_bk-trash-ph1003'),
        );
        await tester.ensureVisible(restorePhFinder);
        await tester.tap(restorePhFinder);
        await tester.pumpAndSettle();
        expect(restorePhFinder, findsNothing);

        // Permanent delete Tier 3 on bk-trash-mt1005: wrong code triggers error shake, exact code deletes!
        final permDelFinder = find.byKey(
          const ValueKey<String>('trash_permanent_delete_bk-trash-mt1005'),
        );
        await tester.ensureVisible(permDelFinder);
        await tester.tap(permDelFinder);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('permanent_delete_code_input')),
          'WRONG',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('permanent_delete_confirm_button')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('Mã môn chưa khớp'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey<String>('permanent_delete_code_input')),
          'MT1005',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('permanent_delete_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('storefront_card_bk-trash-mt1005'),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '07-06 Public Seller Profile -> 08-04 All Student Reviews filters & ST-07 partial retry',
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
              child: UniBookApp(
                initialLocation: AppRoutes.sellerProfileFor('usr-nam-01'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PublicSellerProfilePage), findsOneWidget);
        expect(find.text('Trần Hoàng Nam'), findsOneWidget);

        // Enable ST-07 partial error before navigating to 08-04 All Reviews.
        container
            .read(profileStorefrontQaFlagsProvider.notifier)
            .setSimulateReviewsPartialError(true);

        final openAllReviews = find.byKey(
          const ValueKey<String>('seller_open_all_reviews_button'),
        );
        await tester.ensureVisible(openAllReviews);
        await tester.tap(openAllReviews);
        await tester.pumpAndSettle();

        expect(find.byType(AllStudentReviewsPage), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('reviews_overview_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('reviews_partial_error_banner')),
          findsOneWidget,
        );

        // Tap localized retry -> loads full review cards & filter chips work!
        await tester.tap(find.text('Thử tải lại mục này'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('reviews_partial_error_banner')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey<String>('review_card_rev-1')), findsOneWidget);

        final swapFilterFinder = find.byKey(
          const ValueKey<String>('review_filter_swap'),
        );
        await tester.ensureVisible(swapFilterFinder);
        await tester.tap(swapFilterFinder);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('review_card_rev-1')), findsNothing);
        expect(find.byKey(const ValueKey<String>('review_card_rev-2')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
