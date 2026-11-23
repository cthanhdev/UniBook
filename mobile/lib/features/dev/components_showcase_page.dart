import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../core/core.dart';

/// Developer showcase rendering all 18 UniBook Shared UI Components in both
/// Light and Dark modes without overflow at `390x844` and `360x780`.
class ComponentsShowcasePage extends ConsumerStatefulWidget {
  /// Creates [ComponentsShowcasePage].
  const ComponentsShowcasePage({super.key});

  @override
  ConsumerState<ComponentsShowcasePage> createState() =>
      _ComponentsShowcasePageState();
}

class _ComponentsShowcasePageState
    extends ConsumerState<ComponentsShowcasePage> {
  int _bottomNavIndex = 0;
  int _segmentedIndex = 0;
  int _pillTabIndex = 0;
  bool _filterNearCampus = true;
  bool _filterExchange = false;
  bool _filterHighlight = true;
  bool _checkboxConfirmed = false;
  bool _gridFavFirst = true;
  bool _gridFavSecond = false;
  String? _statusFeedback;

  late final TextEditingController _normalFieldController;
  late final TextEditingController _errorFieldController;
  late final TextEditingController _searchController;

  static const List<({String id, String label})> _semanticIcons =
      <({String id, String label})>[
    (id: 'shield-anti-scam', label: 'Anti-Scam'),
    (id: 'verified-student', label: 'SV .edu.vn'),
    (id: 'bundled-freebie', label: 'Tặng kèm'),
    (id: 'highlight-inspector', label: 'Soi 1.5x'),
    (id: 'swap-1on1', label: 'Đổi 1-1'),
    (id: 'campus-meetup', label: 'Điểm hẹn'),
  ];

  static const List<String> _uiIconNames = <String>[
    'explore',
    'menu_book',
    'verified_user',
    'notifications',
    'favorite',
    'swap_horiz',
    'cloud_off',
    'warning',
  ];

  @override
  void initState() {
    super.initState();
    _normalFieldController = TextEditingController(text: 'CO2003');
    _errorFieldController = TextEditingController(text: 'user@gmail.com');
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _normalFieldController.dispose();
    _errorFieldController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _setFeedback(String message) {
    setState(() {
      _statusFeedback = message;
    });
  }

  void _openSampleBottomSheet() {
    UniBookBottomSheet.show<void>(
      context: context,
      title: 'Bộ lọc sách giáo trình',
      subtitle: 'Tùy chỉnh cơ sở và tình trạng sách trước khi tìm.',
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            UniBookAlertBanner.infoRetention(
              message:
                  'Tin đăng chỉ hiển thị cho sinh viên cùng trường đã xác minh .edu.vn.',
            ),
            const SizedBox(height: 16),
            UniBookButton(
              label: 'Áp dụng bộ lọc',
              leadingIcon: 'check',
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _setFeedback('Đã đóng Bottom Sheet bộ lọc.');
              },
            ),
          ],
        );
      },
    );
  }

  void _openUndoSnackbar() {
    UniBookUndoSnackbar.show(
      context,
      message: "Đã chuyển 'Giải tích 2 (MT1005)' vào thùng rác",
      subtitle: 'Lưu giữ 30 ngày',
      duration: UniBookUndoSnackbar.defaultDuration,
      bottomMargin: UniBookSpacing.bottomNavHeight + 12,
      onUndo: () {
        if (mounted) {
          _setFeedback('Đã hoàn tác xóa sách MT1005.');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;
    final isDark = context.isDarkMode;
    final bottomReserve =
        MediaQuery.paddingOf(context).bottom + UniBookSpacing.bottomNavHeight + 24;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.tabTitle(
        title: 'UniBook UI Kit',
        centerTitle: false,
        frosted: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const UniBookIcon(
              'verified-student',
              size: 22,
              semantic: true,
              semanticsLabel: 'Huy hiệu sinh viên đã xác minh',
            ),
            const SizedBox(width: 4),
            _ThemeToggleButton(
              isDark: isDark,
              onPressed: () {
                ref
                    .read(themeModeProvider.notifier)
                    .toggle(Theme.of(context).brightness);
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: UniBookBottomNav5Tab(
        currentIndex: _bottomNavIndex,
        unreadCount: 3,
        hasNextSemesterDot: true,
        onTabSelected: (index) {
          setState(() {
            _bottomNavIndex = index;
          });
          _setFeedback('Đã chọn tab #$index');
        },
        onPostPressed: () {
          setState(() {
            _bottomNavIndex = 2;
          });
          _setFeedback('Mở luồng Đăng sách (+)');
        },
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          16,
          UniBookSpacing.gutter,
          bottomReserve,
        ),
        children: <Widget>[
          _HeroStatusCard(
            isDark: isDark,
            activeTabIndex: _bottomNavIndex,
            statusFeedback: _statusFeedback,
          ),
          const SizedBox(height: 20),

          // -----------------------------------------------------------------
          // Layer 1: Brand Logos & Icons
          // -----------------------------------------------------------------
          const _SectionHeader(
            title: '1. Brand Logos & SVG Icons',
            subtitle: 'UniBookLogo (36/80/96) + UniBookIcon (UI & Semantic)',
          ),
          const SizedBox(height: 10),
          _ShowcaseSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    _LabeledItem(
                      label: 'header36',
                      child: UniBookLogo(size: UniBookLogoSize.header36),
                    ),
                    _LabeledItem(
                      label: 'hero80',
                      child: UniBookLogo(size: UniBookLogoSize.hero80),
                    ),
                    _LabeledItem(
                      label: 'splash96',
                      child: UniBookLogo(size: UniBookLogoSize.splash96),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'UI SVG Icons',
                  style: textTheme.badgeMetadata.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _uiIconNames
                      .map(
                        (name) => Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: tokens.surfaceSubtle,
                            borderRadius: UniBookRadius.inputBorderRadius,
                          ),
                          alignment: Alignment.center,
                          child: UniBookIcon(
                            name,
                            size: 20,
                            color: tokens.brandPrimary,
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Semantic SVG Icons (Fixed Palette)',
                  style: textTheme.badgeMetadata.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _semanticIcons
                      .map(
                        (item) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surfaceSubtle,
                            borderRadius: UniBookRadius.inputBorderRadius,
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              UniBookIcon(
                                item.id,
                                size: 20,
                                semantic: true,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                item.label,
                                style: textTheme.captionTimestamp.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // -----------------------------------------------------------------
          // Layer 2: Navigation Primitives
          // -----------------------------------------------------------------
          const _SectionHeader(
            title: '2. Navigation Primitives',
            subtitle: 'UniBookBackButton & UniBookTopBar variants',
          ),
          const SizedBox(height: 10),
          _ShowcaseSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    UniBookBackButton(
                      tooltip: 'Quay lại',
                      onPressed: () => _setFeedback('Nhấn UniBookBackButton'),
                    ),
                    const SizedBox(width: 12),
                    UniBookBackButton.close(
                      tooltip: 'Đóng',
                      onPressed: () =>
                          _setFeedback('Nhấn UniBookBackButton.close'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '44x44 visual • 48x48 tap target',
                        style: textTheme.captionTimestamp.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.surfaceSubtle,
                    borderRadius: UniBookRadius.inputBorderRadius,
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: UniBookTopBar.home(
                    campusLabel: 'ĐH Bách Khoa',
                    hasUnreadNotifications: true,
                    onCampusTap: () => _setFeedback('Chọn cơ sở ĐH Bách Khoa'),
                    onNotificationTap: () => _setFeedback('Mở thông báo'),
                  ),
                ),
                const SizedBox(height: 10),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.surfaceSubtle,
                    borderRadius: UniBookRadius.inputBorderRadius,
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: UniBookTopBar.subpage(
                    title: 'Chi tiết giáo trình',
                    onBack: () => _setFeedback('Quay lại từ Subpage TopBar'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // -----------------------------------------------------------------
          // Layer 3: Controls, Buttons & Inputs
          // -----------------------------------------------------------------
          const _SectionHeader(
            title: '3. Buttons & Sticky Action Bar',
            subtitle: 'UniBookButton variants + isLoading + UniBookStickyBottomBar',
          ),
          const SizedBox(height: 10),
          _ShowcaseSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                UniBookButton(
                  label: 'Primary • Nhắn tin mua sách',
                  leadingIcon: 'chat_bubble',
                  onPressed: () => _setFeedback('Primary CTA clicked'),
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  label: 'Secondary • Đề xuất đổi 1-1',
                  variant: UniBookButtonVariant.secondary,
                  leadingIcon: 'swap_horiz',
                  onPressed: () => _setFeedback('Secondary CTA clicked'),
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  label: 'Outline • Lưu vào danh sách',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'favorite',
                  onPressed: () => _setFeedback('Outline CTA clicked'),
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  label: 'Destructive • Xóa vĩnh viễn',
                  variant: UniBookButtonVariant.destructive,
                  leadingIcon: 'delete_forever',
                  onPressed: () => _setFeedback('Destructive CTA clicked'),
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  label: 'Đang xử lý',
                  isLoading: true,
                  onPressed: () => _setFeedback('Should not fire while loading'),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: UniBookRadius.inputBorderRadius,
                  child: UniBookStickyBottomBar.actions(
                    enableBlur: false,
                    secondary: UniBookButton(
                      label: 'Đổi sách',
                      variant: UniBookButtonVariant.secondary,
                      onPressed: () => _setFeedback('Sticky bar: Đổi sách'),
                    ),
                    primary: UniBookButton(
                      label: 'Mua ngay',
                      onPressed: () => _setFeedback('Sticky bar: Mua ngay'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const _SectionHeader(
            title: '4. Inputs, Chips, Tabs & Confirmation',
            subtitle:
                'UniBookTextField, SearchBar, FilterChip, SegmentedTabs, CheckboxTile',
          ),
          const SizedBox(height: 10),
          _ShowcaseSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                UniBookTextField(
                  label: 'Mã môn học',
                  isRequired: true,
                  controller: _normalFieldController,
                  prefixIconName: 'menu_book',
                  hintText: 'Ví dụ: CO2003',
                  helperText: 'Dùng để gợi ý giáo trình đúng kỳ tiếp theo.',
                ),
                const SizedBox(height: 14),
                UniBookTextField(
                  label: 'Email sinh viên (.edu.vn)',
                  isRequired: true,
                  controller: _errorFieldController,
                  prefixIconName: 'mail',
                  errorText: 'Vui lòng sử dụng email trường đuôi .edu.vn',
                ),
                const SizedBox(height: 16),
                UniBookSearchBar(
                  controller: _searchController,
                  activeFilterCount: 2,
                  onFilterTap: _openSampleBottomSheet,
                  onSubmitted: (query) => _setFeedback('Tìm kiếm: $query'),
                ),
                const SizedBox(height: 10),
                UniBookSearchBar.trigger(
                  hintText: 'Chạm để mở bộ lọc nhanh...',
                  activeFilterCount: 1,
                  onTap: _openSampleBottomSheet,
                  onFilterTap: _openSampleBottomSheet,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    UniBookFilterChip(
                      label: 'Gần cơ sở',
                      count: 14,
                      leadingIconName: 'location_on',
                      selected: _filterNearCampus,
                      onTap: () => setState(
                        () => _filterNearCampus = !_filterNearCampus,
                      ),
                    ),
                    UniBookFilterChip(
                      label: 'Đổi 1-1',
                      count: 6,
                      leadingIconName: 'swap_horiz',
                      selected: _filterExchange,
                      onTap: () => setState(
                        () => _filterExchange = !_filterExchange,
                      ),
                    ),
                    UniBookFilterChip(
                      label: 'Ít highlight',
                      selected: _filterHighlight,
                      onTap: () => setState(
                        () => _filterHighlight = !_filterHighlight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                UniBookSegmentedTabs.segmented(
                  selectedIndex: _segmentedIndex,
                  items: const <UniBookTabItem>[
                    UniBookTabItem(label: 'Bán lại', count: 12),
                    UniBookTabItem(label: 'Trao đổi', count: 5),
                    UniBookTabItem(label: 'Tặng miễn phí'),
                  ],
                  onChanged: (idx) => setState(() => _segmentedIndex = idx),
                ),
                const SizedBox(height: 12),
                UniBookSegmentedTabs.scrollablePills(
                  padding: EdgeInsets.zero,
                  selectedIndex: _pillTabIndex,
                  items: const <UniBookTabItem>[
                    UniBookTabItem(label: 'Đang hiển thị', count: 8),
                    UniBookTabItem(label: 'Đã bán', count: 4),
                    UniBookTabItem(
                      label: 'Thùng rác',
                      count: 2,
                      iconName: 'delete_outline',
                    ),
                  ],
                  onChanged: (idx) => setState(() => _pillTabIndex = idx),
                ),
                const SizedBox(height: 14),
                UniBookCheckboxTile(
                  value: _checkboxConfirmed,
                  label: 'Tôi xác nhận giao dịch trực tiếp tại khuôn viên trường',
                  subtitle: 'Không chuyển khoản đặt cọc trước khi nhận sách.',
                  onChanged: (val) =>
                      setState(() => _checkboxConfirmed = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // -----------------------------------------------------------------
          // Layer 4: Domain Display Primitives
          // -----------------------------------------------------------------
          const _SectionHeader(
            title: '5. Book Covers, Badges & Seller Rows',
            subtitle: 'UniBookBookCover (4 sizes + 4 palettes), UniBookBadge, UniBookSellerRow',
          ),
          const SizedBox(height: 10),
          _ShowcaseSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 10,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: const <Widget>[
                    _LabeledItem(
                      label: 'hero (blue)',
                      child: UniBookBookCover(
                        courseCode: 'CO2003',
                        shortTitle: 'Cấu trúc Dữ liệu & Giải thuật',
                        subtitle: 'ĐH Bách Khoa',
                        paletteName: 'blue',
                        size: UniBookBookCoverSize.hero,
                      ),
                    ),
                    _LabeledItem(
                      label: 'list (mint)',
                      child: UniBookBookCover(
                        courseCode: 'MT1005',
                        shortTitle: 'Giải tích 2',
                        publisherTag: 'ĐHQG',
                        paletteName: 'mint',
                        size: UniBookBookCoverSize.list,
                      ),
                    ),
                    _LabeledItem(
                      label: 'compact (peach)',
                      child: UniBookBookCover(
                        courseCode: 'PH1003',
                        subtitle: '45k',
                        paletteName: 'peach',
                        size: UniBookBookCoverSize.compact,
                      ),
                    ),
                    _LabeledItem(
                      label: 'grid (sand)',
                      child: SizedBox(
                        width: 112,
                        child: UniBookBookCover(
                          courseCode: 'EE2001',
                          shortTitle: 'Mạch điện',
                          subtitle: 'ĐH Bách Khoa',
                          paletteName: 'sand',
                          size: UniBookBookCoverSize.grid,
                          height: 112,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    UniBookBadge.courseCode('CO2003', solid: true),
                    UniBookBadge.condition(92, showIcon: true),
                    UniBookBadge.highlight('Highlight ít', iconName: 'draw'),
                    UniBookBadge.freebie('Kèm đề cương', showIcon: true),
                    UniBookBadge.swap('Đổi 1-1', showIcon: true, warm: true),
                    UniBookBadge.verifiedStudent('SV ĐHBK'),
                    UniBookBadge.rating(4.9),
                    UniBookBadge.alert('Cấm cọc STK', iconName: 'shield'),
                  ],
                ),
                const SizedBox(height: 16),
                const UniBookSellerRow(
                  displayName: 'Nguyễn Minh Khoa',
                  isVerified: true,
                  rating: 4.9,
                  variant: UniBookSellerRowVariant.compact,
                ),
                const SizedBox(height: 12),
                UniBookSellerRow(
                  displayName: 'Trần Thảo Vy',
                  isVerified: true,
                  rating: 4.8,
                  ratingCount: 16,
                  campusBadgeLabel: 'KTX Khu A',
                  variant: UniBookSellerRowVariant.detailed,
                  showTopDivider: true,
                  useWarmAvatar: true,
                  onTap: () => _setFeedback('Xem hồ sơ Trần Thảo Vy'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const _SectionHeader(
            title: '6. Textbook Cards (Grid & List)',
            subtitle: 'UniBookTextbookGridCard & UniBookTextbookListCard',
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: UniBookTextbookGridCard(
                  courseCode: 'CO2003',
                  title: 'Cấu trúc Dữ liệu và Giải thuật',
                  coverSubtitle: 'ĐH Bách Khoa',
                  paletteName: 'blue',
                  priceLabel: '65.000đ',
                  badges: <Widget>[
                    UniBookBadge.condition(92),
                    UniBookBadge.freebie('Tặng slide'),
                  ],
                  sellerName: 'Minh Khoa',
                  isSellerVerified: true,
                  sellerRating: 4.9,
                  isFavorite: _gridFavFirst,
                  onFavoriteTap: () =>
                      setState(() => _gridFavFirst = !_gridFavFirst),
                  onTap: () => _setFeedback('Mở chi tiết CO2003'),
                ),
              ),
              const SizedBox(width: UniBookSpacing.gridGap),
              Expanded(
                child: UniBookTextbookGridCard(
                  courseCode: 'MT1005',
                  title: 'Giáo trình Giải tích 2 (Tái bản 2024)',
                  coverSubtitle: 'ĐHQG TP.HCM',
                  paletteName: 'mint',
                  isExchange: true,
                  priceLabel: 'Đổi Đại số',
                  badges: <Widget>[
                    UniBookBadge.condition(88, neutral: true),
                    UniBookBadge.highlight('Note bút chì'),
                  ],
                  sellerName: 'Thảo Vy',
                  isSellerVerified: true,
                  sellerRating: 4.8,
                  useWarmSellerAvatar: true,
                  isFavorite: _gridFavSecond,
                  onFavoriteTap: () =>
                      setState(() => _gridFavSecond = !_gridFavSecond),
                  onTap: () => _setFeedback('Mở chi tiết MT1005'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          UniBookTextbookListCard(
            courseCode: 'PH1003',
            title: 'Vật lý đại cương A1 - Tập bài tập & Lý thuyết',
            coverShortTitle: 'Vật lý A1',
            coverPublisherTag: 'ĐHQG',
            paletteName: 'peach',
            priceLabel: '45.000đ',
            conditionPercent: 85,
            badges: <Widget>[
              UniBookBadge.highlight('Highlight 3 chương'),
              UniBookBadge.verifiedStudent('KTX Khu B'),
            ],
            footerActions: Row(
              children: <Widget>[
                Expanded(
                  child: UniBookButton(
                    label: 'Khôi phục',
                    variant: UniBookButtonVariant.secondary,
                    height: 40,
                    onPressed: _openUndoSnackbar,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: UniBookButton(
                    label: 'Xóa hẳn',
                    variant: UniBookButtonVariant.destructive,
                    height: 40,
                    onPressed: () => _setFeedback('Xác nhận xóa vĩnh viễn'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // -----------------------------------------------------------------
          // Layer 5: Overlays, Banners & State Views
          // -----------------------------------------------------------------
          const _SectionHeader(
            title: '7. Overlays, Banners & State Views',
            subtitle:
                'BottomSheet, UndoSnackbar (8s), AlertBanners, Skeleton, EmptyState, MenuListCard',
          ),
          const SizedBox(height: 10),
          _ShowcaseSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                UniBookButton(
                  label: 'Mở UniBookBottomSheet.show',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'tune',
                  onPressed: _openSampleBottomSheet,
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  label: 'Hiện UniBookUndoSnackbar (8s)',
                  variant: UniBookButtonVariant.secondary,
                  leadingIcon: 'restore_from_trash',
                  onPressed: _openUndoSnackbar,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          UniBookAlertBanner.antiScamLevel3(
            message:
                'Phát hiện nội dung nhắc đến chuyển khoản/đặt cọc. UniBook khuyến nghị chỉ giao dịch trực tiếp tại trường.',
            primaryAction: UniBookBannerAction(
              label: 'Gặp tại trường',
              iconName: 'shield',
              isPrimary: true,
              onPressed: () => _setFeedback('Chọn điểm hẹn an toàn'),
            ),
            secondaryAction: UniBookBannerAction(
              label: 'Báo cáo',
              iconName: 'flag',
              onPressed: () => _setFeedback('Mở báo cáo vi phạm'),
            ),
          ),
          const SizedBox(height: 10),
          UniBookAlertBanner.infoRetention(
            title: 'Thùng rác tự động dọn sau 30 ngày',
            message: 'Sách đã xóa mềm vẫn có thể khôi phục bất kỳ lúc nào trong 30 ngày.',
          ),
          const SizedBox(height: 10),
          UniBookAlertBanner.offline(
            onRetry: () => _setFeedback('Đang thử kết nối lại...'),
          ),
          const SizedBox(height: 10),
          UniBookAlertBanner.partialError(
            message: 'Không thể tải danh sách gợi ý kỳ tới. Các mục khác vẫn hoạt động bình thường.',
            onRetry: () => _setFeedback('Đang tải lại gợi ý...'),
          ),
          const SizedBox(height: 14),
          const Row(
            children: <Widget>[
              Expanded(child: UniBookSkeletonCard()),
              SizedBox(width: UniBookSpacing.gridGap),
              Expanded(child: UniBookSkeletonCard()),
            ],
          ),
          const SizedBox(height: 14),
          _ShowcaseSurface(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: UniBookEmptyState(
              iconName: 'auto_stories',
              headline: 'Chưa có giáo trình phù hợp',
              body:
                  'Thử đổi bộ lọc môn học hoặc thêm học kỳ tiếp theo để nhận gợi ý sách sớm.',
              primaryLabel: 'Khám phá tất cả sách',
              primaryIconName: 'explore',
              onPrimaryPressed: () => _setFeedback('Khám phá tất cả sách'),
              secondaryLabel: 'Cập nhật môn học',
              secondaryIconName: 'arrow_forward',
              onSecondaryPressed: () => _setFeedback('Cập nhật môn học'),
            ),
          ),
          const SizedBox(height: 14),
          UniBookMenuListCard(
            items: <UniBookMenuListItem>[
              UniBookMenuListItem(
                iconName: 'storefront',
                title: 'Gian hàng của tôi',
                subtitle: 'Quản lý sách đang bán và đã trao đổi',
                badge: '8 tin',
                onTap: () => _setFeedback('Mở Gian hàng của tôi'),
              ),
              UniBookMenuListItem(
                iconName: 'delete_sweep',
                title: 'Thùng rác',
                subtitle: 'Lưu giữ sách đã ẩn trong 30 ngày',
                badge: '2',
                badgeColors: tokens.sand,
                onTap: () => _setFeedback('Mở Thùng rác'),
              ),
              UniBookMenuListItem(
                iconName: 'verified_user',
                title: 'Xác minh sinh viên .edu.vn',
                badge: 'Đã xác minh',
                badgeColors: tokens.mint,
                onTap: () => _setFeedback('Xem trạng thái xác minh'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeToggleButton extends StatelessWidget {
  const _ThemeToggleButton({
    required this.isDark,
    required this.onPressed,
  });

  final bool isDark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;

    return Tooltip(
      message: isDark ? 'Chuyển sang Light Mode' : 'Chuyển sang Dark Mode',
      child: Semantics(
        button: true,
        label: isDark ? 'Chuyển sang Light Mode' : 'Chuyển sang Dark Mode',
        child: Material(
          color: tokens.surfaceSubtle,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey<String>('theme_toggle_button'),
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: UniBookSpacing.minVisualTarget,
              height: UniBookSpacing.minVisualTarget,
              child: Center(
                child: UniBookIcon(
                  isDark ? 'flare' : 'lightbulb',
                  size: 20,
                  color: tokens.brandPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroStatusCard extends StatelessWidget {
  const _HeroStatusCard({
    required this.isDark,
    required this.activeTabIndex,
    required this.statusFeedback,
  });

  final bool isDark;
  final int activeTabIndex;
  final String? statusFeedback;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              UniBookBadge.verifiedStudent(
                isDark ? 'Dark Mode' : 'Light Mode',
              ),
              const SizedBox(width: 8),
              UniBookBadge.courseCode('Tab #$activeTabIndex'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Shared UI Component System',
            style: textTheme.sectionHeader,
          ),
          const SizedBox(height: 4),
          Text(
            statusFeedback ??
                'Chạm nút giao diện ở góc phải trên để kiểm tra Light/Dark Mode.',
            style: textTheme.bodyRegular.copyWith(
              fontSize: 13,
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: textTheme.sectionHeader),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: textTheme.captionTimestamp.copyWith(
            color: tokens.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ShowcaseSurface extends StatelessWidget {
  const _ShowcaseSurface({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: child,
    );
  }
}

class _LabeledItem extends StatelessWidget {
  const _LabeledItem({
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        child,
        const SizedBox(height: 6),
        Text(
          label,
          style: textTheme.captionTimestamp.copyWith(
            color: tokens.textSecondary,
          ),
        ),
      ],
    );
  }
}
