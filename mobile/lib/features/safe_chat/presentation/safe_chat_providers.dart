import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../data/mock_safe_chat_repository.dart';
import '../domain/safe_chat_repository.dart';

/// Synchronous QA flags for Cluster 8 (`06-07`, `05-08`, `06-13`).
class SafeChatQaFlags {
  /// Creates [SafeChatQaFlags].
  const SafeChatQaFlags({
    this.simulateInboxEmpty = false,
    this.simulateSwapEmptyStorefront = false,
    this.simulateSwapConflict409 = false,
    this.enableAutoReplyBot = true,
  });

  final bool simulateInboxEmpty;
  final bool simulateSwapEmptyStorefront;
  final bool simulateSwapConflict409;
  final bool enableAutoReplyBot;

  SafeChatQaFlags copyWith({
    bool? simulateInboxEmpty,
    bool? simulateSwapEmptyStorefront,
    bool? simulateSwapConflict409,
    bool? enableAutoReplyBot,
  }) {
    return SafeChatQaFlags(
      simulateInboxEmpty: simulateInboxEmpty ?? this.simulateInboxEmpty,
      simulateSwapEmptyStorefront:
          simulateSwapEmptyStorefront ?? this.simulateSwapEmptyStorefront,
      simulateSwapConflict409:
          simulateSwapConflict409 ?? this.simulateSwapConflict409,
      enableAutoReplyBot: enableAutoReplyBot ?? this.enableAutoReplyBot,
    );
  }
}

/// Controller for [safeChatQaFlagsProvider].
class SafeChatQaFlagsNotifier extends Notifier<SafeChatQaFlags> {
  @override
  SafeChatQaFlags build() => const SafeChatQaFlags();

  void setSimulateInboxEmpty(bool value) =>
      state = state.copyWith(simulateInboxEmpty: value);

  void setSimulateSwapEmptyStorefront(bool value) =>
      state = state.copyWith(simulateSwapEmptyStorefront: value);

  void setSimulateSwapConflict409(bool value) =>
      state = state.copyWith(simulateSwapConflict409: value);

  void setEnableAutoReplyBot(bool value) =>
      state = state.copyWith(enableAutoReplyBot: value);
}

/// Global QA flags provider for Cluster 8.
final safeChatQaFlagsProvider =
    NotifierProvider<SafeChatQaFlagsNotifier, SafeChatQaFlags>(
  SafeChatQaFlagsNotifier.new,
);

/// Offline chat queue swap seam (`ADR-0001`).
final localOfflineChatQueueProvider = Provider<LocalOfflineChatQueue>((ref) {
  return InMemoryOfflineChatQueue();
});

/// Single DI swap point for [SafeChatRepository].
///
/// MOCK-API [M-LIST-03], [M-CHAT-01..03], [M-CHAT-05]:
/// Trả về [MockSafeChatRepository] khi `useMockApi == true`.
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-chat-01
final safeChatRepositoryProvider = Provider<SafeChatRepository>((ref) {
  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);
  final queue = ref.watch(localOfflineChatQueueProvider);
  return MockSafeChatRepository(
    readEnv: () =>
        isDisposed ? const MockEnvironmentConfig() : ref.read(mockEnvProvider),
    offlineQueue: queue,
  );
});

/// State for `06-01` / `06-06` / `06-07` Inbox.
class InboxState {
  /// Creates an [InboxState].
  const InboxState({
    this.isLoading = true,
    this.assistant,
    this.threads = const <ChatThreadSummary>[],
    this.searchQuery = '',
    this.errorMessage,
  });

  final bool isLoading;
  final CourseAssistantPrompt? assistant;
  final List<ChatThreadSummary> threads;
  final String searchQuery;
  final String? errorMessage;

  int get totalUnreadCount =>
      threads.fold<int>(0, (sum, item) => sum + item.unreadCount);

  List<ChatThreadSummary> get filteredThreads {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return threads;
    return threads
        .where(
          (t) =>
              t.peerName.toLowerCase().contains(q) ||
              t.courseCode.toLowerCase().contains(q) ||
              t.listingTitle.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  InboxState copyWith({
    bool? isLoading,
    Object? assistant = _unset,
    List<ChatThreadSummary>? threads,
    String? searchQuery,
    Object? errorMessage = _unset,
  }) {
    return InboxState(
      isLoading: isLoading ?? this.isLoading,
      assistant:
          assistant == _unset ? this.assistant : assistant as CourseAssistantPrompt?,
      threads: threads ?? this.threads,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}

/// Controller driving `06-01` / `06-06` / `06-07` Inbox.
class InboxController extends Notifier<InboxState> {
  @override
  InboxState build() {
    ref.watch(safeChatQaFlagsProvider);
    Future<void>.microtask(load);
    return const InboxState(isLoading: true);
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: true, errorMessage: null);
    final repo = ref.read(safeChatRepositoryProvider);
    final flags = ref.read(safeChatQaFlagsProvider);
    try {
      final res = await repo.fetchInboxThreads(
        simulateEmpty: flags.simulateInboxEmpty,
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        assistant: res.assistant,
        threads: res.threads,
        errorMessage: null,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void markThreadReadLocally(String threadId) {
    state = state.copyWith(
      threads: state.threads
          .map((t) => t.threadId == threadId ? t.copyWith(unreadCount: 0) : t)
          .toList(growable: false),
    );
  }
}

/// Global provider driving `InboxHost` & bottom-nav unread dot.
final inboxControllerProvider = NotifierProvider<InboxController, InboxState>(
  InboxController.new,
);

/// State for `06-02` / `06-08` / `06-13` Safe Chat Thread.
class ChatThreadState {
  /// Creates a [ChatThreadState].
  const ChatThreadState({
    this.isLoading = true,
    this.detail,
    this.isOffline = false,
    this.errorMessage,
    this.lastActionFeedback,
  });

  final bool isLoading;
  final ChatThreadDetailData? detail;
  final bool isOffline;
  final String? errorMessage;
  final String? lastActionFeedback;

  ChatThreadState copyWith({
    bool? isLoading,
    ChatThreadDetailData? detail,
    bool? isOffline,
    Object? errorMessage = _unset,
    Object? lastActionFeedback = _unset,
  }) {
    return ChatThreadState(
      isLoading: isLoading ?? this.isLoading,
      detail: detail ?? this.detail,
      isOffline: isOffline ?? this.isOffline,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
      lastActionFeedback: lastActionFeedback == _unset
          ? this.lastActionFeedback
          : lastActionFeedback as String?,
    );
  }
}

/// Family controller managing an active chat thread (`M-CHAT-02`, `M-CHAT-03`, `M-CHAT-05`).
class ChatThreadController extends Notifier<ChatThreadState> {
  /// Creates a [ChatThreadController] for [threadId].
  ChatThreadController(this.threadId);

  final String threadId;
  StreamSubscription<ChatMessageItem>? _sub;
  ChatMessageItem? _lastRecalledMessage;

  @override
  ChatThreadState build() {
    ref.onDispose(() {
      _sub?.cancel();
    });
    Future<void>.microtask(load);
    return const ChatThreadState(isLoading: true);
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: true, errorMessage: null);
    final repo = ref.read(safeChatRepositoryProvider);
    await _sub?.cancel();
    _sub = repo.watchThreadMessages(threadId).listen((incoming) {
      if (!ref.mounted || state.detail == null) return;
      final existing = state.detail!.messages;
      if (existing.any((m) => m.messageId == incoming.messageId)) return;
      state = state.copyWith(
        detail: ChatThreadDetailData(
          thread: state.detail!.thread,
          exchangeMode: state.detail!.exchangeMode,
          messages: <ChatMessageItem>[...existing, incoming],
        ),
      );
    });
    try {
      final fetched = await repo.fetchThreadDetail(threadId);
      if (!ref.mounted) return;
      ref.read(inboxControllerProvider.notifier).markThreadReadLocally(threadId);
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        detail: fetched,
        errorMessage: null,
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: true,
        errorMessage: e.message,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
    }
  }

  /// Sends a message or queues it offline (`06-08`).
  Future<void> sendText(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || state.detail == null) return;
    final repo = ref.read(safeChatRepositoryProvider);
    final flags = ref.read(safeChatQaFlagsProvider);
    final clientId = 'cm-${DateTime.now().microsecondsSinceEpoch}';

    try {
      final sent = await repo.sendMessage(
        threadId: threadId,
        clientMessageId: clientId,
        text: text,
        enableAutoReply: flags.enableAutoReplyBot,
      );
      if (!ref.mounted || state.detail == null) return;
      state = state.copyWith(
        isOffline: false,
        detail: ChatThreadDetailData(
          thread: state.detail!.thread,
          exchangeMode: state.detail!.exchangeMode,
          messages: <ChatMessageItem>[...state.detail!.messages, sent],
        ),
      );
    } on OfflineException {
      if (!ref.mounted || state.detail == null) return;
      final now = DateTime.now();
      final hhMm =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final queued = ChatMessageItem(
        messageId: 'q-$clientId',
        clientMessageId: clientId,
        threadId: threadId,
        senderIsMe: true,
        text: text,
        timestampLabel: hhMm,
        deliveryStatus: ChatMessageDeliveryStatus.queuedOffline,
        offlineQueuedReason:
            'Mất kết nối mạng lúc $hhMm. Tin nhắn đã được lưu vào bộ đệm.',
      );
      state = state.copyWith(
        isOffline: true,
        detail: ChatThreadDetailData(
          thread: state.detail!.thread,
          exchangeMode: state.detail!.exchangeMode,
          messages: <ChatMessageItem>[...state.detail!.messages, queued],
        ),
      );
    }
  }

  /// Retries sending a queued offline message (`06-08`).
  Future<void> retryQueued(ChatMessageItem msg) async {
    if (state.detail == null) return;
    final repo = ref.read(safeChatRepositoryProvider);
    try {
      final sent = await repo.retryQueuedMessage(msg);
      if (!ref.mounted || state.detail == null) return;
      final next = state.detail!.messages
          .map((m) => m.clientMessageId == msg.clientMessageId ? sent : m)
          .toList(growable: false);
      state = state.copyWith(
        isOffline: false,
        detail: ChatThreadDetailData(
          thread: state.detail!.thread,
          exchangeMode: state.detail!.exchangeMode,
          messages: next,
        ),
        lastActionFeedback: 'Đã gửi lại tin nhắn thành công.',
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isOffline: true, lastActionFeedback: e.message);
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(lastActionFeedback: e.message);
    }
  }

  /// Recalls a queued offline message (`06-08` Tier 1 Undo `8s`).
  Future<void> recallQueued(ChatMessageItem msg) async {
    if (state.detail == null) return;
    _lastRecalledMessage = msg;
    await ref
        .read(safeChatRepositoryProvider)
        .recallQueuedMessage(msg.clientMessageId);
    if (!ref.mounted || state.detail == null) return;
    state = state.copyWith(
      detail: ChatThreadDetailData(
        thread: state.detail!.thread,
        exchangeMode: state.detail!.exchangeMode,
        messages: state.detail!.messages
            .where((m) => m.clientMessageId != msg.clientMessageId)
            .toList(growable: false),
      ),
    );
  }

  /// Restores a recalled queued message on Undo `8s` (`RB-02`).
  void undoRecallQueued() {
    final msg = _lastRecalledMessage;
    if (msg == null || state.detail == null) return;
    ref.read(localOfflineChatQueueProvider).enqueue(msg);
    state = state.copyWith(
      detail: ChatThreadDetailData(
        thread: state.detail!.thread,
        exchangeMode: state.detail!.exchangeMode,
        messages: <ChatMessageItem>[...state.detail!.messages, msg],
      ),
    );
    _lastRecalledMessage = null;
  }

  /// Appends a newly proposed 1-1 swap card (`05-08` -> `06-13`).
  Future<bool> proposeSwap({
    required SwapOfferCandidate offered,
    required int deltaVnd,
    String? note,
  }) async {
    if (state.detail == null) return false;
    final repo = ref.read(safeChatRepositoryProvider);
    final flags = ref.read(safeChatQaFlagsProvider);
    try {
      final msg = await repo.proposeOneToOneSwap(
        threadId: threadId,
        offered: offered,
        deltaVnd: deltaVnd,
        note: note,
        simulateConflict409: flags.simulateSwapConflict409,
      );
      if (!ref.mounted || state.detail == null) return false;
      state = state.copyWith(
        detail: ChatThreadDetailData(
          thread: state.detail!.thread,
          exchangeMode: ListingExchangeMode.swap,
          messages: <ChatMessageItem>[...state.detail!.messages, msg],
        ),
      );
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(lastActionFeedback: e.message);
      return false;
    }
  }

  /// Responds to a 1-1 swap card across all 5 states (`M-CHAT-05`, `06-13`).
  Future<void> respondSwap({
    required String proposalId,
    required SwapProposalStatus nextStatus,
    int? counterDeltaVnd,
  }) async {
    if (state.detail == null) return;
    final repo = ref.read(safeChatRepositoryProvider);
    final flags = ref.read(safeChatQaFlagsProvider);
    try {
      final updated = await repo.respondSwapProposal(
        threadId: threadId,
        proposalId: proposalId,
        nextStatus: nextStatus,
        counterDeltaVnd: counterDeltaVnd,
        simulateConflict409:
            flags.simulateSwapConflict409 &&
            nextStatus == SwapProposalStatus.accepted,
      );
      if (!ref.mounted || state.detail == null) return;
      final nextMsgs = state.detail!.messages
          .map(
            (m) => m.swapCard?.proposalId == proposalId
                ? m.copyWith(swapCard: updated)
                : m,
          )
          .toList(growable: false);
      state = state.copyWith(
        detail: ChatThreadDetailData(
          thread: state.detail!.thread,
          exchangeMode: state.detail!.exchangeMode,
          messages: nextMsgs,
        ),
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(lastActionFeedback: e.message);
    }
  }

  /// Appends an injected message cleanly (used by Cluster 9 Meetup/COD & Cluster 10 Anti-Scam).
  void appendLocalMessage(ChatMessageItem msg) {
    if (state.detail == null) return;
    state = state.copyWith(
      detail: ChatThreadDetailData(
        thread: state.detail!.thread,
        exchangeMode: state.detail!.exchangeMode,
        messages: <ChatMessageItem>[...state.detail!.messages, msg],
      ),
    );
  }

  void clearFeedback() {
    state = state.copyWith(lastActionFeedback: null);
  }
}

/// Family provider driving `SafeChatThreadPage` (`06-02`, `06-08`, `06-13`).
final chatThreadControllerProvider = NotifierProvider.autoDispose.family<
    ChatThreadController, ChatThreadState, String>(
  ChatThreadController.new,
);

const Object _unset = Object();
