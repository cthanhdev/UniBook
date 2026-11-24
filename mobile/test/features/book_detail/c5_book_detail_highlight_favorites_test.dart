import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/auth/presentation/widgets/unverified_action_gate_sheet.dart';
import 'package:unibook_mobile/features/book_detail/domain/book_detail_repository.dart';
import 'package:unibook_mobile/features/book_detail/presentation/book_detail_page.dart';
import 'package:unibook_mobile/features/book_detail/presentation/book_detail_providers.dart';
import 'package:unibook_mobile/features/book_detail/presentation/highlight_page_inspector_page.dart';
import 'package:unibook_mobile/features/book_detail/presentation/saved_favorites_page.dart';
import 'package:unibook_mobile/features/discovery/domain/discovery_repository.dart';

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

const BookDetailData _sampleDetail = BookDetailData(
  id: 'bk-co2003-01',
  courseCode: 'CO2003',
  courseName: 'Cấu trúc dữ liệu & Giải thuật',
  title: 'Giáo trình Cấu trúc dữ liệu & Giải thuật',
  coverShortTitle: 'Data Structures & Algo',
  coverSubtitle: 'ĐH Bách Khoa HCM',
  paletteName: 'blue',
  mode: ListingExchangeMode.sell,
  priceVnd: 45000,
  conditionPercent: 92,
  conditionSummary: 'Gáy sách chắc chắn, không rách hay quăn góc.',
  highlightSummaryLabel: 'Highlight 14 tr',
  highlightPages: <HighlightPageDetail>[
    HighlightPageDetail(
      pageRangeLabel: 'Tr. 45–60',
      chapterTitle: 'Highlight thuật toán sắp xếp',
      summaryNote: 'Highlight công thức QuickSort không lem trang sau.',
      strokeSampleTitle: 'Chương 3 · QuickSort',
      strokeFormulaLine: 'T(n) = 2T(n/2) + Θ(n) ⇒ O(n log n)',
      markerTone: 'peach',
      isCachedOffline: true,
    ),
    HighlightPageDetail(
      pageRangeLabel: 'Tr. 112–118',
      chapterTitle: 'Ghi chú Cây AVL',
      summaryNote: 'Tóm tắt 4 phép xoay cân bằng cây AVL.',
      strokeSampleTitle: 'Chương 5 · Cây AVL',
      strokeFormulaLine: 'BalanceFactor(u) ∈ {-1, 0, +1}',
      markerTone: 'sand',
      isCachedOffline: true,
    ),
  ],
  freebies: <String>['Tặng đề cương ôn thi cuối kỳ viết tay (18 trang)'],
  sellerNote: 'Có thể kiểm tra trực tiếp tại sảnh H1/H6.',
  sellerSummary: BookSellerSummary(
    sellerId: 'seller-hoang-nam',
    displayName: 'Hoàng Nam',
    initials: 'HN',
    universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
    campusLabel: 'Cơ sở 1 — Lý Thường Kiệt',
    ratingAvg: 4.9,
    reviewCount: 18,
    responseRateLabel: 'Phản hồi ~8 phút',
    isVerifiedStudent: true,
  ),
  status: BookListingStatus.available,
  isFavorite: false,
  favoriteCount: 19,
);

const List<BookAlternativeItem> _sampleAlternatives = <BookAlternativeItem>[
  BookAlternativeItem(
    id: 'bk-co2003-alt-02',
    courseCode: 'CO2003',
    title: 'Slide & Bài tập CTDL (Đặng Minh Khoa)',
    sellerName: 'Đặng Minh Khoa',
    priceLabel: '38.000đ',
    conditionPercent: 89,
    highlightLabel: 'Ít đánh dấu',
    campusLabel: 'Cơ sở 1',
    paletteName: 'mint',
  ),
];

const List<FavoriteListingItem> _sampleFavorites = <FavoriteListingItem>[
  FavoriteListingItem(
    listing: ListingSummary(
      id: 'bk-co2003-01',
      courseCode: 'CO2003',
      title: 'Giáo trình Cấu trúc dữ liệu & Giải thuật',
      coverShortTitle: 'Data Structures & Algo',
      coverSubtitle: 'ĐH Bách Khoa HCM',
      paletteName: 'blue',
      mode: ListingExchangeMode.sell,
      priceVnd: 45000,
      conditionPercent: 92,
      highlightLabel: 'Highlight 14 tr',
      sellerName: 'Hoàng Nam',
      sellerInitials: 'HN',
      sellerRating: 4.9,
      campusId: 'cs1',
      isFavorite: true,
      isCachedOffline: true,
    ),
    status: BookListingStatus.available,
    campusLabel: 'Cơ sở 1 — Lý Thường Kiệt',
  ),
];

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

  group('Cụm 5 Standalone UI Matrix (Light/Dark, 390x844 & 360x780)', () {
    final configs = <({String themeName, bool isDark, Size viewport})>[
      (themeName: 'Light', isDark: false, viewport: const Size(390, 844)),
      (themeName: 'Light', isDark: false, viewport: const Size(360, 780)),
      (themeName: 'Dark', isDark: true, viewport: const Size(390, 844)),
      (themeName: 'Dark', isDark: true, viewport: const Size(360, 780)),
    ];

    for (final cfg in configs) {
      testWidgets(
        'renders 04-01, 04-02, 04-03, 04-04, 04-05, 04-06, 04-07 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          // 04-04 Skeleton (CLS=0).
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                isLoading: true,
                isOffline: false,
                isNotFound404: false,
                onBack: () {},
                onOpenHighlightInspector: (_) {},
                onToggleFavorite: () {},
                onPrimaryChatOrSwap: () {},
                onSelectAlternative: (_) {},
                onRetryFullLoad: () {},
                onRetryPartialSeller: () {},
                onReportMismatch: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            find.byKey(const ValueKey<String>('book_detail_skeleton_view')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 04-01 Transparent Book Detail.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                isLoading: false,
                isOffline: false,
                isNotFound404: false,
                detail: _sampleDetail,
                onBack: () {},
                onOpenHighlightInspector: (_) {},
                onToggleFavorite: () {},
                onPrimaryChatOrSwap: () {},
                onSelectAlternative: (_) {},
                onRetryFullLoad: () {},
                onRetryPartialSeller: () {},
                onReportMismatch: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Đánh giá minh bạch & Trang highlight'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 04-05 Sold + M-BOOK-02 Alternatives.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                isLoading: false,
                isOffline: false,
                isNotFound404: false,
                detail: _sampleDetail.copyWith(status: BookListingStatus.sold),
                alternatives: _sampleAlternatives,
                onBack: () {},
                onOpenHighlightInspector: (_) {},
                onToggleFavorite: () {},
                onPrimaryChatOrSwap: () {},
                onSelectAlternative: (_) {},
                onRetryFullLoad: () {},
                onRetryPartialSeller: () {},
                onReportMismatch: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('book_detail_sold_banner')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 04-06 Offline Read-Only Cache.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                isLoading: false,
                isOffline: true,
                isNotFound404: false,
                detail: _sampleDetail.copyWith(isFromOfflineCache: true),
                onBack: () {},
                onOpenHighlightInspector: (_) {},
                onToggleFavorite: () {},
                onPrimaryChatOrSwap: () {},
                onSelectAlternative: (_) {},
                onRetryFullLoad: () {},
                onRetryPartialSeller: () {},
                onReportMismatch: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('book_detail_offline_banner')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 04-07 Partial Seller Error (ST-07) + 404 Recovery.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                isLoading: false,
                isOffline: false,
                isNotFound404: false,
                detail: _sampleDetail,
                isPartialSellerError: true,
                onBack: () {},
                onOpenHighlightInspector: (_) {},
                onToggleFavorite: () {},
                onPrimaryChatOrSwap: () {},
                onSelectAlternative: (_) {},
                onRetryFullLoad: () {},
                onRetryPartialSeller: () {},
                onReportMismatch: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('book_partial_seller_error_card')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                isLoading: false,
                isOffline: false,
                isNotFound404: true,
                alternatives: _sampleAlternatives,
                errorMessage: 'Giáo trình này đã được gỡ bỏ.',
                onBack: () {},
                onOpenHighlightInspector: (_) {},
                onToggleFavorite: () {},
                onPrimaryChatOrSwap: () {},
                onSelectAlternative: (_) {},
                onRetryFullLoad: () {},
                onRetryPartialSeller: () {},
                onReportMismatch: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey<String>('book_removed_404_view')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 04-02 Highlight Page Inspector 1.5x.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: HighlightPageInspectorPage(
                detail: _sampleDetail,
                initialIndex: 0,
                onClose: () {},
                onReportMismatch: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('1.5×'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 04-03 Saved Favorites List.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: SavedFavoritesPage(
                isLoading: false,
                isOffline: false,
                items: _sampleFavorites,
                availableCourseCodes: const <String>['CO2003'],
                selectedCourseFilter: null,
                onBack: () {},
                onSelectCourseFilter: (_) {},
                onRemoveFavorite: (_) async => _sampleFavorites.first,
                onRestoreLastRemoved: () {},
                onOpenBookDetail: (_) {},
                onBrowseExplore: () {},
                onRetry: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Sách đã thả tim (1)'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Cụm 5 Hero 04-01 <-> 04-02, RB-06 Rollback & M-BOOK-01..04 Flow', () {
    testWidgets(
      '04-01 Hero -> 04-02 Zoom 1.5x/1.0x -> Like RB-06 Offline Rollback -> 04-06 Read-only & Gate 403',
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
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return UniBookApp(
                  initialLocation: AppRoutes.bookDetailFor('bk-co2003-01'),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('book_detail_hero_cover')),
          findsOneWidget,
        );
        expect(find.text('Hoàng Nam'), findsOneWidget);

        // Open 04-02 Highlight Inspector via Hero pill.
        await tester.tap(
          find.byKey(const ValueKey<String>('book_detail_inspect_15x_pill')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('highlight_interactive_viewer')),
          findsOneWidget,
        );
        expect(find.text('1.5×'), findsOneWidget);

        // Toggle 1.5x -> 1.0x and switch page chip.
        await tester.tap(
          find.byKey(const ValueKey<String>('highlight_zoom_toggle_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('1.0×'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('inspector_page_chip_1')),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Tr. 112–118'),
          findsWidgets,
        );

        // Close inspector cleanly back to 04-01.
        await tester.tap(
          find.byKey(const ValueKey<String>('highlight_inspector_close_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Đánh giá minh bạch & Trang highlight'), findsOneWidget);

        // Gate 403 triggers on "Nhắn hỏi người bán" for unverified user.
        await tester.tap(
          find.byKey(const ValueKey<String>('book_detail_primary_cta_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(UnverifiedActionGateSheet), findsOneWidget);
        // Close gate via Navigator pop cleanly.
        Navigator.of(tester.element(find.byType(UnverifiedActionGateSheet)))
            .pop();
        await tester.pumpAndSettle();

        // RB-06: Optimistic heart rollback when offline + 04-06 Offline Read-Only reload.
        final provider = bookDetailControllerProvider('bk-co2003-01');
        final initialFav = container.read(provider).detail!.isFavorite;
        container.read(mockEnvProvider.notifier).setSimulateOffline(true);

        await tester.tap(
          find.byKey(const ValueKey<String>('book_detail_bottom_heart_button')),
        );
        await tester.pumpAndSettle();
        expect(container.read(provider).detail!.isFavorite, initialFav);
        expect(find.textContaining('Đã hoàn tác thả tim'), findsOneWidget);

        // Reload in offline mode -> 04-06 Read-Only banner visible.
        await container.read(provider.notifier).load(showSkeleton: false);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('book_detail_offline_banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('book_detail_offline_inspect_button'),
          ),
          findsOneWidget,
        );

        container.read(mockEnvProvider.notifier).setSimulateOffline(false);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '04-05 Sold -> M-BOOK-02 Alternatives, 04-07 404 Recovery & ST-07 Partial Seller Retry',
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
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return UniBookApp(
                  initialLocation: AppRoutes.bookDetailFor('bk-sold-01'),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('book_detail_sold_banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('alternative_book_bk-co2003-alt-02')),
          findsOneWidget,
        );

        // Switch QA flag to 404 (04-07) and reload.
        container.read(bookDetailQaFlagsProvider.notifier).setSimulateRemoved404(true);
        await container
            .read(bookDetailControllerProvider('bk-sold-01').notifier)
            .load(showSkeleton: false);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('book_removed_404_view')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('book_404_home_button')),
          findsOneWidget,
        );

        // Reset 404, turn on ST-07 Partial Seller Error and reload -> retry restores seller card.
        container.read(bookDetailQaFlagsProvider.notifier).setSimulateRemoved404(false);
        container
            .read(bookDetailQaFlagsProvider.notifier)
            .setSimulatePartialSellerError(true);
        await container
            .read(bookDetailControllerProvider('bk-sold-01').notifier)
            .load(showSkeleton: false);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('book_partial_seller_error_card')),
          findsOneWidget,
        );

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('partial_error_retry_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('partial_error_retry_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('book_detail_seller_card')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '04-03 Saved Favorites (M-BOOK-04) filters by course & un-heart Undo 8s (RB-02) restores cleanly',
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
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return const UniBookApp(
                  initialLocation: AppRoutes.favorites,
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('favorite_book_card_bk-co2003-01')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('favorite_book_card_bk-mt2013-02')),
          findsOneWidget,
        );

        // Filter by MT2013.
        await tester.tap(find.byKey(const ValueKey<String>('fav_filter_MT2013')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('favorite_book_card_bk-mt2013-02')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('favorite_book_card_bk-co2003-01')),
          findsNothing,
        );

        // Un-heart MT2013 -> 8s Undo RB-02 restores it cleanly.
        await tester.tap(
          find.byKey(const ValueKey<String>('favorite_unheart_button_bk-mt2013-02')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          container.read(favoritesListControllerProvider).items.any(
                (e) => e.listing.id == 'bk-mt2013-02',
              ),
          isFalse,
        );
        expect(find.text('Hoàn tác'), findsOneWidget);

        await tester.tap(find.text('Hoàn tác'));
        await tester.pumpAndSettle();
        expect(
          container.read(favoritesListControllerProvider).items.any(
                (e) => e.listing.id == 'bk-mt2013-02',
              ),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
