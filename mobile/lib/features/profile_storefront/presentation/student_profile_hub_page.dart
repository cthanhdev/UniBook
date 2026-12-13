import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/profile_storefront_repository.dart';

/// Covers `07-01` Student Profile Hub, `07-08` Loading Skeleton (`CLS=0`),
/// `07-09` New Member Empty State, and `07-10` Offline Read-Only Cache.
class StudentProfileHubPage extends StatelessWidget {
  /// Creates a [StudentProfileHubPage].
  const StudentProfileHubPage({
    super.key,
    required this.isLoading,
    required this.isOffline,
    required this.isVerifiedStudent,
    required this.isIdCardPending24h,
    required this.summary,
    this.isGuest = false,
    this.errorMessage,
    this.embeddedInHomeShell = false,
    this.bottomReserve = 24,
    required this.onVerifyTap,
    required this.onCreateFirstListing,
    required this.onRetryConnect,
    required this.onOpenStorefront,
    required this.onOpenFavorites,
    required this.onOpenCourseSettings,
    required this.onOpenReviews,
    required this.onOpenSafetyCenter,
    required this.onOpenSettings,
    required this.onOpenDevComponents,
  });

  final bool isLoading;
  final bool isOffline;
  final bool isVerifiedStudent;
  final bool isIdCardPending24h;
  final StudentProfileSummary? summary;
  final bool isGuest;
  final String? errorMessage;
  final bool embeddedInHomeShell;
  final double bottomReserve;

  final VoidCallback onVerifyTap;
  final VoidCallback onCreateFirstListing;
  final VoidCallback onRetryConnect;
  final VoidCallback onOpenStorefront;
  final VoidCallback onOpenFavorites;
  final VoidCallback onOpenCourseSettings;
  final VoidCallback onOpenReviews;
  final VoidCallback onOpenSafetyCenter;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenDevComponents;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    final Widget bodyContent = AnimatedSwitcher(
      duration: UniBookMotionPolicy.shouldReduceMotion(context)
          ? Duration.zero
          : UniBookMotionTokens.fadeStandard,
      child: _buildBodyState(context, tokens, text),
    );

    if (embeddedInHomeShell) {
      return bodyContent;
    }

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.tabTitle(
        title: 'Cá nhân',
        centerTitle: false,
        frosted: true,
        trailing: Semantics(
          button: true,
          label: 'Cài đặt',
          child: UniBookSpringPressable(
            key: const ValueKey<String>('profile_top_settings_button'),
            onTap: onOpenSettings,
            child: SizedBox(
              width: UniBookSpacing.minTouchTarget,
              height: UniBookSpacing.minTouchTarget,
              child: Center(
                child: UniBookIcon(
                  'settings',
                  size: 22,
                  color: tokens.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
      body: bodyContent,
    );
  }

  Widget _buildBodyState(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
  ) {
    if (isLoading && summary == null) {
      return _ProfileHubSkeletonView(
        key: const ValueKey<String>('profile_skeleton_view'),
        bottomReserve: bottomReserve,
      );
    }

    if (isGuest && summary == null) {
      return ListView(
        key: const ValueKey<String>('profile_guest_view'),
        padding: EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          12,
          UniBookSpacing.gutter,
          bottomReserve,
        ),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: tokens.brandPrimarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: UniBookIcon(
                          'person',
                          size: 24,
                          color: tokens.brandPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Chế độ Xem thử (Khách)',
                            style: text.cardTitle.copyWith(
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Đăng nhập .edu.vn hoặc xác minh Thẻ sinh viên để quản lý Gian hàng và Sách đã thích.',
                            style: text.bodyRegular.copyWith(
                              fontSize: 13,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                UniBookButton(
                  key: const ValueKey<String>('profile_guest_verify_button'),
                  label: isIdCardPending24h
                      ? 'Xem tiến trình duyệt Thẻ SV'
                      : 'Xác minh / Đăng nhập sinh viên',
                  leadingIcon: 'verified_user',
                  onPressed: onVerifyTap,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: UniBookIcon(
                    'shield',
                    size: 22,
                    color: tokens.brandPrimary,
                  ),
                  title: Text(
                    'Trung tâm An toàn & Chặn lừa đảo',
                    style: text.bodyRegular.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: UniBookIcon(
                    'chevron_right',
                    size: 20,
                    color: tokens.textMuted,
                  ),
                  onTap: onOpenSafetyCenter,
                ),
                Divider(height: 1, color: tokens.borderSubtle),
                ListTile(
                  leading: UniBookIcon(
                    'settings',
                    size: 22,
                    color: tokens.textSecondary,
                  ),
                  title: Text(
                    'Cài đặt cơ sở & thông báo',
                    style: text.bodyRegular.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: UniBookIcon(
                    'chevron_right',
                    size: 20,
                    color: tokens.textMuted,
                  ),
                  onTap: onOpenSettings,
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (summary == null && errorMessage != null && !isOffline) {
      return ListView(
        key: const ValueKey<String>('profile_error_view'),
        padding: EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          12,
          UniBookSpacing.gutter,
          bottomReserve,
        ),
        children: <Widget>[
          UniBookAlertBanner.offline(
            title: 'Không thể tải hồ sơ cá nhân',
            message: errorMessage!,
            retryLabel: 'Thử lại',
            onRetry: onRetryConnect,
          ),
        ],
      );
    }

    final data = summary ??
        const StudentProfileSummary(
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
        );

    final isNewMemberEmpty =
        !isOffline && data.activeCount == 0 && data.soldCount == 0;

    return ListView(
      key: ValueKey<String>(
        isOffline
            ? 'profile_offline_view'
            : (isNewMemberEmpty ? 'profile_empty_view' : 'profile_core_view'),
      ),
      padding: EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        bottomReserve,
      ),
      children: <Widget>[
        if (isOffline) ...<Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: tokens.brandPrimarySoft,
              borderRadius: UniBookRadius.pillBorderRadius,
            ),
            child: Row(
              children: <Widget>[
                UniBookIcon(
                  'cloud_off',
                  size: 18,
                  color: tokens.brandPrimary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Bạn đang ngoại tuyến • Hiển thị hồ sơ đã lưu',
                    style: text.captionTimestamp.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (!isVerifiedStudent) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: tokens.sand.bg,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.sand.accent),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  isIdCardPending24h
                      ? 'Thẻ sinh viên đang chờ duyệt (tối đa 24h). Bạn vẫn xem được giáo trình ở chế độ chỉ đọc.'
                      : 'Bạn đang ở chế độ chỉ đọc. Xác minh sinh viên để đăng sách và nhắn tin an toàn.',
                  style: text.bodyRegular.copyWith(color: tokens.sand.text),
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('home_verify_student_button'),
                  label: isIdCardPending24h
                      ? 'Xem tiến độ duyệt thẻ (24h)'
                      : 'Xác minh sinh viên ngay',
                  variant: UniBookButtonVariant.secondary,
                  onPressed: onVerifyTap,
                ),
              ],
            ),
          ),
        ],
        // Hero Student Card (`07-01` / `07-09` / `07-10`).
        _buildHeroCard(context, tokens, text, data, isNewMemberEmpty),
        const SizedBox(height: 12),
        // 3-Column Quick Stats.
        _buildQuickStatsRow(context, tokens, text, data),
        const SizedBox(height: 12),
        if (isNewMemberEmpty) ...<Widget>[
          _buildNewMemberEmptyCard(context, tokens, text),
          const SizedBox(height: 12),
          _buildMenuCard(context, tokens, text, data),
        ] else ...<Widget>[
          if (!isOffline && data.featuredListingTitle != null) ...<Widget>[
            _buildCompactStorefrontPreview(context, tokens, text, data),
            const SizedBox(height: 12),
          ],
          _buildMenuCard(context, tokens, text, data),
        ],
        if (isOffline) ...<Widget>[
          const SizedBox(height: 16),
          Center(
            child: UniBookButton(
              key: const ValueKey<String>('profile_offline_retry_button'),
              label: 'Thử kết nối lại',
              leadingIcon: 'sync',
              expanded: false,
              variant: UniBookButtonVariant.outline,
              onPressed: onRetryConnect,
            ),
          ),
        ],
        if (kDebugMode) ...<Widget>[
          const SizedBox(height: 12),
          UniBookButton(
            key: const ValueKey<String>('home_open_dev_components_button'),
            label: 'Bộ thành phần giao diện (Dev)',
            variant: UniBookButtonVariant.outline,
            leadingIcon: 'explore',
            onPressed: onOpenDevComponents,
          ),
        ],
      ],
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    StudentProfileSummary data,
    bool isNewMemberEmpty,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: tokens.brandPrimarySoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: UniBookIcon(
                  isNewMemberEmpty ? 'school' : 'face_3',
                  size: 32,
                  color: tokens.brandPrimary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      data.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.sectionHeader,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.mint.bg,
                        borderRadius: UniBookRadius.pillBorderRadius,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          UniBookIcon(
                            'verified_user',
                            size: 13,
                            color: tokens.mint.text,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              isVerifiedStudent
                                  ? data.universityBadge
                                  : 'Chế độ Khách • Chưa xác minh SV',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.captionTimestamp.copyWith(
                                color: tokens.mint.text,
                                fontWeight: FontWeight.w600,
                              ),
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
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isNewMemberEmpty
                        ? tokens.surfaceSubtle
                        : tokens.sand.bg,
                    borderRadius: UniBookRadius.pillBorderRadius,
                  ),
                  child: Text(
                    isNewMemberEmpty
                        ? 'Thành viên mới • Chưa có đánh giá'
                        : '${data.ratingAvg.toStringAsFixed(1)} ★ (${data.reviewCount} đánh giá)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.badgeMetadata.tabularNums.copyWith(
                      color: isNewMemberEmpty
                          ? tokens.textSecondary
                          : tokens.sand.text,
                    ),
                  ),
                ),
              ),
              if (!isNewMemberEmpty) ...<Widget>[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    data.semesterLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.captionTimestamp.tabularNums.copyWith(
                      color: tokens.textMuted,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStatsRow(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    StudentProfileSummary data,
  ) {
    Widget statTile(String count, String label) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: UniBookRadius.inputBorderRadius,
            border: Border.all(color: tokens.borderSubtle),
          ),
          child: Column(
            children: <Widget>[
              Text(
                count,
                style: text.sectionHeader.tabularNums,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.captionTimestamp.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: <Widget>[
        statTile('${data.activeCount}', 'Đang đăng'),
        const SizedBox(width: 8),
        statTile('${data.soldCount}', 'Đã bán/đổi'),
        const SizedBox(width: 8),
        statTile('${data.favoriteCount}', 'Đã thả tim'),
      ],
    );
  }

  Widget _buildNewMemberEmptyCard(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
  ) {
    return Container(
      key: const ValueKey<String>('new_member_profile_empty_card'),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: tokens.brandPrimarySoft,
              borderRadius: UniBookRadius.cardBorderRadius,
            ),
            alignment: Alignment.center,
            child: UniBookIcon(
              'library_books',
              size: 36,
              color: tokens.brandPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Gian hàng của bạn đang trống',
            textAlign: TextAlign.center,
            style: text.sectionHeader,
          ),
          const SizedBox(height: 6),
          Text(
            'Học xong môn nào rồi? Đăng giáo trình cũ để bán lại hoặc trao đổi với sinh viên khóa dưới ngay nhé!',
            textAlign: TextAlign.center,
            style: text.bodyRegular.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: 16),
          UniBookButton(
            key: const ValueKey<String>('new_member_create_first_listing_button'),
            label: 'Đăng cuốn sách đầu tiên',
            leadingIcon: 'add_box',
            onPressed: onCreateFirstListing,
          ),
        ],
      ),
    );
  }

  Widget _buildCompactStorefrontPreview(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    StudentProfileSummary data,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 56,
            decoration: BoxDecoration(
              color: tokens.brandPrimarySoft,
              borderRadius: UniBookRadius.inputBorderRadius,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                UniBookIcon('menu_book', size: 18, color: tokens.brandPrimary),
                const SizedBox(height: 2),
                Text(
                  data.featuredCourseCode ?? 'MT1005',
                  style: text.captionTimestamp.copyWith(
                    color: tokens.brandPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${data.featuredListingTitle} • ${data.featuredPriceLabel ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.cardTitle.tabularNums,
                ),
                const SizedBox(height: 4),
                UniBookBadge.condition(data.featuredConditionPercent ?? 90),
              ],
            ),
          ),
          const SizedBox(width: 8),
          UniBookSpringPressable(
            key: const ValueKey<String>('profile_quick_manage_storefront'),
            onTap: onOpenStorefront,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: UniBookSpacing.minTouchTarget,
                minHeight: UniBookSpacing.minTouchTarget,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Text(
                    'Quản lý →',
                    style: text.cardTitle.copyWith(color: tokens.brandPrimary),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    StudentProfileSummary data,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        children: <Widget>[
          _ProfileMenuTile(
            tileKey: const ValueKey<String>('home_open_storefront_button'),
            iconName: 'storefront',
            label: 'Gian hàng & Lịch sử giao dịch',
            isOfflineDisabled: isOffline,
            onTap: isOffline ? null : onOpenStorefront,
          ),
          Divider(height: 1, color: tokens.borderSubtle),
          _ProfileMenuTile(
            tileKey: const ValueKey<String>('home_open_favorites_button'),
            iconName: 'favorite',
            label: isOffline
                ? 'Sách đã thả tim (Đã lưu)'
                : 'Danh sách sách đã thả tim (${data.favoriteCount})',
            offlineReadyBadge: isOffline ? 'Sẵn sàng' : null,
            onTap: onOpenFavorites,
          ),
          Divider(height: 1, color: tokens.borderSubtle),
          _ProfileMenuTile(
            tileKey: const ValueKey<String>('home_open_course_settings_button'),
            iconName: 'auto_stories',
            label: 'Cài đặt môn học kỳ tới (Gợi ý tự động)',
            isOfflineDisabled: isOffline,
            onTap: isOffline ? null : onOpenCourseSettings,
          ),
          Divider(height: 1, color: tokens.borderSubtle),
          _ProfileMenuTile(
            tileKey: const ValueKey<String>('home_open_reviews_button'),
            iconName: 'grade',
            label: 'Đánh giá & Nhận xét từ sinh viên',
            isOfflineDisabled: isOffline,
            onTap: isOffline ? null : onOpenReviews,
          ),
          Divider(height: 1, color: tokens.borderSubtle),
          _ProfileMenuTile(
            tileKey: const ValueKey<String>('home_open_safety_center_button'),
            iconName: 'shield',
            iconColor: tokens.alert.accent,
            label: 'Trung tâm an toàn & Tài khoản đã chặn',
            isOfflineDisabled: isOffline,
            onTap: isOffline ? null : onOpenSafetyCenter,
          ),
          Divider(height: 1, color: tokens.borderSubtle),
          _ProfileMenuTile(
            tileKey: const ValueKey<String>('home_open_settings_button'),
            iconName: 'settings',
            label: 'Cài đặt Cơ sở & Bảo mật phiên',
            isOfflineDisabled: isOffline,
            onTap: isOffline ? null : onOpenSettings,
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.tileKey,
    required this.iconName,
    required this.label,
    this.iconColor,
    this.isOfflineDisabled = false,
    this.offlineReadyBadge,
    required this.onTap,
  });

  final Key tileKey;
  final String iconName;
  final String label;
  final Color? iconColor;
  final bool isOfflineDisabled;
  final String? offlineReadyBadge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return InkWell(
      key: tileKey,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: UniBookSpacing.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            UniBookIcon(
              iconName,
              size: 20,
              color: isOfflineDisabled
                  ? tokens.textMuted
                  : (iconColor ?? tokens.brandPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodyRegular.tabularNums.copyWith(
                  color: isOfflineDisabled ? tokens.textMuted : null,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (offlineReadyBadge != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: tokens.mint.bg,
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
                child: Text(
                  offlineReadyBadge!,
                  style: text.captionTimestamp.copyWith(
                    color: tokens.mint.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            else if (isOfflineDisabled)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: tokens.surfaceSubtle,
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
                child: Text(
                  'Cần mạng',
                  style: text.captionTimestamp.copyWith(
                    color: tokens.textMuted,
                  ),
                ),
              )
            else
              UniBookIcon(
                'chevron_right',
                size: 18,
                color: tokens.textMuted,
              ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHubSkeletonView extends StatelessWidget {
  const _ProfileHubSkeletonView({
    super.key,
    required this.bottomReserve,
  });

  final double bottomReserve;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        bottomReserve,
      ),
      children: const <Widget>[
        UniBookSkeletonBox(height: 116, borderRadius: UniBookRadius.card),
        SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: UniBookSkeletonBox(
                height: 64,
                borderRadius: UniBookRadius.input,
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              child: UniBookSkeletonBox(
                height: 64,
                borderRadius: UniBookRadius.input,
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              child: UniBookSkeletonBox(
                height: 64,
                borderRadius: UniBookRadius.input,
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        UniBookSkeletonBox(height: 76, borderRadius: UniBookRadius.card),
        SizedBox(height: 12),
        UniBookSkeletonBox(height: 220, borderRadius: UniBookRadius.card),
      ],
    );
  }
}
