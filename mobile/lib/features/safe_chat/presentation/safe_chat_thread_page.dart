import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/safe_chat_repository.dart';
import 'widgets/swap_proposal_chat_card.dart';

/// Covers `06-02` Safe Chat with Pinned Textbook, `06-08` Offline Retry Queue,
/// and `06-13` Interactive 1-1 Swap Proposal Cards, plus clean extension hooks
/// for Cluster 9 (Meetup/COD) and Cluster 10 (Anti-Scam Level 3).
class SafeChatThreadPage extends StatefulWidget {
  /// Creates a [SafeChatThreadPage].
  const SafeChatThreadPage({
    super.key,
    required this.isLoading,
    required this.isOffline,
    this.detail,
    this.errorMessage,
    this.antiScamBannerSlot,
    this.activeHandoverCardSlot,
    this.onBack,
    required this.onRetryLoad,
    required this.onReportPeer,
    required this.onSendText,
    required this.onRetryQueuedMessage,
    required this.onRecallQueuedMessage,
    required this.onUndoRecallQueued,
    required this.onOpenSwapSheet,
    required this.onAcceptSwap,
    required this.onCounterSwap,
    required this.onRejectSwap,
    required this.onWithdrawSwap,
    this.onOpenMeetupPicker,
    this.onOpenCodSetup,
    this.onOpenHandoverConfirm,
    this.onOpenPinnedListing,
  });

  final bool isLoading;
  final bool isOffline;
  final ChatThreadDetailData? detail;
  final String? errorMessage;

  /// Extension slot for Cluster 10 `06-03` Anti-Scam Level 3 Banner.
  final Widget? antiScamBannerSlot;

  /// Extension slot for Cluster 9 `06-05` / `06-10` / `06-11` Meetup & COD cards.
  final Widget? activeHandoverCardSlot;

  final VoidCallback? onBack;
  final VoidCallback onRetryLoad;
  final VoidCallback onReportPeer;
  final ValueChanged<String> onSendText;
  final ValueChanged<ChatMessageItem> onRetryQueuedMessage;
  final ValueChanged<ChatMessageItem> onRecallQueuedMessage;
  final VoidCallback onUndoRecallQueued;
  final VoidCallback onOpenSwapSheet;
  final ValueChanged<String> onAcceptSwap;
  final void Function(String proposalId, int nextDelta) onCounterSwap;
  final ValueChanged<String> onRejectSwap;
  final ValueChanged<String> onWithdrawSwap;
  final VoidCallback? onOpenMeetupPicker;
  final VoidCallback? onOpenCodSetup;
  final VoidCallback? onOpenHandoverConfirm;
  final ValueChanged<String>? onOpenPinnedListing;

  @override
  State<SafeChatThreadPage> createState() => _SafeChatThreadPageState();
}

class _SafeChatThreadPageState extends State<SafeChatThreadPage> {
  final TextEditingController _composerController = TextEditingController();

  @override
  void dispose() {
    _composerController.dispose();
    super.dispose();
  }

  void _submitText() {
    final text = _composerController.text.trim();
    if (text.isEmpty) return;
    _composerController.clear();
    widget.onSendText(text);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final thread = widget.detail?.thread;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: thread != null
            ? '${thread.peerName} (${thread.peerRating.toStringAsFixed(1)} ★)'
            : 'Trao đổi an toàn',
        centerTitle: false,
        frosted: true,
        onBack: widget.onBack,
        trailing: thread == null
            ? null
            : Semantics(
                button: true,
                label: 'Báo cáo tài khoản',
                child: UniBookSpringPressable(
                  key: const ValueKey<String>('chat_report_peer_button'),
                  onTap: widget.onReportPeer,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: UniBookSpacing.minTouchTarget,
                      minHeight: UniBookSpacing.minTouchTarget,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.alert.bg,
                          borderRadius: UniBookRadius.inputBorderRadius,
                          border: Border.all(
                            color: tokens.alert.accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            UniBookIcon(
                              'flag',
                              size: 14,
                              color: tokens.alert.text,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Báo cáo',
                              style: text.captionTimestamp.copyWith(
                                color: tokens.alert.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
      bottomBar: _buildComposerBar(
        context,
        tokens,
        text,
        bottomSafe: bottomSafe,
      ),
      body: widget.isLoading && widget.detail == null
          ? ListView(
              padding: const EdgeInsets.all(UniBookSpacing.gutter),
              children: const <Widget>[
                UniBookSkeletonBox(height: 74, borderRadius: UniBookRadius.card),
                SizedBox(height: 16),
                UniBookSkeletonBox(height: 68, borderRadius: UniBookRadius.card),
                SizedBox(height: 12),
                UniBookSkeletonBox(height: 68, borderRadius: UniBookRadius.card),
              ],
            )
          : widget.detail == null
              ? Padding(
                  padding: const EdgeInsets.all(UniBookSpacing.gutter),
                  child: UniBookAlertBanner.offline(
                    message: widget.errorMessage ??
                        'Không thể tải cuộc trò chuyện. Vui lòng thử lại.',
                    onRetry: widget.onRetryLoad,
                  ),
                )
              : Column(
                  children: <Widget>[
                    // Pinned Textbook Strip (`06-02`).
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        UniBookSpacing.gutter,
                        8,
                        UniBookSpacing.gutter,
                        6,
                      ),
                      child: _buildPinnedBookStrip(
                        context,
                        tokens,
                        text,
                        widget.detail!,
                      ),
                    ),
                    if (widget.isOffline)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          UniBookSpacing.gutter,
                          2,
                          UniBookSpacing.gutter,
                          6,
                        ),
                        child: Container(
                          key: const ValueKey<String>(
                            'chat_offline_status_pill',
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.brandPrimarySoft,
                            borderRadius: UniBookRadius.pillBorderRadius,
                          ),
                          child: Row(
                            children: <Widget>[
                              UniBookIcon(
                                'cloud_off',
                                size: 16,
                                color: tokens.brandPrimary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Bạn đang ngoại tuyến • Tin mới sẽ lưu vào hàng đợi gửi lại',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.captionTimestamp.copyWith(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (widget.antiScamBannerSlot != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          UniBookSpacing.gutter,
                          4,
                          UniBookSpacing.gutter,
                          6,
                        ),
                        child: widget.antiScamBannerSlot!,
                      ),
                    Expanded(
                      child: ListView(
                        key: const ValueKey<String>('chat_messages_scroll'),
                        padding: const EdgeInsets.fromLTRB(
                          UniBookSpacing.gutter,
                          8,
                          UniBookSpacing.gutter,
                          16,
                        ),
                        children: <Widget>[
                          if (widget.activeHandoverCardSlot != null) ...<Widget>[
                            widget.activeHandoverCardSlot!,
                            const SizedBox(height: 12),
                          ],
                          for (var i = 0;
                              i < widget.detail!.messages.length;
                              i++) ...<Widget>[
                            _buildMessageNode(
                              context,
                              tokens,
                              text,
                              widget.detail!.messages[i],
                            ),
                            if (i + 1 < widget.detail!.messages.length)
                              const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildPinnedBookStrip(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    ChatThreadDetailData detail,
  ) {
    final t = detail.thread;
    return Container(
      key: const ValueKey<String>('chat_pinned_book_card'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          InkWell(
            onTap: widget.onOpenPinnedListing == null
                ? null
                : () => widget.onOpenPinnedListing!(t.listingId),
            borderRadius: UniBookRadius.inputBorderRadius,
            child: Container(
              width: UniBookSpacing.minTouchTarget,
              height: UniBookSpacing.minTouchTarget,
              decoration: BoxDecoration(
                color: tokens.brandPrimarySoft,
                borderRadius: UniBookRadius.inputBorderRadius,
              ),
              alignment: Alignment.center,
              child: Text(
                t.courseCode,
                style: text.captionTimestamp.tabularNums.copyWith(
                  color: tokens.brandPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  t.listingTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.cardTitle,
                ),
                Text(
                  t.listingPriceLabel,
                  style: text.badgeMetadata.tabularNums.copyWith(
                    color: tokens.brandPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (detail.exchangeMode == ListingExchangeMode.swap)
            UniBookBadge.swap('Đang đổi 1–1', warm: true)
          else
            UniBookSpringPressable(
              key: const ValueKey<String>('chat_pinned_meetup_cta'),
              onTap: widget.onOpenMeetupPicker ?? widget.onOpenSwapSheet,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: UniBookSpacing.minTouchTarget,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: tokens.brandPrimarySoft,
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    UniBookIcon(
                      'calendar_month',
                      size: 15,
                      color: tokens.brandPrimary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Chốt hẹn',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.captionTimestamp.copyWith(
                          color: tokens.brandPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageNode(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    ChatMessageItem msg,
  ) {
    if (msg.swapCard != null) {
      return SwapProposalChatCard(
        card: msg.swapCard!,
        onAccept: () => widget.onAcceptSwap(msg.swapCard!.proposalId),
        onCounterOffer: (delta) =>
            widget.onCounterSwap(msg.swapCard!.proposalId, delta),
        onReject: () => widget.onRejectSwap(msg.swapCard!.proposalId),
        onWithdraw: () => widget.onWithdrawSwap(msg.swapCard!.proposalId),
        onPickAlternativeBook: widget.onOpenSwapSheet,
        onOpenMeetupPicker:
            widget.onOpenMeetupPicker ?? widget.onOpenSwapSheet,
      );
    }

    final isQueued = msg.deliveryStatus == ChatMessageDeliveryStatus.queuedOffline;
    final isFlagged = msg.antiScamAlert != null;
    final displayBody = isFlagged ? msg.antiScamAlert!.maskedPreview : msg.text;

    if (!msg.senderIsMe) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 280),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isFlagged
                ? tokens.alert.bg
                : Theme.of(context).colorScheme.surface,
            borderRadius: UniBookRadius.cardBorderRadius,
            border: Border.all(
              color: isFlagged ? tokens.alert.accent : tokens.borderSubtle,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                displayBody,
                style: text.bodyRegular.copyWith(
                  color: isFlagged ? tokens.alert.text : tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                msg.timestampLabel,
                style: text.captionTimestamp.tabularNums.copyWith(
                  color: tokens.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            if (isQueued) ...<Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  UniBookSpringPressable(
                    key: ValueKey<String>(
                      'chat_retry_queued_${msg.clientMessageId}',
                    ),
                    onTap: () => widget.onRetryQueuedMessage(msg),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: UniBookSpacing.minTouchTarget,
                        minHeight: UniBookSpacing.minTouchTarget,
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.alert.bg,
                            borderRadius: UniBookRadius.pillBorderRadius,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              UniBookIcon(
                                'refresh',
                                size: 13,
                                color: tokens.alert.text,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Thử lại',
                                style: text.captionTimestamp.copyWith(
                                  color: tokens.alert.text,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  UniBookSpringPressable(
                    key: ValueKey<String>(
                      'chat_recall_queued_${msg.clientMessageId}',
                    ),
                    onTap: () {
                      widget.onRecallQueuedMessage(msg);
                      UniBookUndoSnackbar.show(
                        context,
                        message: 'Đã thu hồi tin nhắn chờ gửi.',
                        onUndo: widget.onUndoRecallQueued,
                      );
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: UniBookSpacing.minTouchTarget,
                        minHeight: UniBookSpacing.minTouchTarget,
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surfaceSubtle,
                            borderRadius: UniBookRadius.pillBorderRadius,
                          ),
                          child: Text(
                            'Thu hồi',
                            style: text.captionTimestamp.copyWith(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Opacity(
                opacity: isQueued ? 0.65 : 1.0,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 250),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.brandCta,
                    borderRadius: UniBookRadius.cardBorderRadius,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        displayBody,
                        style: text.bodyRegular.copyWith(
                          color: UniBookColors.surfaceCard,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            msg.timestampLabel,
                            style: text.captionTimestamp.tabularNums.copyWith(
                              color: UniBookColors.surfaceCard
                                  .withValues(alpha: 0.95),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const UniBookIcon(
                            'done_all',
                            size: 13,
                            color: UniBookColors.surfaceCard,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (isQueued) ...<Widget>[
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              UniBookIcon('error', size: 13, color: tokens.alert.text),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  msg.offlineQueuedReason ??
                      'Mất kết nối mạng. Tin nhắn đã được lưu vào bộ đệm.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.captionTimestamp.copyWith(color: tokens.alert.text),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildComposerBar(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text, {
    required double bottomSafe,
  }) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        6,
        12,
        10 + bottomSafe,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: tokens.borderSubtle)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                UniBookFilterChip(
                  key: const ValueKey<String>('chat_quick_meetup_chip'),
                  label: 'Hẹn tại trường',
                  leadingIconName: 'school',
                  selected: false,
                  onTap: widget.onOpenMeetupPicker,
                ),
                const SizedBox(width: 8),
                UniBookFilterChip(
                  key: const ValueKey<String>('chat_quick_cod_chip'),
                  label: 'Giao COD đồng kiểm',
                  leadingIconName: 'local_shipping',
                  selected: false,
                  onTap: widget.onOpenCodSetup,
                ),
                const SizedBox(width: 8),
                UniBookFilterChip(
                  key: const ValueKey<String>('chat_quick_swap_chip'),
                  label: 'Đề xuất đổi 1–1',
                  leadingIconName: 'swap_horiz',
                  selected: false,
                  onTap: widget.onOpenSwapSheet,
                ),
                if (widget.onOpenHandoverConfirm != null) ...<Widget>[
                  const SizedBox(width: 8),
                  UniBookFilterChip(
                    key: const ValueKey<String>('chat_quick_confirm_chip'),
                    label: 'Xác nhận đã nhận',
                    leadingIconName: 'task_alt',
                    selected: false,
                    onTap: widget.onOpenHandoverConfirm!,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('chat_message_input'),
                  controller: _composerController,
                  onSubmitted: (_) => _submitText(),
                  decoration: InputDecoration(
                    hintText: widget.isOffline
                        ? 'Đang mất mạng — gửi sẽ lưu vào hàng đợi...'
                        : 'Nhập tin nhắn trao đổi...',
                    isDense: true,
                    filled: true,
                    fillColor: tokens.surfaceSubtle,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: UniBookRadius.inputBorderRadius,
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: 'Gửi tin nhắn',
                child: UniBookSpringPressable(
                  key: const ValueKey<String>('chat_send_button'),
                  onTap: _submitText,
                  child: Container(
                    width: UniBookSpacing.minTouchTarget,
                    height: UniBookSpacing.minTouchTarget,
                    decoration: BoxDecoration(
                      color: tokens.brandCta,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const UniBookIcon(
                      'send',
                      size: 18,
                      color: UniBookColors.surfaceCard,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
