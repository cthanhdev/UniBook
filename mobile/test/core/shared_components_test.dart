import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/dev/components_showcase_page.dart';

Widget _wrapWithTheme({
  required ThemeData theme,
  required Widget child,
  bool disableAnimations = false,
}) {
  return ProviderScope(
    child: MaterialApp(
      theme: theme,
      home: MediaQuery(
        data: MediaQueryData(
          disableAnimations: disableAnimations,
        ),
        child: Scaffold(
          body: child,
        ),
      ),
    ),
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

  group('All 18 shared components render in Light & Dark at 390x844 and 360x780', () {
    final themes = <({String name, ThemeData Function() buildTheme})>[
      (name: 'Light', buildTheme: UniBookTheme.light),
      (name: 'Dark', buildTheme: UniBookTheme.dark),
    ];
    const viewports = <Size>[Size(390, 844), Size(360, 780)];

    for (final themeEntry in themes) {
      for (final viewport in viewports) {
        testWidgets(
          'renders all 18 primitives (${themeEntry.name}, ${viewport.width.toInt()}x${viewport.height.toInt()}) without overflow',
          (WidgetTester tester) async {
            await setViewport(tester, viewport);

            await tester.pumpWidget(
              _wrapWithTheme(
                theme: themeEntry.buildTheme(),
                disableAnimations: true,
                child: UniBookScaffold(
                  ambientGlow: true,
                  topBar: UniBookTopBar.home(
                    campusLabel: 'ĐH Bách Khoa',
                    hasUnreadNotifications: true,
                    onCampusTap: () {},
                    onNotificationTap: () {},
                  ),
                  bottomBar: UniBookStickyBottomBar.actions(
                    enableBlur: false,
                    secondary: UniBookButton(
                      label: 'Đổi sách',
                      variant: UniBookButtonVariant.secondary,
                      onPressed: () {},
                    ),
                    primary: UniBookButton(
                      label: 'Mua ngay',
                      onPressed: () {},
                    ),
                  ),
                  bottomNavigationBar: UniBookBottomNav5Tab(
                    currentIndex: 0,
                    unreadCount: 4,
                    hasNextSemesterDot: true,
                    enableBlur: false,
                    onTabSelected: (_) {},
                  ),
                  body: ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      // 1-2. Logo & Icons
                      const Row(
                        children: <Widget>[
                          UniBookLogo(size: UniBookLogoSize.header36),
                          SizedBox(width: 8),
                          UniBookLogo(size: UniBookLogoSize.hero80),
                          SizedBox(width: 8),
                          UniBookLogo(size: UniBookLogoSize.splash96),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Wrap(
                        spacing: 8,
                        children: <Widget>[
                          UniBookIcon('explore', size: 20),
                          UniBookIcon('shield-anti-scam', size: 22, semantic: true),
                          UniBookIcon('verified-student', size: 22, semantic: true),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // 3-4. Back button & subpage / tabTitle top bars
                      Row(
                        children: <Widget>[
                          UniBookBackButton(onPressed: () {}),
                          const SizedBox(width: 8),
                          UniBookBackButton.close(onPressed: () {}),
                        ],
                      ),
                      UniBookTopBar.subpage(
                        title: 'Chi tiết giáo trình',
                        onBack: () {},
                      ),
                      const UniBookTopBar.tabTitle(
                        title: 'Gian hàng',
                        centerTitle: false,
                      ),
                      const SizedBox(height: 12),

                      // 7-8. Buttons & Sticky singleCta
                      UniBookButton(label: 'Primary', onPressed: () {}),
                      const SizedBox(height: 6),
                      UniBookButton(
                        label: 'Secondary',
                        variant: UniBookButtonVariant.secondary,
                        onPressed: () {},
                      ),
                      const SizedBox(height: 6),
                      UniBookButton(
                        label: 'Outline',
                        variant: UniBookButtonVariant.outline,
                        onPressed: () {},
                      ),
                      const SizedBox(height: 6),
                      UniBookButton(
                        label: 'Destructive',
                        variant: UniBookButtonVariant.destructive,
                        onPressed: () {},
                      ),
                      const SizedBox(height: 6),
                      UniBookStickyBottomBar.singleCta(
                        enableBlur: false,
                        helperText: 'Chỉ giao dịch trực tiếp tại trường',
                        button: UniBookButton(label: 'Xác nhận', onPressed: () {}),
                      ),
                      const SizedBox(height: 12),

                      // 9-13. Inputs, SearchBar, FilterChip, SegmentedTabs, CheckboxTile
                      const UniBookTextField(
                        label: 'Mã môn học',
                        isRequired: true,
                        hintText: 'CO2003',
                        helperText: 'Nhập mã môn học',
                      ),
                      const SizedBox(height: 8),
                      const UniBookTextField(
                        label: 'Email sinh viên',
                        isRequired: true,
                        errorText: 'Phải dùng email .edu.vn',
                      ),
                      const SizedBox(height: 8),
                      const UniBookSearchBar(activeFilterCount: 2),
                      const SizedBox(height: 8),
                      UniBookSearchBar.trigger(onTap: () {}, onFilterTap: () {}),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: <Widget>[
                          UniBookFilterChip(
                            label: 'Gần cơ sở',
                            count: 5,
                            selected: true,
                            onTap: () {},
                          ),
                          UniBookFilterChip(
                            label: 'Đổi 1-1',
                            selected: false,
                            onTap: () {},
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      UniBookSegmentedTabs.segmented(
                        selectedIndex: 0,
                        items: const <UniBookTabItem>[
                          UniBookTabItem(label: 'Bán lại', count: 3),
                          UniBookTabItem(label: 'Trao đổi', count: 2),
                        ],
                        onChanged: (_) {},
                      ),
                      const SizedBox(height: 8),
                      UniBookSegmentedTabs.scrollablePills(
                        selectedIndex: 1,
                        items: const <UniBookTabItem>[
                          UniBookTabItem(label: 'Đang bán', count: 5),
                          UniBookTabItem(label: 'Thùng rác', count: 1),
                        ],
                        onChanged: (_) {},
                      ),
                      const SizedBox(height: 8),
                      UniBookCheckboxTile(
                        value: true,
                        label: 'Xác nhận giao dịch tại trường',
                        subtitle: 'Không chuyển khoản trước',
                        onChanged: (_) {},
                      ),
                      const SizedBox(height: 12),

                      // 14-17. Book Covers, Badges, SellerRow, Textbook Cards
                      const Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          UniBookBookCover(
                            courseCode: 'CO2003',
                            shortTitle: 'Cấu trúc Dữ liệu',
                            paletteName: 'blue',
                            size: UniBookBookCoverSize.hero,
                          ),
                          UniBookBookCover(
                            courseCode: 'MT1005',
                            shortTitle: 'Giải tích 2',
                            paletteName: 'mint',
                            size: UniBookBookCoverSize.list,
                          ),
                          UniBookBookCover(
                            courseCode: 'PH1003',
                            paletteName: 'peach',
                            size: UniBookBookCoverSize.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          UniBookBadge.courseCode('CO2003'),
                          UniBookBadge.condition(92),
                          UniBookBadge.highlight('Highlight ít'),
                          UniBookBadge.freebie('Tặng đề cương'),
                          UniBookBadge.swap('Đổi 1-1'),
                          UniBookBadge.verifiedStudent('SV .edu.vn'),
                          UniBookBadge.rating(4.9),
                          UniBookBadge.alert('Cảnh báo'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const UniBookSellerRow(
                        displayName: 'Nguyễn Minh Khoa',
                        isVerified: true,
                        rating: 4.9,
                        variant: UniBookSellerRowVariant.detailed,
                        campusBadgeLabel: 'KTX Khu A',
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: UniBookTextbookGridCard(
                              courseCode: 'CO2003',
                              title: 'Cấu trúc Dữ liệu và Giải thuật',
                              priceLabel: '65.000đ',
                              badges: <Widget>[UniBookBadge.condition(90)],
                              sellerName: 'Minh Khoa',
                              isSellerVerified: true,
                              sellerRating: 4.9,
                              onFavoriteTap: () {},
                              onTap: () {},
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: UniBookTextbookGridCard(
                              courseCode: 'MT1005',
                              title: 'Giải tích 2',
                              paletteName: 'mint',
                              isExchange: true,
                              priceLabel: 'Đổi Đại số',
                              sellerName: 'Thảo Vy',
                              onFavoriteTap: () {},
                              onTap: () {},
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      UniBookTextbookListCard(
                        courseCode: 'PH1003',
                        title: 'Vật lý đại cương A1',
                        paletteName: 'peach',
                        priceLabel: '45.000đ',
                        conditionPercent: 85,
                        badges: <Widget>[UniBookBadge.highlight('Ít ghi chú')],
                      ),
                      const SizedBox(height: 12),

                      // 18. Feedback, Alert Banners, Skeleton, EmptyState, MenuListCard
                      UniBookAlertBanner.antiScamLevel3(
                        message: 'Không chuyển khoản đặt cọc.',
                        primaryAction: UniBookBannerAction(
                          label: 'Gặp tại trường',
                          isPrimary: true,
                          onPressed: () {},
                        ),
                      ),
                      const SizedBox(height: 8),
                      UniBookAlertBanner.infoRetention(
                        message: 'Lưu giữ 30 ngày trong thùng rác.',
                      ),
                      const SizedBox(height: 8),
                      UniBookAlertBanner.offline(onRetry: () {}),
                      const SizedBox(height: 8),
                      UniBookAlertBanner.partialError(
                        message: 'Lỗi tải gợi ý kỳ tới.',
                        onRetry: () {},
                      ),
                      const SizedBox(height: 8),
                      const UniBookSkeletonCard(),
                      const SizedBox(height: 8),
                      UniBookEmptyState(
                        headline: 'Chưa có sách',
                        body: 'Thử đổi bộ lọc tìm kiếm.',
                        primaryLabel: 'Khám phá',
                        onPrimaryPressed: () {},
                      ),
                      const SizedBox(height: 8),
                      UniBookMenuListCard(
                        items: <UniBookMenuListItem>[
                          UniBookMenuListItem(
                            iconName: 'storefront',
                            title: 'Gian hàng của tôi',
                            badge: '8',
                            onTap: () {},
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const UniBookUndoSnackbar(
                        message: 'Đã xóa sách',
                        subtitle: 'Lưu 30 ngày',
                        remainingSeconds: 8,
                      ),
                      const SizedBox(height: 8),
                      const UniBookBottomSheet(
                        title: 'Bộ lọc',
                        child: Text('Nội dung sheet'),
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          'renders ComponentsShowcasePage cleanly (${themeEntry.name}, ${viewport.width.toInt()}x${viewport.height.toInt()})',
          (WidgetTester tester) async {
            await setViewport(tester, viewport);

            await tester.pumpWidget(
              ProviderScope(
                child: MaterialApp(
                  theme: themeEntry.buildTheme(),
                  home: const MediaQuery(
                    data: MediaQueryData(disableAnimations: true),
                    child: ComponentsShowcasePage(),
                  ),
                ),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 250));
            expect(tester.takeException(), isNull);

            // Scroll through the showcase list so lazy items also build cleanly.
            // Uses bounded pump() instead of pumpAndSettle() because the showcase
            // includes an infinite CircularProgressIndicator (isLoading: true).
            final listView = find.byType(ListView);
            for (var i = 0; i < 6; i++) {
              await tester.drag(listView, const Offset(0, -450));
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 250));
              expect(tester.takeException(), isNull);
            }
          },
        );
      }
    }
  });

  group('Touch target RenderBox guardrails (>= 44x44 / 48x48)', () {
    testWidgets(
      'verifies minimum touch target sizes across interactive controls',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          _wrapWithTheme(
            theme: UniBookTheme.light(),
            disableAnimations: true,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  UniBookBackButton(onPressed: () {}),
                  const SizedBox(height: 8),
                  UniBookButton(
                    label: 'Primary CTA',
                    expanded: false,
                    onPressed: () {},
                  ),
                  const SizedBox(height: 8),
                  UniBookButton(
                    label: 'Xóa',
                    variant: UniBookButtonVariant.destructive,
                    expanded: false,
                    onPressed: () {},
                  ),
                  const SizedBox(height: 8),
                  UniBookFilterChip(
                    label: 'Lọc',
                    selected: false,
                    onTap: () {},
                  ),
                  const SizedBox(height: 8),
                  UniBookCheckboxTile(
                    value: false,
                    label: 'Đồng ý',
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 180,
                    child: UniBookTextbookGridCard(
                      courseCode: 'CO2003',
                      title: 'Cấu trúc dữ liệu',
                      onFavoriteTap: () {},
                    ),
                  ),
                  const SizedBox(height: 8),
                  const UniBookUndoSnackbar(
                    message: 'Đã xóa sách',
                    remainingSeconds: 8,
                  ),
                  const SizedBox(height: 24),
                  UniBookBottomNav5Tab(
                    currentIndex: 0,
                    enableBlur: false,
                    onTabSelected: (_) {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. UniBookBackButton >= 48x48
        final backSize = tester.getSize(find.byType(UniBookBackButton));
        expect(backSize.width, greaterThanOrEqualTo(48));
        expect(backSize.height, greaterThanOrEqualTo(48));

        // 2. UniBookButton (Primary & Destructive) >= 48x48
        final buttonFinders = find.byType(UniBookButton);
        expect(buttonFinders, findsNWidgets(2));
        for (var i = 0; i < 2; i++) {
          final size = tester.getSize(buttonFinders.at(i));
          expect(size.width, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(48));
        }

        // 3. UniBookFilterChip >= 44x44
        final chipSize = tester.getSize(find.byType(UniBookFilterChip));
        expect(chipSize.width, greaterThanOrEqualTo(44));
        expect(chipSize.height, greaterThanOrEqualTo(44));

        // 4. UniBookCheckboxTile >= 48 height
        final checkboxSize = tester.getSize(find.byType(UniBookCheckboxTile));
        expect(checkboxSize.width, greaterThanOrEqualTo(48));
        expect(checkboxSize.height, greaterThanOrEqualTo(48));

        // 5. UniBookBottomNav5Tab center '+' button >= 48x48
        final centerPlusFinder = find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Đăng sách',
        );
        expect(centerPlusFinder, findsOneWidget);
        final centerPlusSize = tester.getSize(centerPlusFinder);
        expect(centerPlusSize.width, greaterThanOrEqualTo(48));
        expect(centerPlusSize.height, greaterThanOrEqualTo(48));

        // 6. Textbook favorite button >= 44x44
        final favFinder = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Lưu vào yêu thích',
        );
        expect(favFinder, findsOneWidget);
        final favSize = tester.getSize(favFinder);
        expect(favSize.width, greaterThanOrEqualTo(44));
        expect(favSize.height, greaterThanOrEqualTo(44));

        // 7. UniBookUndoSnackbar "Hoàn tác" button >= 44x44
        final undoButtonFinder = find.ancestor(
          of: find.text('Hoàn tác'),
          matching: find.byType(InkWell),
        );
        expect(undoButtonFinder, findsOneWidget);
        final undoSize = tester.getSize(undoButtonFinder);
        expect(undoSize.width, greaterThanOrEqualTo(44));
        expect(undoSize.height, greaterThanOrEqualTo(44));
      },
    );
  });

  group('Behavioral guardrails', () {
    testWidgets(
      'UniBookButton isLoading: true disables tap and async callback locks single-flight (FLOW-12)',
      (WidgetTester tester) async {
        var loadingTapCount = 0;
        var asyncTapCount = 0;
        final completer = Completer<void>();

        await tester.pumpWidget(
          _wrapWithTheme(
            theme: UniBookTheme.light(),
            disableAnimations: true,
            child: Column(
              children: <Widget>[
                UniBookButton(
                  label: 'Đang tải',
                  isLoading: true,
                  onPressed: () {
                    loadingTapCount++;
                  },
                ),
                const SizedBox(height: 12),
                UniBookButton(
                  label: 'Gửi',
                  onPressed: () {
                    asyncTapCount++;
                    return completer.future;
                  },
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.tap(find.byType(UniBookButton).first);
        await tester.pump();
        expect(loadingTapCount, 0);

        // Double-tap async button before Future resolves: only 1 invocation allowed.
        final asyncButtonFinder = find.byType(UniBookButton).last;
        await tester.tap(asyncButtonFinder);
        await tester.pump();
        await tester.tap(asyncButtonFinder);
        await tester.pump();
        expect(asyncTapCount, 1);
        expect(find.byType(CircularProgressIndicator), findsNWidgets(2));

        // Complete future and verify lock releases.
        completer.complete();
        await tester.pump();
        await tester.tap(asyncButtonFinder);
        await tester.pump();
        expect(asyncTapCount, 2);
      },
    );

    testWidgets(
      'UniBookUndoSnackbar displays 08s countdown with tabularNums, ticks, and triggers onUndo',
      (WidgetTester tester) async {
        var undoCount = 0;

        await tester.pumpWidget(
          _wrapWithTheme(
            theme: UniBookTheme.light(),
            disableAnimations: true,
            child: Builder(
              builder: (context) => UniBookButton(
                label: 'Mở snackbar',
                onPressed: () {
                  UniBookUndoSnackbar.show(
                    context,
                    message: "Đã chuyển 'Giải tích 2' vào thùng rác",
                    subtitle: 'Lưu giữ 30 ngày',
                    onUndo: () => undoCount++,
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Mở snackbar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final countdownFinder = find.text('Tự ẩn sau 08s');
        expect(countdownFinder, findsOneWidget);
        final countdownText = tester.widget<Text>(countdownFinder);
        expect(
          countdownText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Tự ẩn sau 07s'), findsOneWidget);

        await tester.tap(find.text('Hoàn tác'));
        await tester.pumpAndSettle();
        expect(undoCount, 1);
        expect(find.byType(UniBookUndoSnackbar), findsNothing);
      },
    );

    testWidgets(
      'UniBookBottomSheet.show opens and closes cleanly on close X button and scrim tap',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          _wrapWithTheme(
            theme: UniBookTheme.light(),
            disableAnimations: true,
            child: Builder(
              builder: (context) => UniBookButton(
                label: 'Mở Sheet',
                onPressed: () {
                  UniBookBottomSheet.show<void>(
                    context: context,
                    title: 'Bộ lọc nâng cao',
                    builder: (_) => const Text('Nội dung bộ lọc'),
                  );
                },
              ),
            ),
          ),
        );

        // 1. Open and close via close X button.
        await tester.tap(find.text('Mở Sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Bộ lọc nâng cao'), findsOneWidget);
        expect(find.text('Nội dung bộ lọc'), findsOneWidget);

        final closeFinder = find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Đóng',
        );
        expect(closeFinder, findsOneWidget);
        expect(tester.getSize(closeFinder).width, greaterThanOrEqualTo(44));
        expect(tester.getSize(closeFinder).height, greaterThanOrEqualTo(44));

        await tester.tap(closeFinder);
        await tester.pumpAndSettle();
        expect(find.text('Nội dung bộ lọc'), findsNothing);

        // 2. Open again and close via scrim tap at top of viewport.
        await tester.tap(find.text('Mở Sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Nội dung bộ lọc'), findsOneWidget);

        await tester.tapAt(const Offset(195, 40));
        await tester.pumpAndSettle();
        expect(find.text('Nội dung bộ lọc'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
