import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/safe_chat_repository.dart';

/// Covers `06-01` Inbox & Course Assistant, `06-06` Loading Skeleton (`CLS=0`),
/// and `06-07` Empty State.
class InboxPage extends StatefulWidget {
  /// Creates an [InboxPage].
  const InboxPage({
    super.key,
    required this.isLoading,
    required this.isVerifiedStudent,
    required this.threads,
    this.assistant,
    required this.searchQuery,
    this.errorMessage,
    this.embeddedInHomeShell = false,
    this.bottomReserve = 24,
    required this.onSearchChanged,
    required this.onRetry,
    required this.onVerifyTap,
    required this.onOpenAssistantRecommendations,
    required this.onOpenExplore,
    required this.onThreadTap,
  });

  final bool isLoading;
  final bool isVerifiedStudent;
  final List<ChatThreadSummary> threads;
  final CourseAssistantPrompt? assistant;
  final String searchQuery;
  final String? errorMessage;
  final bool embeddedInHomeShell;
  final double bottomReserve;

  final ValueChanged<String> onSearchChanged;
  final VoidCallback onRetry;
  final VoidCallback onVerifyTap;
  final VoidCallback onOpenAssistantRecommendations;
  final VoidCallback onOpenExplore;
  final ValueChanged<ChatThreadSummary> onThreadTap;

  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  bool _showSearchBar = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    final body = ListView(
      key: ValueKey<String>(
        widget.isLoading
            ? 'inbox_skeleton_view'
            : (widget.threads.isEmpty ? 'inbox_empty_view' : 'inbox_core_view'),
      ),
      padding: EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        10,
        UniBookSpacing.gutter,
        widget.bottomReserve,
      ),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Hộp thư trao đổi',
                style: text.sectionHeader,
              ),
            ),
            Semantics(
              button: true,
              label: 'Tìm kiếm tin nhắn',
              child: UniBookSpringPressable(
                key: const ValueKey<String>('inbox_toggle_search_button'),
                onTap: () => setState(() => _showSearchBar = !_showSearchBar),
                child: SizedBox(
                  width: UniBookSpacing.minTouchTarget,
                  height: UniBookSpacing.minTouchTarget,
                  child: Center(
                    child: UniBookIcon(
                      'search',
                      size: 20,
                      color: tokens.brandPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_showSearchBar) ...<Widget>[
          const SizedBox(height: 6),
          UniBookTextField(
            key: const ValueKey<String>('inbox_search_input'),
            label: 'Tìm theo tên hoặc mã môn',
            controller: _searchController,
            hintText: 'VD: CO2003, Trần Hoàng Nam...',
            onChanged: widget.onSearchChanged,
          ),
          const SizedBox(height: 10),
        ],
        if (!widget.isVerifiedStudent) ...<Widget>[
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
                  'Xác minh sinh viên (.edu.vn hoặc Thẻ SV) để nhắn tin và chốt lịch hẹn Campus Meetup an toàn.',
                  style: text.bodyRegular.copyWith(color: tokens.sand.text),
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('inbox_verify_student_button'),
                  label: 'Xác minh sinh viên ngay',
                  variant: UniBookButtonVariant.secondary,
                  onPressed: widget.onVerifyTap,
                ),
              ],
            ),
          ),
        ],
        if (widget.errorMessage != null) ...<Widget>[
          UniBookAlertBanner.offline(
            message: widget.errorMessage!,
            retryLabel: 'Thử lại',
            onRetry: widget.onRetry,
          ),
          const SizedBox(height: 12),
        ],
        if (widget.isLoading) ...<Widget>[
          const UniBookSkeletonBox(height: 92, borderRadius: UniBookRadius.card),
          const SizedBox(height: 14),
          const UniBookSkeletonBox(height: 82, borderRadius: UniBookRadius.card),
          const SizedBox(height: 10),
          const UniBookSkeletonBox(height: 82, borderRadius: UniBookRadius.card),
          const SizedBox(height: 10),
          const UniBookSkeletonBox(height: 82, borderRadius: UniBookRadius.card),
        ] else if (widget.threads.isEmpty) ...<Widget>[
          UniBookEmptyState(
            key: const ValueKey<String>('inbox_empty_state_card'),
            iconName: 'chat_bubble_outline',
            headline: 'Chưa có cuộc trò chuyện nào',
            body:
                'Hãy tìm giáo trình bạn cần hoặc xem Gợi ý Kỳ 2 để nhắn hỏi trực tiếp sinh viên khóa trên.',
            primaryLabel: 'Khám phá giáo trình',
            onPrimaryPressed: widget.onOpenExplore,
          ),
        ] else ...<Widget>[
          if (widget.assistant != null) ...<Widget>[
            _buildAssistantCard(context, tokens, text, widget.assistant!),
            const SizedBox(height: 16),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Trao đổi với sinh viên (${widget.threads.length})',
                  style: text.cardTitle.tabularNums.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ),
              Text(
                'Tất cả',
                style: text.captionTimestamp.copyWith(
                  color: tokens.brandPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < widget.threads.length; i++) ...<Widget>[
            _buildThreadRow(context, tokens, text, widget.threads[i], i),
            if (i + 1 < widget.threads.length) const SizedBox(height: 10),
          ],
        ],
      ],
    );

    if (widget.embeddedInHomeShell) {
      return body;
    }

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.tabTitle(
        title: 'Tin nhắn',
        centerTitle: false,
        frosted: true,
      ),
      body: body,
    );
  }

  Widget _buildAssistantCard(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    CourseAssistantPrompt assistant,
  ) {
    return UniBookSpringPressable(
      key: const ValueKey<String>('inbox_course_assistant_card'),
      onTap: widget.onOpenAssistantRecommendations,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tokens.brandPrimarySoft,
          borderRadius: UniBookRadius.cardBorderRadius,
          border: Border.all(color: tokens.brandPrimary.withValues(alpha: 0.28)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tokens.brandCta,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const UniBookIcon(
                'auto_awesome',
                size: 20,
                color: UniBookColors.surfaceCard,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          assistant.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.cardTitle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.brandCta,
                          borderRadius: UniBookRadius.pillBorderRadius,
                        ),
                        child: Text(
                          assistant.badgeLabel,
                          style: text.captionTimestamp.copyWith(
                            color: UniBookColors.surfaceCard,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    assistant.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyRegular.tabularNums,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThreadRow(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    ChatThreadSummary thread,
    int index,
  ) {
    return UniBookStaggerEntrance(
      index: index,
      child: UniBookSpringPressable(
        key: ValueKey<String>('inbox_thread_${thread.threadId}'),
        onTap: () => widget.onThreadTap(thread),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: UniBookRadius.cardBorderRadius,
            border: Border.all(color: tokens.borderSubtle),
          ),
          child: Row(
            children: <Widget>[
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: tokens.brandPrimarySoft,
                    child: Text(
                      thread.peerInitials,
                      style: text.cardTitle.copyWith(color: tokens.brandPrimary),
                    ),
                  ),
                  if (thread.isPeerOnline)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Semantics(
                        label: 'Đang hoạt động',
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: tokens.mint.accent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.surface,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            thread.peerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.cardTitle,
                          ),
                        ),
                        if (thread.isPeerVerified) ...<Widget>[
                          const SizedBox(width: 4),
                          UniBookIcon(
                            'verified',
                            size: 14,
                            color: tokens.mint.text,
                          ),
                        ],
                        const SizedBox(width: 4),
                        Text(
                          '${thread.peerRating.toStringAsFixed(1)} ★',
                          style: text.captionTimestamp.tabularNums.copyWith(
                            color: tokens.textMuted,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          thread.lastMessageAtLabel,
                          style: text.captionTimestamp.tabularNums.copyWith(
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      thread.lastMessagePreview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyRegular.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    if (thread.isCompletedDeal) ...<Widget>[
                      const SizedBox(height: 5),
                      UniBookBadge.verifiedStudent('Hoàn tất'),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 52,
                    decoration: BoxDecoration(
                      color: tokens.surfaceSubtle,
                      borderRadius: UniBookRadius.inputBorderRadius,
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      thread.courseCode,
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: tokens.brandPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (thread.unreadCount > 0)
                    Positioned(
                      top: -5,
                      right: -5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.brandCta,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${thread.unreadCount}',
                          style: text.captionTimestamp.tabularNums.copyWith(
                            color: UniBookColors.surfaceCard,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
