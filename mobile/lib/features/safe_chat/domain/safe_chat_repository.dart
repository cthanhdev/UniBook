import '../../discovery/domain/discovery_repository.dart';

/// Pinned Next-Semester Assistant banner shown atop `06-01` Inbox.
class CourseAssistantPrompt {
  /// Creates a [CourseAssistantPrompt].
  const CourseAssistantPrompt({
    required this.title,
    required this.message,
    required this.badgeLabel,
    required this.courseCodes,
  });

  final String title;
  final String message;
  final String badgeLabel;
  final List<String> courseCodes;
}

/// Summary row for a chat thread in `06-01` Inbox (`M-CHAT-01`).
class ChatThreadSummary {
  /// Creates a [ChatThreadSummary].
  const ChatThreadSummary({
    required this.threadId,
    required this.peerUserId,
    required this.peerName,
    required this.peerInitials,
    required this.peerCohortBadge,
    required this.peerRating,
    required this.isPeerVerified,
    required this.isPeerOnline,
    required this.courseCode,
    required this.listingId,
    required this.listingTitle,
    required this.listingPriceLabel,
    required this.lastMessagePreview,
    required this.lastMessageAtLabel,
    required this.unreadCount,
    this.isCompletedDeal = false,
    this.isListingUnavailable = false,
  });

  final String threadId;
  final String peerUserId;
  final String peerName;
  final String peerInitials;
  final String peerCohortBadge;
  final double peerRating;
  final bool isPeerVerified;
  final bool isPeerOnline;
  final String courseCode;
  final String listingId;
  final String listingTitle;
  final String listingPriceLabel;
  final String lastMessagePreview;
  final String lastMessageAtLabel;
  final int unreadCount;
  final bool isCompletedDeal;
  final bool isListingUnavailable;

  ChatThreadSummary copyWith({
    String? lastMessagePreview,
    String? lastMessageAtLabel,
    int? unreadCount,
    bool? isListingUnavailable,
  }) {
    return ChatThreadSummary(
      threadId: threadId,
      peerUserId: peerUserId,
      peerName: peerName,
      peerInitials: peerInitials,
      peerCohortBadge: peerCohortBadge,
      peerRating: peerRating,
      isPeerVerified: isPeerVerified,
      isPeerOnline: isPeerOnline,
      courseCode: courseCode,
      listingId: listingId,
      listingTitle: listingTitle,
      listingPriceLabel: listingPriceLabel,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastMessageAtLabel: lastMessageAtLabel ?? this.lastMessageAtLabel,
      unreadCount: unreadCount ?? this.unreadCount,
      isCompletedDeal: isCompletedDeal,
      isListingUnavailable: isListingUnavailable ?? this.isListingUnavailable,
    );
  }
}

/// Delivery state of an outgoing/incoming message (`06-02`, `06-08`).
enum ChatMessageDeliveryStatus {
  sending,
  sent,
  queuedOffline,
  failed,
}

/// Five + expiry/conflict states of `06-13` 1-1 Swap Proposal Chat Card (`M-CHAT-05`).
enum SwapProposalStatus {
  pending,
  accepted,
  counterOffered,
  rejected,
  withdrawn,
  expired24h,
  conflictUnavailable,
}

/// Offered active listing option inside `05-08` Propose Swap Sheet (`M-LIST-03`).
class SwapOfferCandidate {
  /// Creates a [SwapOfferCandidate].
  const SwapOfferCandidate({
    required this.listingId,
    required this.courseCode,
    required this.title,
    required this.conditionPercent,
    required this.freebieBadge,
    required this.priceVnd,
  });

  final String listingId;
  final String courseCode;
  final String title;
  final int conditionPercent;
  final String? freebieBadge;
  final int priceVnd;
}

/// Bidirectional 1-1 Textbook Swap Card embedded in chat (`06-13`, `M-CHAT-05`).
class SwapProposalCardData {
  /// Creates a [SwapProposalCardData].
  const SwapProposalCardData({
    required this.proposalId,
    required this.offeredListingId,
    required this.offeredCourseCode,
    required this.offeredTitle,
    required this.offeredConditionPercent,
    required this.targetListingId,
    required this.targetCourseCode,
    required this.targetTitle,
    required this.targetConditionPercent,
    required this.deltaVnd,
    required this.status,
    required this.isSenderMe,
    required this.remainingTtlLabel,
    this.note,
  });

  final String proposalId;
  final String offeredListingId;
  final String offeredCourseCode;
  final String offeredTitle;
  final int offeredConditionPercent;
  final String targetListingId;
  final String targetCourseCode;
  final String targetTitle;
  final int targetConditionPercent;

  /// Positive means sender tops up (`+15.000đ`), negative means peer tops up.
  final int deltaVnd;
  final SwapProposalStatus status;
  final bool isSenderMe;
  final String remainingTtlLabel;
  final String? note;

  SwapProposalCardData copyWith({
    int? deltaVnd,
    SwapProposalStatus? status,
    String? note,
  }) {
    return SwapProposalCardData(
      proposalId: proposalId,
      offeredListingId: offeredListingId,
      offeredCourseCode: offeredCourseCode,
      offeredTitle: offeredTitle,
      offeredConditionPercent: offeredConditionPercent,
      targetListingId: targetListingId,
      targetCourseCode: targetCourseCode,
      targetTitle: targetTitle,
      targetConditionPercent: targetConditionPercent,
      deltaVnd: deltaVnd ?? this.deltaVnd,
      status: status ?? this.status,
      isSenderMe: isSenderMe,
      remainingTtlLabel: remainingTtlLabel,
      note: note ?? this.note,
    );
  }
}

/// Anti-scam alert metadata plugged in cleanly at Cluster 10 (`06-03`, `M-CHAT-04`).
class ChatAntiScamAlertData {
  /// Creates a [ChatAntiScamAlertData].
  const ChatAntiScamAlertData({
    required this.reasonCode,
    required this.maskedPreview,
  });

  final String reasonCode;
  final String maskedPreview;
}

/// Individual chat message bubble or embedded interactive swap card.
class ChatMessageItem {
  /// Creates a [ChatMessageItem].
  const ChatMessageItem({
    required this.messageId,
    required this.clientMessageId,
    required this.threadId,
    required this.senderIsMe,
    required this.text,
    required this.timestampLabel,
    this.deliveryStatus = ChatMessageDeliveryStatus.sent,
    this.swapCard,
    this.antiScamAlert,
    this.offlineQueuedReason,
  });

  final String messageId;
  final String clientMessageId;
  final String threadId;
  final bool senderIsMe;
  final String text;
  final String timestampLabel;
  final ChatMessageDeliveryStatus deliveryStatus;
  final SwapProposalCardData? swapCard;
  final ChatAntiScamAlertData? antiScamAlert;
  final String? offlineQueuedReason;

  ChatMessageItem copyWith({
    ChatMessageDeliveryStatus? deliveryStatus,
    SwapProposalCardData? swapCard,
    ChatAntiScamAlertData? antiScamAlert,
  }) {
    return ChatMessageItem(
      messageId: messageId,
      clientMessageId: clientMessageId,
      threadId: threadId,
      senderIsMe: senderIsMe,
      text: text,
      timestampLabel: timestampLabel,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      swapCard: swapCard ?? this.swapCard,
      antiScamAlert: antiScamAlert ?? this.antiScamAlert,
      offlineQueuedReason: offlineQueuedReason,
    );
  }
}

/// Loaded thread payload (`06-02`, `M-CHAT-02`).
class ChatThreadDetailData {
  /// Creates a [ChatThreadDetailData].
  const ChatThreadDetailData({
    required this.thread,
    required this.messages,
    this.exchangeMode = ListingExchangeMode.sell,
  });

  final ChatThreadSummary thread;
  final List<ChatMessageItem> messages;
  final ListingExchangeMode exchangeMode;
}

/// Local offline message queue seam (`ADR-0001`, `06-08`).
abstract class LocalOfflineChatQueue {
  List<ChatMessageItem> loadQueued(String threadId);
  void enqueue(ChatMessageItem message);
  void remove(String clientMessageId);
}

/// Boundary for Cluster 8 Inbox, Safe Chat, Offline Queue & 1-1 Swap (`M-LIST-03`, `M-CHAT-01..03`, `M-CHAT-05`).
abstract class SafeChatRepository {
  Future<({CourseAssistantPrompt? assistant, List<ChatThreadSummary> threads})>
      fetchInboxThreads({bool simulateEmpty = false});

  Future<ChatThreadDetailData> fetchThreadDetail(String threadId);

  Stream<ChatMessageItem> watchThreadMessages(String threadId);

  Future<ChatMessageItem> sendMessage({
    required String threadId,
    required String clientMessageId,
    required String text,
    bool enableAutoReply = true,
    String? idempotencyKey,
  });

  Future<ChatMessageItem> retryQueuedMessage(ChatMessageItem message);

  Future<void> recallQueuedMessage(String clientMessageId);

  Future<List<SwapOfferCandidate>> fetchMyActiveForSwap({
    bool simulateEmptyStorefront = false,
  });

  Future<ChatMessageItem> proposeOneToOneSwap({
    required String threadId,
    required SwapOfferCandidate offered,
    required int deltaVnd,
    String? note,
    bool simulateConflict409 = false,
    String? idempotencyKey,
  });

  Future<SwapProposalCardData> respondSwapProposal({
    required String threadId,
    required String proposalId,
    required SwapProposalStatus nextStatus,
    int? counterDeltaVnd,
    bool simulateConflict409 = false,
    String? idempotencyKey,
  });
}
