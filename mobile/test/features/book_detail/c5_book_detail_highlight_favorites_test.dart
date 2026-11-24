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
  title: 'Giáo trình Cấu trúc dữ liệu & Giải thuật — NXB ĐHQG',
  coverShortTitle: 'CẤU TRÚC DỮ LIỆU & GIẢI THUẬT',
  coverSubtitle: 'NXB ĐHQG 2023',
  publisherTag: 'CSE • ĐHQG',
  paletteName: 'blue',
  postedAgoLabel: 'Đăng 2 giờ trước',
  mode: ListingExchangeMode.sell,
  priceVnd: 45000,
  originalPriceVnd: 110000,
  exchangeTargetLabel: 'Đổi lấy Xác suất TK',
  conditionPercent: 92,
  conditionDescription:
      'Bìa bọc plastic nguyên vẹn, gáy chắc chắn, không rách hay quăn góc.',
  highlightPages: <HighlightPageDetail>[
    HighlightPageDetail(
      id: 'pg-cover',
      pageNumberLabel: 'Tr. Bìa',
      chapterLabel: 'Trang bìa & Tổng quan',
      chipSummary: 'Bìa bọc plastic nguyên vẹn',
      sectionTitle: 'CẤU TRÚC DỮ LIỆU & GIẢI THUẬT',
      excerptText: 'Bìa cứng ép plastic, gáy dán keo chắc chắn.',
      highlightNotePeach: 'Tình trạng thực tế: Mới 92%',
      highlightFormulaSand: 'NXB ĐHQG TP.HCM 2023',
      formulaAsideNote: '(Giá mới 110.000đ)',
      marginHandwrittenNote: '“Tặng kèm tập đề cương viết tay.”',
      cameraCaptureSummary: 'Chụp ánh sáng tự nhiên.',
      isCover: true,
    ),
    HighlightPageDetail(
      id: 'pg-48',
      pageNumberLabel: 'Tr. 48',
      chapterLabel: 'Chương 2 • Trang 45–60',
      chipSummary: 'Tr. 45–60: Highlight thuật toán',
      sectionTitle: '2.3. Thuật toán QuickSort',
      excerptText: 'Chọn phần tử chốt pivot p, phân hoạch mảng thành 2 đoạn.',
      highlightNotePeach: '• ∀x ∈ A[trái]: x ≤ p\n• ∀x ∈ A[phải]: x ≥ p',
      highlightFormulaSand: 'Độ phức tạp trung bình: O(n log n)',
      formulaAsideNote: '(Xấu nhất O(n²))',
      marginHandwrittenNote: '“Nhớ bước chọn chốt Median-of-three.”',
      cameraCaptureSummary: 'Mực bút dạ không lem trang sau.',
    ),
  ],
  freebieDescription: 'Tặng kèm 1 tập đề cương viết tay + 3 đề thi cuối kỳ.',
  seller: BookSellerSummary(
    sellerId: 'usr-nam-01',
    displayName: 'Trần Hoàng Nam',
    initials: 'TN',
    campusCohortBadge: 'ĐH Bách Khoa K21',
    isVerified: true,
    rating: 4.9,
    ratingCount: 18,
    responseRateLabel: 'Phản hồi ~8 phút • 18 đánh giá uy tín',
    handoffSpots: <String>['Thư viện Cơ sở 1', 'Giao ship COD'],
  ),
  isFavorite: true,
  favoriteCount: 12,
  isCachedOffline: true,
);

const List<BookAlternativeItem> _sampleAlternatives = <BookAlternativeItem>[
  BookAlternativeItem(
    id: 'bk-co2003-alt-1',
    courseCode: 'CO2003',
    title: 'Giáo trình Cấu trúc dữ liệu & Giải thuật',
    coverShortTitle: 'CTDL & Giải thuật',
    coverSubtitle: 'ĐH Bách Khoa',
    publisherTag: 'CSE',
    paletteName: 'mint',
    conditionPercent: 95,
    highlightTag: 'Mới 95%',
    freebieTag: 'Tặng bộ đề thi',
    mode: ListingExchangeMode.sell,
    priceVnd: 50000,
    sellerName: 'Đặng Minh Khoa',
    sellerRating: 4.9,
    campusLocation: 'ĐH Bách Khoa',
  ),
];

const List<FavoriteListingItem> _sampleFavorites = <FavoriteListingItem>[
  FavoriteListingItem(
    id: 'bk-co2003-01',
    courseCode: 'CO2003',
    title: 'Cấu trúc dữ liệu & Giải thuật',
    coverShortTitle: 'Cấu trúc dữ liệu',
    coverSubtitle: 'ĐHQG 2023',
    paletteName: 'blue',
    mode: ListingExchangeMode.sell,
    priceVnd: 45000,
    conditionPercent: 92,
    highlightTag: 'Mới 92%',
    freebieTag: 'Tặng đề cương',
    sellerName: 'Trần Hoàng Nam',
    sellerInitials: 'TN',
    sellerRating: 4.9,
  ),
  FavoriteListingItem(
    id: 'bk-sold-01',
    courseCode: 'CO2003',
    title: 'Bài tập CTDL (Đã giao)',
    coverShortTitle: 'Bài tập CTDL',
    coverSubtitle: 'Bách Khoa',
    paletteName: 'peach',
    mode: ListingExchangeMode.swap,
    priceVnd: 0,
    conditionPercent: 88,
    highlightTag: 'Highlight Ch.3',
    sellerName: 'Vũ Thảo Vy',
    sellerInitials: 'VV',
    sellerRating: 4.8,
    status: BookListingStatus.sold,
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

  group('Cụm 5 Standalone UI Matrix (Light/Dark, 390x844 & 360x780)', () {
    final configs = <({String themeName, bool isDark, Size viewport})>[
      (themeName: 'Light', isDark: false, viewport: const Size(390, 844)),
      (themeName: 'Light', isDark: false, viewport: const Size(360, 780)),
      (themeName: 'Dark', isDark: true, viewport: const Size(390, 844)),
      (themeName: 'Dark', isDark: true, viewport: const Size(360, 780)),
    ];

    for (final cfg in configs) {
      testWidgets(
        'renders 04-01..07 screens cleanly without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          // 04-04 Skeleton (CLS = 0).
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                listingId: 'bk-co2003-01',
                isLoading: true,
                isOffline: false,
                isNotFound404: false,
                onBack: () {},
                onGoHome: () {},
                onRetryLoad: () {},
                onRetrySellerSection: () {},
                onToggleFavorite: () {},
                onOpenHighlightInspector: (_) {},
                onPrimaryChatTap: () {},
                onAlternativeTap: (_) {},
                onSearchSameCourse: (_) {},
                onReportIssue: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 120));
          expect(find.byType(BookDetailSkeletonView), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 04-01 Transparent Book Detail.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                listingId: _sampleDetail.id,
                isLoading: false,
                isOffline: false,
                isNotFound404: false,
                detail: _sampleDetail,
                onBack: () {},
                onGoHome: () {},
                onRetryLoad: () {},
                onRetrySellerSection: () {},
                onToggleFavorite: () {},
                onOpenHighlightInspector: (_) {},
                onPrimaryChatTap: () {},
                onAlternativeTap: (_) {},
                onSearchSameCourse: (_) {},
                onReportIssue: () {},
                onShareTap: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.text('Trần Hoàng Nam'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 04-05 Sold + Alternatives.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                listingId: _sampleDetail.id,
                isLoading: false,
                isOffline: false,
                isNotFound404: false,
                detail: _sampleDetail.copyWith(status: BookListingStatus.sold),
                alternatives: _sampleAlternatives,
                onBack: () {},
                onGoHome: () {},
                onRetryLoad: () {},
                onRetrySellerSection: () {},
                onToggleFavorite: () {},
                onOpenHighlightInspector: (_) {},
                onPrimaryChatTap: () {},
                onAlternativeTap: (_) {},
                onSearchSameCourse: (_) {},
                onReportIssue: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.text('Sách đã kết thúc giao dịch'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 04-06 Offline Read-Only.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                listingId: _sampleDetail.id,
                isLoading: false,
                isOffline: true,
                isNotFound404: false,
                detail: _sampleDetail,
                onBack: () {},
                onGoHome: () {},
                onRetryLoad: () {},
                onRetrySellerSection: () {},
                onToggleFavorite: () {},
                onOpenHighlightInspector: (_) {},
                onPrimaryChatTap: () {},
                onAlternativeTap: (_) {},
                onSearchSameCourse: (_) {},
                onReportIssue: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.text('Bạn đang ngoại tuyến'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 04-07 404 Recovery + ST-07 Partial Seller Error.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                listingId: 'bk-removed-404',
                isLoading: false,
                isOffline: false,
                isNotFound404: true,
                alternatives: _sampleAlternatives,
                onBack: () {},
                onGoHome: () {},
                onRetryLoad: () {},
                onRetrySellerSection: () {},
                onToggleFavorite: () {},
                onOpenHighlightInspector: (_) {},
                onPrimaryChatTap: () {},
                onAlternativeTap: (_) {},
                onSearchSameCourse: (_) {},
                onReportIssue: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            find.text('Tin giáo trình này không còn tồn tại'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: BookDetailPage(
                listingId: _sampleDetail.id,
                isLoading: false,
                isOffline: false,
                isNotFound404: false,
                detail: _sampleDetail.copyWith(
                  clearSeller: true,
                  partialSellerErrorMessage:
                      'Không thể tải khối "Đánh giá liên quan" lúc này.',
                ),
                onBack: () {},
                onGoHome: () {},
                onRetryLoad: () {},
                onRetrySellerSection: () {},
                onToggleFavorite: () {},
                onOpenHighlightInspector: (_) {},
                onPrimaryChatTap: () {},
                onAlternativeTap: (_) {},
                onSearchSameCourse: (_) {},
                onReportIssue: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            find.byKey(const ValueKey<String>('book_detail_partial_error_card')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          // 04-02 Highlight Page Inspector + 1.5x zoom toggle.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: HighlightPageInspectorPage(
                detail: _sampleDetail,
                initialPageIndex: 1,
                onClose: () {},
                onReportMismatch: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          await tester.tap(
            find.byKey(const ValueKey<String>('highlight_inspector_zoom_button')),
          );
          await tester.pump();
          expect(find.text('1.5×'), findsWidgets);
          expect(tester.takeException(), isNull);

          // 04-03 Saved Favorites List.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: SavedFavoritesPage(
                items: _sampleFavorites,
                allItems: _sampleFavorites,
                isLoading: false,
                isOffline: false,
                onBack: () {},
                onSelectFilter: (_) {},
                onRetry: () {},
                onOpenBook: (_) {},
                onRemoveFavorite: (_) async => true,
                onRestoreFavorite: (_, _) async {},
                onChatTap: (_) {},
                onExploreTap: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 250));
          expect(find.text('Sách đã thả tim (2)'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Cụm 5 Flow Integration, Hero, Undo 8s, RB-06 & Error Recovery', () {
    testWidgets(
      '04-01 <-> 04-02 Hero inspector zoom 1.5x + vertical drag dismiss, plus Guest 403 Gate',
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
            child: UniBookApp(
              initialLocation: AppRoutes.bookDetailFor('bk-co2003-01'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BookDetailPage), findsOneWidget);
        expect(find.text('Trần Hoàng Nam'), findsOneWidget);

        // Guest CTA hits Gate 403 Sheet (02-13).
        await tester.tap(
          find.byKey(const ValueKey<String>('book_detail_primary_chat_cta')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(UnverifiedActionGateSheet), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Đóng'));
        await tester.pumpAndSettle();

        // Open 04-02 Highlight Page Inspector with Hero transition.
        await tester.tap(
          find.byKey(const ValueKey<String>('book_detail_inspect_pages_link')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(HighlightPageInspectorPage), findsOneWidget);

        // Toggle 1.5x zoom then return to 1.0x and drag vertically down to dismiss.
        await tester.tap(
          find.byKey(const ValueKey<String>('highlight_inspector_zoom_button')),
        );
        await tester.pump();
        expect(find.text('1.5×'), findsWidgets);

        await tester.tap(
          find.byKey(const ValueKey<String>('highlight_inspector_zoom_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('highlight_inspector_zoom_button')),
        );
        await tester.pump();
        expect(find.text('1.0×'), findsOneWidget);

        await tester.fling(
          find.byKey(const ValueKey<String>('highlight_interactive_viewer')),
          const Offset(0, 260),
          1200,
        );
        await tester.pumpAndSettle();
        expect(find.byType(BookDetailPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Optimistic favorite <100ms + RB-06 rollback on Offline + 04-06 Read-only Cache',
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
                initialLocation: AppRoutes.bookDetailFor('bk-mt2013-02'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          container
              .read(bookDetailControllerProvider('bk-mt2013-02'))
              .detail
              ?.isFavorite,
          isFalse,
        );

        // Tap favorite online -> becomes true immediately.
        await tester.tap(
          find.byKey(const ValueKey<String>('book_detail_favorite_button')),
        );
        await tester.pumpAndSettle();
        expect(
          container
              .read(bookDetailControllerProvider('bk-mt2013-02'))
              .detail
              ?.isFavorite,
          isTrue,
        );

        // Go offline -> tapping favorite rolls back cleanly (RB-06).
        container.read(mockEnvProvider.notifier).setSimulateOffline(true);
        await tester.tap(
          find.byKey(const ValueKey<String>('book_detail_favorite_button')),
        );
        await tester.pumpAndSettle();
        expect(
          container
              .read(bookDetailControllerProvider('bk-mt2013-02'))
              .detail
              ?.isFavorite,
          isTrue,
        );

        // Reload offline -> 04-06 cached read-only view appears cleanly.
        await container
            .read(bookDetailControllerProvider('bk-mt2013-02').notifier)
            .load();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('book_detail_offline_banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('book_offline_reconnect_button')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '04-03 Saved Favorites filter + un-heart with Undo 8s (RB-02)',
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
              child: const UniBookApp(initialLocation: AppRoutes.favorites),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SavedFavoritesPage), findsOneWidget);
        expect(find.text('Sách đã thả tim (3)'), findsOneWidget);

        // Filter to CO2003 only.
        await tester.tap(find.byKey(const ValueKey<String>('fav_filter_CO2003')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('favorite_card_bk-co2003-01')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('favorite_card_bk-co2007-03')),
          findsNothing,
        );

        // Un-heart with Undo 8s RB-02, then tap Undo to restore!
        await tester.tap(
          find.byKey(const ValueKey<String>('favorite_remove_button_bk-co2003-01')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          container.read(favoritesListControllerProvider).items.length,
          2,
        );
        expect(find.text('Hoàn tác'), findsOneWidget);

        await tester.tap(find.text('Hoàn tác'));
        await tester.pumpAndSettle();
        expect(
          container.read(favoritesListControllerProvider).items.length,
          3,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '04-05 Sold -> alternative navigation & 04-07 404 + ST-07 Partial Error Retry',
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
                initialLocation: AppRoutes.bookDetailFor('bk-sold-01'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sách này đã có sinh viên nhận'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('book_sold_disabled_cta')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('alternative_book_card_bk-co2003-alt-1')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sách này đã có sinh viên nhận'), findsNothing);
        expect(find.text('Đặng Minh Khoa'), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('book_detail_hero_preview')),
          findsOneWidget,
        );

        // Switch QA partial error ST-07 on active detail and recover via inline retry!
        container
            .read(bookDetailQaFlagsProvider.notifier)
            .setSimulatePartialError(true);
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const ValueKey<String>('book_detail_scroll_view')),
          const Offset(0, -350),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('book_detail_partial_error_card')),
          findsOneWidget,
        );

        // Inline retry ST-07 recovers seller section without toggling QA flag manually.
        await tester.ensureVisible(find.text('Thử tải lại mục này'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Thử tải lại mục này'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('book_detail_partial_error_card')),
          findsNothing,
        );
        expect(find.text('Trần Hoàng Nam'), findsOneWidget);

        // Trigger 404 QA state -> centered 04-07 recovery view.
        container
            .read(bookDetailQaFlagsProvider.notifier)
            .setSimulateRemoved404(true);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('book_detail_404_view')),
          findsOneWidget,
        );
        expect(
          find.text('Tin giáo trình này không còn tồn tại'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
