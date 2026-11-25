import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../core/core.dart';
import '../auth/domain/auth_repository.dart';
import '../auth/presentation/auth_providers.dart';
import '../auth/presentation/widgets/unverified_action_gate_sheet.dart';
import '../book_detail/presentation/book_detail_providers.dart';
import '../discovery/presentation/discovery_providers.dart';
import '../handover/presentation/handover_providers.dart';
import '../listing_wizard/presentation/listing_wizard_providers.dart';
import '../profile_storefront/presentation/profile_storefront_providers.dart';
import '../safe_chat/presentation/safe_chat_flow_routes.dart';
import '../safe_chat/presentation/safe_chat_providers.dart';
import '../safety/presentation/safety_providers.dart';
import '../settings_notifications/presentation/settings_notifications_providers.dart';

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
  int _errorShakeCount = 0;
  int _staggerEpoch = 0;
  bool _isProbingMock = false;
  String? _mockProbeOutcome;
  bool _mockProbeError = false;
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

  void _triggerErrorShake() {
    setState(() {
      _errorShakeCount += 1;
      _statusFeedback = 'Error Shake #$_errorShakeCount (260ms, no bounce)';
    });
  }

  void _replayStaggerEntrance() {
    setState(() {
      _staggerEpoch += 1;
      _statusFeedback = 'Phát lại UniBookStaggerEntrance (#$_staggerEpoch)';
    });
  }

  Future<void> _runMockHarnessProbe() async {
    if (_isProbingMock) return;
    final mockEnv = ref.read(mockEnvProvider);
    setState(() {
      _isProbingMock = true;
    });

    try {
      final result = await runMockCall<String>(
        mockEnv,
        () async => 'HTTP 200 • Mock API OK',
        requiresAuth: true,
        requiresVerified: true,
      );
      if (!mounted) return;
      setState(() {
        _isProbingMock = false;
        _mockProbeError = false;
        _mockProbeOutcome = result;
        _statusFeedback = 'Mock Probe: $result';
      });
    } on AppApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isProbingMock = false;
        _mockProbeError = true;
        _mockProbeOutcome = '${error.code}: ${error.message}';
        _statusFeedback = 'Mock Fault (${error.code})';
      });
    }
  }

  void _openMotionTransitionDetail() {
    if (GoRouter.maybeOf(context) != null) {
      context.push(devMotionDetailRoutePath);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const MotionTransitionDetailPage(),
      ),
    );
  }

  void _openSplashFlowPreview() {
    if (GoRouter.maybeOf(context) != null) {
      context.go(AppRoutes.splash);
      return;
    }
    _setFeedback('Mở /splash qua UniBookApp router.');
  }

  Future<void> _openGate403Preview() async {
    final authState = ref.read(authFlowControllerProvider);
    final outcome = await UnverifiedActionGateSheet.show(
      context,
      capabilities: StudentCapabilities(
        isVerified: false,
        idCardStatus: authState.idCardSubmission?.status ??
            IdCardReviewStatus.pending24h,
        pendingSubmission: authState.idCardSubmission ??
            IdCardSubmission(
              submissionId: 'id-card-showcase',
              universityId: 'hcmut',
              universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
              fullName: 'Nguyễn Minh Anh',
              mssv: '2210482',
              status: IdCardReviewStatus.pending24h,
              submittedAt: DateTime.now(),
              expectedReviewBy: DateTime.now().add(const Duration(hours: 24)),
              estimatedRemainingText: '~04:15',
              maskedPreviewLabel: 'Đã che vùng số CMND/CCCD (SEC-01)',
            ),
      ),
    );
    if (!mounted || outcome == null) return;
    switch (outcome) {
      case UnverifiedGateAction.verifyEduEmail:
        if (GoRouter.maybeOf(context) != null) {
          context.push(AppRoutes.authVerify);
        } else {
          _setFeedback('Gate 403 -> Xác minh .edu.vn');
        }
      case UnverifiedGateAction.saveDraftFirst:
        ref.read(authFlowControllerProvider.notifier).saveDraftBeforeGate403();
        _setFeedback('Gate 403 -> Đã lưu bản nháp tin đăng (Draft Mode).');
      case UnverifiedGateAction.openIdCardFlow:
        if (GoRouter.maybeOf(context) != null) {
          context.push(AppRoutes.authIdCard);
        } else {
          _setFeedback('Gate 403 -> Mở luồng Thẻ SV (24h)');
        }
      case UnverifiedGateAction.dismissed:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = context.isDarkMode;
    final reduceMotionOverride = ref.watch(reduceMotionOverrideProvider);
    final glassBlurEnabled = ref.watch(glassBlurEnabledProvider);
    final mockEnv = ref.watch(mockEnvProvider);
    final effectiveReduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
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
          const SizedBox(height: 20),

          // -----------------------------------------------------------------
          // Layer 6: Apple-Spring Motion Lab & Mock Harness
          // -----------------------------------------------------------------
          const _SectionHeader(
            title: '8. Apple-Spring Motion Lab & Mock Harness',
            subtitle:
                'UniBookMotionPolicy, ErrorShake (no bounce), StaggerEntrance & MockEnvironmentConfig',
          ),
          const SizedBox(height: 10),
          _ShowcaseSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    UniBookBadge.courseCode(
                      effectiveReduceMotion ? 'Reduce Motion: ON' : 'Spring Physics: ON',
                      solid: effectiveReduceMotion,
                    ),
                    UniBookBadge.highlight(
                      glassBlurEnabled ? 'Glass Blur: ON' : 'Glass Blur: OFF',
                      iconName: 'tune',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _LabToggleRow(
                  toggleKey: const ValueKey<String>('reduce_motion_toggle'),
                  title: 'Reduce Motion',
                  subtitle:
                      'Ép UniBookMotionPolicy.shouldReduceMotion() về 180ms fade.',
                  value: reduceMotionOverride,
                  onChanged: (value) {
                    ref
                        .read(reduceMotionOverrideProvider.notifier)
                        .setEnabled(value);
                    _setFeedback(
                      value
                          ? 'Reduce Motion: BẬT (180ms fade fallback)'
                          : 'Reduce Motion: TẮT (Apple-Spring)',
                    );
                  },
                ),
                Divider(height: 1, color: tokens.borderSubtle),
                _LabToggleRow(
                  toggleKey: const ValueKey<String>('glass_blur_toggle'),
                  title: 'Glass Blur (PERF-05)',
                  subtitle:
                      'Bật/tắt BackdropFilter trên TopBar, BottomNav và StickyBar.',
                  value: glassBlurEnabled,
                  onChanged: (value) {
                    ref
                        .read(glassBlurEnabledProvider.notifier)
                        .setEnabled(value);
                    _setFeedback(
                      value
                          ? 'Glass Blur (PERF-05): BẬT'
                          : 'Glass Blur (PERF-05): TẮT (solid surface fallback)',
                    );
                  },
                ),
                Divider(height: 1, color: tokens.borderSubtle),
                _LabToggleRow(
                  toggleKey: const ValueKey<String>('mock_offline_toggle'),
                  title: 'Mock: simulateOffline',
                  subtitle: 'Giả lập OfflineException (ST-08) trong runMockCall.',
                  value: mockEnv.simulateOffline,
                  onChanged: (value) {
                    ref
                        .read(mockEnvProvider.notifier)
                        .setSimulateOffline(value);
                    _setFeedback('Mock simulateOffline = $value');
                  },
                ),
                Divider(height: 1, color: tokens.borderSubtle),
                _LabToggleRow(
                  toggleKey: const ValueKey<String>('mock_401_toggle'),
                  title: 'Mock: simulate401Expired',
                  subtitle:
                      'Giả lập SessionExpired401Exception (FLOW-11) khi requiresAuth.',
                  value: mockEnv.simulate401Expired,
                  onChanged: (value) {
                    ref
                        .read(mockEnvProvider.notifier)
                        .setSimulate401Expired(value);
                    _setFeedback('Mock simulate401Expired = $value');
                  },
                ),
                Divider(height: 1, color: tokens.borderSubtle),
                _LabToggleRow(
                  toggleKey: const ValueKey<String>('mock_403_toggle'),
                  title: 'Mock: simulate403Unverified',
                  subtitle:
                      'Giả lập Unverified403Exception (ST-09) khi requiresVerified.',
                  value: mockEnv.simulate403Unverified,
                  onChanged: (value) {
                    ref
                        .read(mockEnvProvider.notifier)
                        .setSimulate403Unverified(value);
                    _setFeedback('Mock simulate403Unverified = $value');
                  },
                ),
                const SizedBox(height: 12),
                UniBookButton(
                  key: const ValueKey<String>('mock_probe_button'),
                  label: 'Chạy thử runMockCall',
                  variant: UniBookButtonVariant.secondary,
                  leadingIcon: 'cloud_off',
                  isLoading: _isProbingMock,
                  onPressed: _runMockHarnessProbe,
                ),
                if (_mockProbeOutcome != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _mockProbeError
                          ? colorScheme.errorContainer
                          : tokens.mint.bg,
                      borderRadius: UniBookRadius.inputBorderRadius,
                      border: Border.all(
                        color: _mockProbeError
                            ? colorScheme.error.withValues(alpha: 0.4)
                            : tokens.mint.accent,
                      ),
                    ),
                    child: Text(
                      _mockProbeOutcome!,
                      style: textTheme.captionTimestamp.copyWith(
                        color: _mockProbeError
                            ? colorScheme.onErrorContainer
                            : tokens.mint.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'UniBookErrorShake (260ms, no bounce)',
                  style: textTheme.badgeMetadata.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                UniBookErrorShake(
                  triggerCount: _errorShakeCount,
                  child: Container(
                    key: const ValueKey<String>('error_shake_demo_card'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: UniBookRadius.inputBorderRadius,
                      border: Border.all(
                        color: colorScheme.error.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        UniBookIcon(
                          'warning',
                          size: 20,
                          color: colorScheme.error,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Mã OTP hoặc email .edu.vn không khớp',
                                style: textTheme.bodyRegular.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onErrorContainer,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '3 dao động ngang tắt dần • Lần rung: $_errorShakeCount',
                                style: textTheme.captionTimestamp.copyWith(
                                  color: colorScheme.onErrorContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('error_shake_trigger_button'),
                  label: 'Kích hoạt Error Shake',
                  variant: UniBookButtonVariant.destructive,
                  leadingIcon: 'warning',
                  onPressed: _triggerErrorShake,
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'UniBookStaggerEntrance (35ms/item)',
                        style: textTheme.badgeMetadata.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey<String>('stagger_replay_button'),
                      onPressed: _replayStaggerEntrance,
                      child: const Text('Phát lại'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                for (var i = 0; i < 3; i++) ...<Widget>[
                  UniBookStaggerEntrance(
                    key: ValueKey<String>('stagger_preview_${_staggerEpoch}_$i'),
                    index: i,
                    child: Container(
                      margin: EdgeInsets.only(bottom: i < 2 ? 8 : 0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceSubtle,
                        borderRadius: UniBookRadius.inputBorderRadius,
                        border: Border.all(color: tokens.borderSubtle),
                      ),
                      child: Row(
                        children: <Widget>[
                          UniBookBadge.courseCode(
                            const <String>['CO2003', 'MT1005', 'PH1003'][i],
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              const <String>[
                                'Cấu trúc Dữ liệu & Giải thuật',
                                'Giải tích 2 (ĐHQG)',
                                'Vật lý đại cương A1',
                              ][i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyRegular.copyWith(
                                fontSize: 13,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '+${i * 35}ms',
                            style: textTheme.captionTimestamp.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                UniBookButton(
                  key: const ValueKey<String>('motion_detail_route_button'),
                  label: 'Mở trang Hierarchical Transition',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'arrow_forward',
                  onPressed: _openMotionTransitionDetail,
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_splash_flow_button'),
                  label: 'Xem thử luồng Splash & Onboarding',
                  variant: UniBookButtonVariant.secondary,
                  leadingIcon: 'explore',
                  onPressed: _openSplashFlowPreview,
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_gate_403_sheet_button'),
                  label: 'Mở Gate 403 Sheet (02-13)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'verified_user',
                  onPressed: _openGate403Preview,
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_home_explore_button'),
                  label: 'Mở Home Explore & Kỳ tới (/home)',
                  variant: UniBookButtonVariant.secondary,
                  leadingIcon: 'explore',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.go(AppRoutes.home);
                    } else {
                      _setFeedback('Mở /home qua UniBookApp router.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_course_settings_button'),
                  label: 'Mở Cài đặt Môn học Kỳ 2 (07-07)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'bookmark_add',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.nextSemesterCourses);
                    } else {
                      _setFeedback('Mở /courses/next-semester qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_book_detail_button'),
                  label: 'Mở Chi tiết Giáo trình CO2003 (04-01)',
                  variant: UniBookButtonVariant.secondary,
                  leadingIcon: 'menu_book',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.bookDetailFor('bk-co2003-01'));
                    } else {
                      _setFeedback('Mở /books/bk-co2003-01 qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_favorites_button'),
                  label: 'Mở Sách đã thả tim (04-03)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'favorite',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.favorites);
                    } else {
                      _setFeedback('Mở /favorites qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_listing_wizard_button'),
                  label: 'Mở Đăng sách 2 bước (05-01..07)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'add_circle',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.listingCreate);
                    } else {
                      _setFeedback('Mở /listings/new qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_my_drafts_button'),
                  label: 'Mở Bản nháp & Đã bán (05-10)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'inventory_2',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.myDraftsSold);
                    } else {
                      _setFeedback('Mở /listings/mine qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_my_storefront_button'),
                  label: 'Mở Gian hàng 4 Tab & Thùng rác (07-02 / 05-11)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'storefront',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.myStorefront);
                    } else {
                      _setFeedback('Mở /listings/storefront qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_seller_profile_button'),
                  label: 'Mở Hồ sơ Người bán & Đánh giá (07-06 / 08-04)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'verified_user',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.sellerProfileFor('usr-nam-01'));
                    } else {
                      _setFeedback('Mở /sellers/usr-nam-01 qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_safe_chat_thread_button'),
                  label: 'Mở Phòng Chat An toàn & Đổi 1–1 (06-02 / 06-13)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'chat',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.chatThreadFor('th-co2003-01'));
                    } else {
                      _setFeedback('Mở /chats/th-co2003-01 qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_propose_swap_sheet_button'),
                  label: 'Mở Đề xuất Đổi sách 1–1 (05-08)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'swap_horiz',
                  onPressed: () {
                    Future<void>.microtask(() {
                      if (context.mounted) {
                        openProposeSwapSheetForThread(
                          context,
                          ref,
                          threadId: 'th-mt2013-02',
                          navigateToThreadAfterSubmit:
                              GoRouter.maybeOf(context) != null,
                        );
                      }
                    });
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_cod_reject_return_button'),
                  label: 'Mở Từ chối COD Hoàn 0đ (06-15)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'local_shipping',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.codRejectReturnFor('cod-84920'));
                    } else {
                      _setFeedback('Mở /handover/cod/cod-84920/reject qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_rate_transaction_button'),
                  label: 'Mở Chấm điểm 5★ Giao dịch (07-03)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'star',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.rateTransactionFor('tx-th-co2003-01'));
                    } else {
                      _setFeedback('Mở /handover/tx-th-co2003-01/rate qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_report_listing_button'),
                  label: 'Mở Phản ánh sai lệch sách (06-12)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'flag',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.reportListingFor('bk-co2003-01'));
                    } else {
                      _setFeedback('Mở /safety/report-listing/bk-co2003-01 qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_safety_center_button'),
                  label: 'Mở Trung tâm An toàn & Chặn TK (08-03)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'shield',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.safetyCenter);
                    } else {
                      _setFeedback('Mở /safety/center qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_notifications_center_button'),
                  label: 'Mở Thông báo & Nhật ký Audit Log (08-01 / 08-06)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'notifications',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.notifications);
                    } else {
                      _setFeedback('Mở /notifications qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('open_app_settings_button'),
                  label: 'Mở Cài đặt Cơ sở & Bảo mật (08-02 / 08-05)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'settings',
                  onPressed: () {
                    if (GoRouter.maybeOf(context) != null) {
                      context.push(AppRoutes.appSettings);
                    } else {
                      _setFeedback('Mở /settings qua UniBookApp.');
                    }
                  },
                ),
                const SizedBox(height: 8),
                Material(
                  type: MaterialType.transparency,
                  child: Column(
                    children: <Widget>[
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_new_campus_empty_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(discoveryQaFlagsProvider)
                            .simulateNewCampusEmpty,
                        onChanged: (v) => ref
                            .read(discoveryQaFlagsProvider.notifier)
                            .setSimulateNewCampusEmpty(v),
                        title: Text(
                          'QA: Giả lập Trường mới mở 0 sách (03-06)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_partial_banner_error_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(discoveryQaFlagsProvider)
                            .simulatePartialBannerError,
                        onChanged: (v) => ref
                            .read(discoveryQaFlagsProvider.notifier)
                            .setSimulatePartialBannerError(v),
                        title: Text(
                          'QA: Giả lập lỗi từng phần banner Kỳ 2 (ST-07)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>('qa_book_sold_switch'),
                        contentPadding: EdgeInsets.zero,
                        value: ref.watch(bookDetailQaFlagsProvider).simulateSold,
                        onChanged: (v) => ref
                            .read(bookDetailQaFlagsProvider.notifier)
                            .setSimulateSold(v),
                        title: Text(
                          'QA: Giả lập Sách Đã bán + Gợi ý (04-05)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>('qa_book_404_switch'),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(bookDetailQaFlagsProvider)
                            .simulateRemoved404,
                        onChanged: (v) => ref
                            .read(bookDetailQaFlagsProvider.notifier)
                            .setSimulateRemoved404(v),
                        title: Text(
                          'QA: Giả lập Sách bị gỡ 404 (04-07)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_listing_timeout15s_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(listingWizardQaFlagsProvider)
                            .simulateUploadTimeout15s,
                        onChanged: (v) => ref
                            .read(listingWizardQaFlagsProvider.notifier)
                            .setSimulateUploadTimeout15s(v),
                        title: Text(
                          'QA: Giả lập Upload Timeout 15s -> Bản nháp (05-06)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_book_partial_error_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(bookDetailQaFlagsProvider)
                            .simulatePartialError,
                        onChanged: (v) => ref
                            .read(bookDetailQaFlagsProvider.notifier)
                            .setSimulatePartialError(v),
                        title: Text(
                          'QA: Giả lập lỗi khối Người bán ST-07 (04-07)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_new_member_empty_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(profileStorefrontQaFlagsProvider)
                            .simulateNewMemberEmpty,
                        onChanged: (v) => ref
                            .read(profileStorefrontQaFlagsProvider.notifier)
                            .setSimulateNewMemberEmpty(v),
                        title: Text(
                          'QA: Giả lập Thành viên mới 0 sách (07-09)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_reviews_partial_error_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(profileStorefrontQaFlagsProvider)
                            .simulateReviewsPartialError,
                        onChanged: (v) => ref
                            .read(profileStorefrontQaFlagsProvider.notifier)
                            .setSimulateReviewsPartialError(v),
                        title: Text(
                          'QA: Giả lập Lỗi danh sách Đánh giá ST-07 (08-04)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_inbox_empty_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(safeChatQaFlagsProvider)
                            .simulateInboxEmpty,
                        onChanged: (v) => ref
                            .read(safeChatQaFlagsProvider.notifier)
                            .setSimulateInboxEmpty(v),
                        title: Text(
                          'QA: Giả lập Inbox trống 0 tin nhắn (06-07)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_swap_empty_storefront_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(safeChatQaFlagsProvider)
                            .simulateSwapEmptyStorefront,
                        onChanged: (v) => ref
                            .read(safeChatQaFlagsProvider.notifier)
                            .setSimulateSwapEmptyStorefront(v),
                        title: Text(
                          'QA: Giả lập Đổi 1–1 Gian hàng trống -> Tạo nhanh 30s (05-08)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_swap_conflict_409_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(safeChatQaFlagsProvider)
                            .simulateSwapConflict409,
                        onChanged: (v) => ref
                            .read(safeChatQaFlagsProvider.notifier)
                            .setSimulateSwapConflict409(v),
                        title: Text(
                          'QA: Giả lập Conflict 409 Đổi 1–1 RB-05 (06-13)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_handover_seller_view_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(handoverQaFlagsProvider)
                            .simulateSellerView,
                        onChanged: (v) => ref
                            .read(handoverQaFlagsProvider.notifier)
                            .setSimulateSellerView(v),
                        title: Text(
                          'QA: Giả lập Góc nhìn Người bán duyệt Meetup (06-11)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_handover_noshow_20m_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(handoverQaFlagsProvider)
                            .simulateNoShow20mReady,
                        onChanged: (v) => ref
                            .read(handoverQaFlagsProvider.notifier)
                            .setSimulateNoShow20mReady(v),
                        title: Text(
                          'QA: Giả lập Đã chờ >= 20 phút mở khóa No-show (06-14)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_handover_cod_arrived_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(handoverQaFlagsProvider)
                            .simulateCodArrivedAtDorm,
                        onChanged: (v) => ref
                            .read(handoverQaFlagsProvider.notifier)
                            .setSimulateCodArrivedAtDorm(v),
                        title: Text(
                          'QA: Giả lập Shipper COD tới KTX đồng kiểm (06-10)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_safety_timeout15s_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(safetyQaFlagsProvider)
                            .simulateEvidenceUploadTimeout15s,
                        onChanged: (v) => ref
                            .read(safetyQaFlagsProvider.notifier)
                            .setSimulateEvidenceUploadTimeout15s(v),
                        title: Text(
                          'QA: Giả lập Timeout 15s upload ảnh bằng chứng (06-12)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                      SwitchListTile.adaptive(
                        key: const ValueKey<String>(
                          'qa_notifications_empty_switch',
                        ),
                        contentPadding: EdgeInsets.zero,
                        value: ref
                            .watch(settingsQaFlagsProvider)
                            .simulateNotificationsEmpty,
                        onChanged: (v) => ref
                            .read(settingsQaFlagsProvider.notifier)
                            .setSimulateNotificationsEmpty(v),
                        title: Text(
                          'QA: Giả lập Trung tâm Thông báo trống (08-06)',
                          style: textTheme.badgeMetadata,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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

class _LabToggleRow extends StatelessWidget {
  const _LabToggleRow({
    required this.toggleKey,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Key toggleKey;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: textTheme.bodyRegular.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: textTheme.captionTimestamp.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            key: toggleKey,
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// Detail screen reached via [UniBookPageTransitions.hierarchical] from
/// [ComponentsShowcasePage] to verify push/pop horizontal slide & Reduce Motion
/// cross-fade fallback.
class MotionTransitionDetailPage extends ConsumerWidget {
  /// Creates [MotionTransitionDetailPage].
  const MotionTransitionDetailPage({super.key});

  void _handleBack(BuildContext context) {
    if (GoRouter.maybeOf(context) != null) {
      context.pop();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    final glassBlurEnabled = UniBookMotionPolicy.of(context).enableGlassBlur;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Motion Transition Detail',
        frosted: true,
        onBack: () => _handleBack(context),
      ),
      body: ListView(
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          _ShowcaseSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    UniBookBadge.courseCode('PT-01', solid: true),
                    UniBookBadge.verifiedStudent(
                      reduceMotion ? '180ms Fade Fallback' : '350ms Slide + Parallax',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'UniBookPageTransitions.hierarchical',
                  style: textTheme.sectionHeader,
                ),
                const SizedBox(height: 6),
                Text(
                  'Trang này dùng GoRouter CustomTransitionPage với '
                  'UniBookMotionPolicy (Reduce Motion = $reduceMotion, '
                  'Glass Blur = $glassBlurEnabled).',
                  style: textTheme.bodyRegular.copyWith(
                    fontSize: 13,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                UniBookButton(
                  key: const ValueKey<String>('motion_detail_back_button'),
                  label: 'Quay lại UI Showcase',
                  variant: UniBookButtonVariant.secondary,
                  leadingIcon: 'arrow_back',
                  onPressed: () => _handleBack(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
