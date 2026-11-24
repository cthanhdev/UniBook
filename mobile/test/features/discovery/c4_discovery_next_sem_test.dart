import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/auth/domain/auth_repository.dart';
import 'package:unibook_mobile/features/discovery/domain/discovery_repository.dart';
import 'package:unibook_mobile/features/discovery/presentation/discovery_providers.dart';
import 'package:unibook_mobile/features/discovery/presentation/home_explore_page.dart';
import 'package:unibook_mobile/features/discovery/presentation/next_semester_courses_settings_page.dart';
import 'package:unibook_mobile/features/discovery/presentation/next_semester_recommendations_page.dart';
import 'package:unibook_mobile/features/discovery/presentation/widgets/search_filter_sheet.dart';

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

const List<CampusOption> _sampleCampuses = <CampusOption>[
  CampusOption(
    id: 'all',
    shortLabel: 'Cơ sở 1 — Lý Thường Kiệt',
    fullName: 'Tất cả cơ sở gần bạn (2km)',
  ),
  CampusOption(
    id: 'cs1',
    shortLabel: 'Cơ sở 1 — Lý Thường Kiệt',
    fullName: 'Cơ sở 1 (Lý Thường Kiệt, Q.10)',
  ),
  CampusOption(
    id: 'cs2',
    shortLabel: 'Cơ sở 2 — Khu ĐHQG',
    fullName: 'Cơ sở 2 (Khu ĐHQG, Dĩ An)',
  ),
];

const List<ListingSummary> _sampleListings = <ListingSummary>[
  ListingSummary(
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
    freebieLabel: 'Tặng đề cương',
    sellerName: 'Hoàng Nam',
    sellerInitials: 'HN',
    sellerRating: 4.9,
    campusId: 'cs1',
    isFavorite: true,
    isCachedOffline: true,
  ),
  ListingSummary(
    id: 'bk-mt2013-02',
    courseCode: 'MT2013',
    title: 'Giáo trình Xác suất Thống kê',
    coverShortTitle: 'Xác suất Thống kê',
    coverSubtitle: 'Khoa KHUD',
    paletteName: 'mint',
    mode: ListingExchangeMode.swap,
    priceVnd: 0,
    exchangeLabel: 'Nhận trao đổi',
    conditionPercent: 88,
    highlightLabel: 'Ít đánh dấu',
    freebieLabel: 'Tặng bộ đề',
    sellerName: 'Thu Hà',
    sellerInitials: 'TH',
    sellerRating: 4.8,
    campusId: 'cs1',
    isCachedOffline: false,
  ),
];

const List<CourseOption> _sampleCatalog = <CourseOption>[
  CourseOption(
    code: 'CO2003',
    name: 'Cấu trúc dữ liệu & Giải thuật',
    credits: 4,
    semesterLabel: 'Kỳ 2 (2026–2027)',
    matchedListingsCount: 12,
  ),
  CourseOption(
    code: 'MT2013',
    name: 'Xác suất & Thống kê',
    credits: 3,
    semesterLabel: 'Kỳ 2 (2026–2027)',
    matchedListingsCount: 8,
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

  group('Cụm 4 Standalone UI Matrix (Light/Dark, 390x844 & 360x780)', () {
    final configs = <({String themeName, bool isDark, Size viewport})>[
      (themeName: 'Light', isDark: false, viewport: const Size(390, 844)),
      (themeName: 'Light', isDark: false, viewport: const Size(360, 780)),
      (themeName: 'Dark', isDark: true, viewport: const Size(390, 844)),
      (themeName: 'Dark', isDark: true, viewport: const Size(360, 780)),
    ];

    for (final cfg in configs) {
      testWidgets(
        'renders 03-01, 03-04, 03-05, 03-06, 03-08 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          // 03-05 Skeleton (CLS=0).
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: Scaffold(
                body: HomeExplorePage(
                  filter: const DiscoveryFilter(),
                  feedResult: const DiscoveryFeedResult(
                    items: <ListingSummary>[],
                    totalCampusBooks: 0,
                    nextSemesterMatchCount: 0,
                  ),
                  favoriteIds: const <String>{},
                  subscribedAlerts: const <String>{},
                  isLoading: true,
                  isOffline: false,
                  isVerifiedStudent: false,
                  isIdCardPending24h: false,
                  onScrollOffsetChanged: (_) {},
                  onOpenSearchFilter: () {},
                  onQuickModeSelected: (_) {},
                  onToggleCondition85: () {},
                  onToggleFreebie: () {},
                  onRetryFeed: () {},
                  onOpenNextSemesterTab: () {},
                  onListingTap: (_) {},
                  onFavoriteTap: (_) {},
                  onSubscribeCourseAlert: () {},
                  onClearAllFilters: () {},
                  onRemoveSingleChip: (_) {},
                  onSelectSuggestedCourse: (_) {},
                  onPostFirstBook: () {},
                  onInviteClassmates: () {},
                  onVerifyStudentTap: () {},
                  onOpenGate403Demo: () {},
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 120));
          expect(tester.takeException(), isNull);

          // 03-01 Explore Feed + Partial Banner Error (ST-07) & 03-08 Offline.
          for (final offline in <bool>[false, true]) {
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: cfg.isDark,
                child: Scaffold(
                  body: HomeExplorePage(
                    filter: const DiscoveryFilter(),
                    feedResult: DiscoveryFeedResult(
                      items: _sampleListings,
                      totalCampusBooks: 2,
                      nextSemesterMatchCount: 2,
                      hasPartialBannerError: !offline,
                      isFromOfflineCache: offline,
                    ),
                    favoriteIds: const <String>{'bk-co2003-01'},
                    subscribedAlerts: const <String>{},
                    isLoading: false,
                    isOffline: offline,
                    isVerifiedStudent: true,
                    isIdCardPending24h: false,
                    onScrollOffsetChanged: (_) {},
                    onOpenSearchFilter: () {},
                    onQuickModeSelected: (_) {},
                    onToggleCondition85: () {},
                    onToggleFreebie: () {},
                    onRetryFeed: () {},
                    onOpenNextSemesterTab: () {},
                    onListingTap: (_) {},
                    onFavoriteTap: (_) {},
                    onSubscribeCourseAlert: () {},
                    onClearAllFilters: () {},
                    onRemoveSingleChip: (_) {},
                    onSelectSuggestedCourse: (_) {},
                    onPostFirstBook: () {},
                    onInviteClassmates: () {},
                    onVerifyStudentTap: () {},
                    onOpenGate403Demo: () {},
                  ),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 450));
            expect(tester.takeException(), isNull);
          }

          // 03-06 New Campus Empty & 03-04 Search Empty Notify.
          for (final newEmpty in <bool>[true, false]) {
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: cfg.isDark,
                child: Scaffold(
                  body: HomeExplorePage(
                    filter: newEmpty
                        ? const DiscoveryFilter()
                        : const DiscoveryFilter(query: 'MT3011'),
                    feedResult: DiscoveryFeedResult(
                      items: const <ListingSummary>[],
                      totalCampusBooks: newEmpty ? 0 : 2,
                      nextSemesterMatchCount: 0,
                      isNewCampusEmpty: newEmpty,
                    ),
                    favoriteIds: const <String>{},
                    subscribedAlerts: const <String>{},
                    isLoading: false,
                    isOffline: false,
                    isVerifiedStudent: false,
                    isIdCardPending24h: false,
                    onScrollOffsetChanged: (_) {},
                    onOpenSearchFilter: () {},
                    onQuickModeSelected: (_) {},
                    onToggleCondition85: () {},
                    onToggleFreebie: () {},
                    onRetryFeed: () {},
                    onOpenNextSemesterTab: () {},
                    onListingTap: (_) {},
                    onFavoriteTap: (_) {},
                    onSubscribeCourseAlert: () {},
                    onClearAllFilters: () {},
                    onRemoveSingleChip: (_) {},
                    onSelectSuggestedCourse: (_) {},
                    onPostFirstBook: () {},
                    onInviteClassmates: () {},
                    onVerifyStudentTap: () {},
                    onOpenGate403Demo: () {},
                  ),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 260));
            expect(tester.takeException(), isNull);
          }
        },
      );

      testWidgets(
        'renders 03-03, 03-07, 07-07 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          // 03-07 Empty courses -> 03-03 Grouped Recommendations.
          for (final emptyCourses in <bool>[true, false]) {
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: cfg.isDark,
                child: Scaffold(
                  body: NextSemesterRecommendationsPage(
                    selectedCourseCodes:
                        emptyCourses ? const <String>[] : const <String>['CO2003'],
                    courseGroups: emptyCourses
                        ? const <NextSemesterCourseGroup>[]
                        : const <NextSemesterCourseGroup>[
                            NextSemesterCourseGroup(
                              courseCode: 'CO2003',
                              courseName: 'Cấu trúc dữ liệu & Giải thuật',
                              listings: <ListingSummary>[
                                ListingSummary(
                                  id: 'bk-co2003-01',
                                  courseCode: 'CO2003',
                                  title: 'Giáo trình Cấu trúc dữ liệu',
                                  coverShortTitle: 'CTDL',
                                  coverSubtitle: 'HCMUT',
                                  paletteName: 'blue',
                                  mode: ListingExchangeMode.sell,
                                  priceVnd: 45000,
                                  conditionPercent: 92,
                                  highlightLabel: 'Ít đánh dấu',
                                  sellerName: 'Hoàng Nam',
                                  sellerInitials: 'HN',
                                  sellerRating: 4.9,
                                  campusId: 'cs1',
                                ),
                              ],
                            ),
                          ],
                    onOpenCourseSettings: () {},
                    onBrowseAllBooks: () {},
                    onAskListing: (_) {},
                    onListingTap: (_) {},
                  ),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 450));
            expect(tester.takeException(), isNull);
          }

          // 07-07 Settings.
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: NextSemesterCoursesSettingsPage(
                settings: const NextSemesterSettings(),
                catalog: _sampleCatalog,
                onBack: () {},
                onAddCourseCode: (_) {},
                onRemoveCourseCode: (_) {},
                onRestoreCourseCode: (_, _) {},
                onToggleAutoNotify: (_) {},
                onToggleFreebieNotify: (_) {},
                onSave: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      '03-02 SearchFilterSheet renders and updates live Confirm-by-preview cleanly',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(360, 780));
        DiscoveryFilter? applied;

        await tester.pumpWidget(
          _wrapStandalone(
            isDark: false,
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: UniBookButton(
                    label: 'Open Filter',
                    onPressed: () {
                      SearchFilterSheet.show(
                        context,
                        initialFilter: const DiscoveryFilter(),
                        campuses: _sampleCampuses,
                        onPreviewCount: (f) async =>
                            f.mode == ListingExchangeMode.freebie ? 1 : 6,
                      ).then((value) => applied = value);
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Filter'));
        await tester.pumpAndSettle();
        expect(find.text('Áp dụng (6 kết quả)'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('filter_mode_freebie')));
        await tester.pumpAndSettle();
        expect(find.text('Áp dụng (1 kết quả)'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('filter_apply_button')));
        await tester.pumpAndSettle();
        expect(applied?.mode, ListingExchangeMode.freebie);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Cụm 4 Anti-Stuck, NAV-05 & Mock Flow Integration (M-DISC-01..04, M-PROF-05)', () {
    testWidgets(
      '03-02 Confirm-by-preview -> 03-04 empty notify + 8s Undo -> RB-01 clear -> NAV-05 scroll retention',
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
              child: const UniBookApp(initialLocation: AppRoutes.home),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeExplorePage), findsOneWidget);
        expect(find.text('6 giáo trình phù hợp'), findsOneWidget);

        // Scroll down & open book detail -> verify NAV-05 retains scrollOffset on Back.
        await tester.drag(
          find.byKey(const ValueKey<String>('home_explore_scroll_view')),
          const Offset(0, -180),
        );
        await tester.pumpAndSettle();
        final savedOffset =
            container.read(discoveryControllerProvider).scrollOffset;
        expect(savedOffset, greaterThan(0));

        await tester.tap(
          find.byKey(const ValueKey<String>('explore_book_card_bk-co2003-01')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('book_detail_back_explore_button')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('book_detail_back_explore_button')),
        );
        await tester.pumpAndSettle();
        expect(
          container.read(discoveryControllerProvider).scrollOffset,
          closeTo(savedOffset, 4.0),
        );

        // Scroll back to top so search bar is visible, then open 03-02 Search/Filter Sheet -> enter 'MT3011' -> 0 kết quả -> 03-04.
        await tester.drag(
          find.byKey(const ValueKey<String>('home_explore_scroll_view')),
          const Offset(0, 320),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('explore_search_bar_trigger')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey<String>('filter_sheet_search_field')),
            matching: find.byType(TextField),
          ),
          'MT3011',
        );
        await tester.pumpAndSettle();
        expect(find.text('Áp dụng (0 kết quả)'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('filter_apply_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('discovery_search_empty_notify')),
          findsOneWidget,
        );

        // Subscribe alert (M-DISC-04) + Undo 8s (RB-02).
        await tester.tap(find.text('Nhận thông báo khi có sách'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          container.read(discoveryControllerProvider).subscribedAlerts,
          contains('MT3011'),
        );
        expect(find.text('Hoàn tác'), findsOneWidget);

        await tester.tap(find.text('Hoàn tác'));
        await tester.pumpAndSettle();
        expect(
          container.read(discoveryControllerProvider).subscribedAlerts,
          isNot(contains('MT3011')),
        );

        // RB-01 Clear all filters restores full feed.
        await tester.tap(find.text('Xóa toàn bộ bộ lọc'));
        await tester.pumpAndSettle();
        expect(find.text('6 giáo trình phù hợp'), findsOneWidget);
      },
    );

    testWidgets(
      'Optimistic favorite rollback on Offline & 03-08 Offline Cache bright/dimmed items',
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
              child: const UniBookApp(initialLocation: AppRoutes.home),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Simulate offline -> favorite rolls back automatically (RB-06) + 03-08 renders.
        container.read(mockEnvProvider.notifier).setSimulateOffline(true);
        final cardFinder = find.byKey(
          const ValueKey<String>('explore_book_card_bk-mt2013-02'),
        );
        final heartFinder = find.descendant(
          of: cardFinder,
          matching: find.bySemanticsLabel('Lưu vào yêu thích'),
        );
        await tester.tap(heartFinder);
        await tester.pumpAndSettle();
        expect(
          container.read(discoveryControllerProvider).favoriteIds,
          isNot(contains('bk-mt2013-02')),
        );

        // Reload feed offline -> 03-08 banner & 2 cached items.
        await container
            .read(discoveryControllerProvider.notifier)
            .loadExploreFeed();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('discovery_offline_banner')),
          findsOneWidget,
        );
        expect(find.text('2 giáo trình sẵn sàng xem offline'), findsOneWidget);
      },
    );

    testWidgets(
      '03-03 -> 07-07 add/remove course with Undo 8s -> 03-07 Empty -> M-PROF-05 updates Tab 2',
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
              child: const UniBookApp(initialLocation: AppRoutes.home),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Switch to Tab 2 (03-03 Next Semester).
        await tester.tap(find.text('Gợi ý kỳ tới'));
        await tester.pumpAndSettle();
        expect(find.byType(NextSemesterRecommendationsPage), findsOneWidget);

        // Open 07-07 Course Settings.
        await tester.tap(
          find.byKey(const ValueKey<String>('next_semester_edit_courses_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(NextSemesterCoursesSettingsPage), findsOneWidget);

        // Remove all selected courses; test Undo 8s on last removal then remove again.
        final initialCodes = List<String>.from(
          container.read(discoveryControllerProvider).settings.courseCodes,
        );
        for (final code in initialCodes) {
          await tester.tap(
            find.byKey(ValueKey<String>('selected_course_chip_$code')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
        }
        // Let snackbar timer finish cleanly or tap Undo and re-remove cleanly.
        expect(find.text('Hoàn tác'), findsOneWidget);
        await tester.pump(const Duration(seconds: 9));

        // Save empty course list -> 03-07 NoNextSemesterCoursesEmptyView.
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_save_courses_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('discovery_no_courses_empty')),
          findsOneWidget,
        );

        // Re-open 07-07 from 03-07 CTA, add CO2003, save -> 03-03 shows group!
        await tester.tap(find.text('Chọn môn học kỳ tới'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('catalog_course_chip_CO2003')),
        );
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_save_courses_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Đang theo dõi 1 môn học kỳ tới'), findsOneWidget);
        expect(find.text('CO2003'), findsWidgets);
      },
    );
  });
}
