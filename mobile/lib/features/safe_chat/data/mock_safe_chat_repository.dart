import 'dart:async';

import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../../safety/domain/safety_repository.dart';
import '../domain/safe_chat_repository.dart';

/// In-memory queue for unsent messages during offline periods (`06-08`).
class InMemoryOfflineChatQueue implements LocalOfflineChatQueue {
  final List<ChatMessageItem> _queue = <ChatMessageItem>[];

  @override
  List<ChatMessageItem> loadQueued(String threadId) =>
      _queue.where((m) => m.threadId == threadId).toList(growable: false);

  @override
  void enqueue(ChatMessageItem message) {
    _queue.removeWhere((m) => m.clientMessageId == message.clientMessageId);
    _queue.add(message);
  }

  @override
  void remove(String clientMessageId) {
    _queue.removeWhere((m) => m.clientMessageId == clientMessageId);
  }
}

/// Mock implementation of [SafeChatRepository] covering `M-LIST-03`,
/// `M-CHAT-01`, `M-CHAT-02`, `M-CHAT-03`, and `M-CHAT-05`.
class MockSafeChatRepository implements SafeChatRepository {
  /// Creates a [MockSafeChatRepository].
  MockSafeChatRepository({
    required this.readEnv,
    LocalOfflineChatQueue? offlineQueue,
  }) : _offlineQueue = offlineQueue ?? InMemoryOfflineChatQueue();

  final MockEnvironmentConfig Function() readEnv;
  final LocalOfflineChatQueue _offlineQueue;
  final StreamController<ChatMessageItem> _stream =
      StreamController<ChatMessageItem>.broadcast();

  int _msgSeq = 200;
  int _swapSeq = 10;

  final List<ChatThreadSummary> _threads = <ChatThreadSummary>[
    const ChatThreadSummary(
      threadId: 'th-co2003-01',
      peerUserId: 'usr-nam-01',
      peerName: 'Trần Hoàng Nam',
      peerInitials: 'TN',
      peerCohortBadge: 'ĐH Bách Khoa • 4.9 ★',
      peerRating: 4.9,
      isPeerVerified: true,
      isPeerOnline: true,
      courseCode: 'CO2003',
      listingId: 'bk-co2003-01',
      listingTitle: 'Giáo trình CTDL & GT (CO2003)',
      listingPriceLabel: '45.000đ',
      lastMessagePreview: 'Mình mang theo tập đề cương viết tay cho bạn luôn nhé!',
      lastMessageAtLabel: '10:24',
      unreadCount: 1,
    ),
    const ChatThreadSummary(
      threadId: 'th-mt2013-02',
      peerUserId: 'usr-ha-02',
      peerName: 'Lê Thu Hà',
      peerInitials: 'LH',
      peerCohortBadge: 'ĐH Bách Khoa • 4.8 ★',
      peerRating: 4.8,
      isPeerVerified: true,
      isPeerOnline: false,
      courseCode: 'MT2013',
      listingId: 'bk-mt2013-02',
      listingTitle: 'MT2013 • Xác suất Thống kê',
      listingPriceLabel: 'Đổi 1–1',
      lastMessagePreview: 'Bạn muốn đổi cuốn Xác suất Thống kê lấy Giải tích 2 đúng không?',
      lastMessageAtLabel: 'Hôm qua',
      unreadCount: 1,
    ),
    const ChatThreadSummary(
      threadId: 'th-ph1003-03',
      peerUserId: 'usr-bao-03',
      peerName: 'Phạm Quốc Bảo',
      peerInitials: 'PB',
      peerCohortBadge: 'ĐH Bách Khoa • 5.0 ★',
      peerRating: 5.0,
      isPeerVerified: true,
      isPeerOnline: false,
      courseCode: 'PH1003',
      listingId: 'bk-ph1003-swap',
      listingTitle: 'PH1003 • Vật lý Đại cương 1',
      listingPriceLabel: '30.000đ',
      lastMessagePreview: 'Đã giao sách tại sảnh A1. Cảm ơn bạn!',
      lastMessageAtLabel: 'T2',
      unreadCount: 0,
      isCompletedDeal: true,
    ),
  ];

  final Map<String, List<ChatMessageItem>> _messagesByThread =
      <String, List<ChatMessageItem>>{
    'th-co2003-01': <ChatMessageItem>[
      const ChatMessageItem(
        messageId: 'm-1',
        clientMessageId: 'cm-1',
        threadId: 'th-co2003-01',
        senderIsMe: false,
        text:
            'Chào Minh Anh, sách mình bọc bìa kỹ, có highlight sẵn Chương 2 và tặng kèm tập đề cương viết tay nha.',
        timestampLabel: '10:20',
      ),
      const ChatMessageItem(
        messageId: 'm-2',
        clientMessageId: 'cm-2',
        threadId: 'th-co2003-01',
        senderIsMe: true,
        text:
            'Dạ tuyệt quá! Chiều mai tầm 14h mình gặp trực tiếp ở Thư viện Cơ sở 1 nhận sách được không ạ?',
        timestampLabel: '10:22',
      ),
      const ChatMessageItem(
        messageId: 'm-3',
        clientMessageId: 'cm-3',
        threadId: 'th-co2003-01',
        senderIsMe: false,
        text: 'Mình mang theo tập đề cương viết tay cho bạn luôn nhé!',
        timestampLabel: '10:24',
      ),
    ],
    'th-mt2013-02': <ChatMessageItem>[
      const ChatMessageItem(
        messageId: 'm-10',
        clientMessageId: 'cm-10',
        threadId: 'th-mt2013-02',
        senderIsMe: false,
        text: 'Đề xuất đổi giáo trình 1–1',
        timestampLabel: '10:15',
        swapCard: SwapProposalCardData(
          proposalId: 'sw-seed-1',
          offeredListingId: 'bk-mt1005-active',
          offeredCourseCode: 'MT1005',
          offeredTitle: 'MT1005 • Giải tích 2',
          offeredConditionPercent: 90,
          targetListingId: 'bk-mt2013-02',
          targetCourseCode: 'MT2013',
          targetTitle: 'MT2013 • Xác suất TK',
          targetConditionPercent: 88,
          deltaVnd: 15000,
          status: SwapProposalStatus.pending,
          isSenderMe: false,
          remainingTtlLabel: '23:45:10',
        ),
      ),
    ],
    'th-ph1003-03': <ChatMessageItem>[
      const ChatMessageItem(
        messageId: 'm-20',
        clientMessageId: 'cm-20',
        threadId: 'th-ph1003-03',
        senderIsMe: false,
        text: 'Đã giao sách tại sảnh A1. Cảm ơn bạn!',
        timestampLabel: 'T2',
      ),
    ],
  };

  /// MOCK-API [M-CHAT-01]: Giả lập GET /api/v1/chats/threads (`06-01`, `06-06`, `06-07`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-chat-01
  @override
  Future<({CourseAssistantPrompt? assistant, List<ChatThreadSummary> threads})>
      fetchInboxThreads({bool simulateEmpty = false}) {
    return runMockCall(
      readEnv(),
      () async {
        if (simulateEmpty) {
          return (assistant: null, threads: const <ChatThreadSummary>[]);
        }
        return (
          assistant: const CourseAssistantPrompt(
            title: 'Trợ lý Gợi ý Kỳ 2',
            badgeLabel: 'Tự động',
            message:
                'Kỳ tới bạn học CO2003 & MT2013 — Có 4 sách mới từ khóa trên!',
            courseCodes: <String>['CO2003', 'MT2013'],
          ),
          threads: List<ChatThreadSummary>.unmodifiable(_threads),
        );
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-CHAT-02]: Giả lập GET /api/v1/chats/threads/{id}/messages & đọc (`06-02`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-chat-02
  @override
  Future<ChatThreadDetailData> fetchThreadDetail(String threadId) {
    return runMockCall(
      readEnv().copyWith(simulateOffline: false),
      () async {
        final idx = _threads.indexWhere((t) => t.threadId == threadId);
        final thread = idx >= 0 ? _threads[idx] : _threads.first;
        if (idx >= 0) {
          _threads[idx] = thread.copyWith(unreadCount: 0);
        }
        final base = _messagesByThread[thread.threadId] ?? <ChatMessageItem>[];
        final queued = _offlineQueue.loadQueued(thread.threadId);
        return ChatThreadDetailData(
          thread: _threads[idx >= 0 ? idx : 0],
          exchangeMode: thread.listingPriceLabel.contains('Đổi')
              ? ListingExchangeMode.swap
              : ListingExchangeMode.sell,
          messages: <ChatMessageItem>[...base, ...queued],
        );
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-CHAT-03]: Stream giả lập STOMP /topic/chats/{threadId}.
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-chat-03
  @override
  Stream<ChatMessageItem> watchThreadMessages(String threadId) =>
      _stream.stream.where((m) => m.threadId == threadId);

  /// MOCK-API [M-CHAT-03]: Giả lập gửi tin STOMP + đẩy vào queue khi Offline (`06-08`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-chat-03
  @override
  Future<ChatMessageItem> sendMessage({
    required String threadId,
    required String clientMessageId,
    required String text,
    bool enableAutoReply = true,
    String? idempotencyKey,
  }) async {
    final env = readEnv();
    if (env.simulateOffline) {
      final now = DateTime.now();
      final hhMm =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final queued = ChatMessageItem(
        messageId: 'q-$clientMessageId',
        clientMessageId: clientMessageId,
        threadId: threadId,
        senderIsMe: true,
        text: text,
        timestampLabel: hhMm,
        deliveryStatus: ChatMessageDeliveryStatus.queuedOffline,
        offlineQueuedReason: 'Mất kết nối mạng. Tin nhắn đã được lưu vào bộ đệm.',
      );
      _offlineQueue.enqueue(queued);
      throw const OfflineException(
        'Mất kết nối mạng. Tin nhắn đã được lưu vào bộ đệm.',
      );
    }

    final sent = await runMockCall(
      env,
      () async {
        final inspection = ClientAntiScamGuardrail.inspect(text);
        final msg = ChatMessageItem(
          messageId: 'm-${_msgSeq++}',
          clientMessageId: clientMessageId,
          threadId: threadId,
          senderIsMe: true,
          text: text,
          timestampLabel: 'Vừa xong',
          deliveryStatus: ChatMessageDeliveryStatus.sent,
          antiScamAlert: inspection.flagged
              ? ChatAntiScamAlertData(
                  reasonCode: inspection.reasonCode ?? 'BANK_ACCOUNT_OR_QR_DEPOSIT',
                  maskedPreview: inspection.maskedPreview ??
                      '[Nội dung chứa yêu cầu chuyển khoản/QR đã bị che]',
                )
              : null,
        );
        final list = _messagesByThread.putIfAbsent(
          threadId,
          () => <ChatMessageItem>[],
        );
        list.add(msg);
        final idx = _threads.indexWhere((t) => t.threadId == threadId);
        if (idx >= 0) {
          _threads[idx] = _threads[idx].copyWith(
            lastMessagePreview: text,
            lastMessageAtLabel: 'Vừa xong',
          );
        }
        return msg;
      },
      requiresAuth: false,
    );

    if (enableAutoReply && !_stream.isClosed) {
      Future<void>.delayed(const Duration(milliseconds: 50), () {
        if (_stream.isClosed) return;
        final reply = ChatMessageItem(
          messageId: 'm-${_msgSeq++}',
          clientMessageId: 'reply-${DateTime.now().microsecondsSinceEpoch}',
          threadId: threadId,
          senderIsMe: false,
          text: 'Mình đã nhận tin nhắn, bạn cứ hẹn giờ ở thư viện hoặc COD nhé!',
          timestampLabel: 'Vừa xong',
        );
        _messagesByThread[threadId]?.add(reply);
        _stream.add(reply);
      });
    }
    return sent;
  }

  /// MOCK-API [M-CHAT-03]: Thử gửi lại tin trong hàng đợi Offline (`06-08`).
  @override
  Future<ChatMessageItem> retryQueuedMessage(ChatMessageItem message) async {
    final sent = await sendMessage(
      threadId: message.threadId,
      clientMessageId: message.clientMessageId,
      text: message.text,
      enableAutoReply: false,
    );
    _offlineQueue.remove(message.clientMessageId);
    return sent;
  }

  /// MOCK-API [M-CHAT-03]: Thu hồi tin chờ khỏi hàng đợi Offline (`06-08`).
  @override
  Future<void> recallQueuedMessage(String clientMessageId) async {
    _offlineQueue.remove(clientMessageId);
  }

  /// MOCK-API [M-LIST-03]: Giả lập GET /api/v1/me/listings?status=ACTIVE (`05-08`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-03
  @override
  Future<List<SwapOfferCandidate>> fetchMyActiveForSwap({
    bool simulateEmptyStorefront = false,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        if (simulateEmptyStorefront) {
          return const <SwapOfferCandidate>[];
        }
        return const <SwapOfferCandidate>[
          SwapOfferCandidate(
            listingId: 'bk-mt1005-active',
            courseCode: 'MT1005',
            title: 'MT1005 • Giải tích 2',
            conditionPercent: 90,
            freebieBadge: 'Tặng đề cương',
            priceVnd: 45000,
          ),
          SwapOfferCandidate(
            listingId: 'bk-ph1003-swap',
            courseCode: 'PH1003',
            title: 'PH1003 • Vật lý Đại cương 1',
            conditionPercent: 88,
            freebieBadge: null,
            priceVnd: 30000,
          ),
        ];
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-LIST-03]: Giả lập POST /api/v1/swaps/proposals kèm `Idempotency-Key` (`05-08` -> `06-13`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-03
  @override
  Future<ChatMessageItem> proposeOneToOneSwap({
    required String threadId,
    required SwapOfferCandidate offered,
    required int deltaVnd,
    String? note,
    bool simulateConflict409 = false,
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        if (simulateConflict409) {
          throw const Conflict409Exception(
            'Cuốn sách mục tiêu vừa được sinh viên khác chốt mua trước. Hãy chọn cuốn thay thế.',
          );
        }
        final proposal = SwapProposalCardData(
          proposalId: 'sw-${_swapSeq++}',
          offeredListingId: offered.listingId,
          offeredCourseCode: offered.courseCode,
          offeredTitle: offered.title,
          offeredConditionPercent: offered.conditionPercent,
          targetListingId: 'bk-co2003-01',
          targetCourseCode: 'CO2003',
          targetTitle: 'CO2003 • CTDL & GT',
          targetConditionPercent: 92,
          deltaVnd: deltaVnd.clamp(-15000, 15000),
          status: SwapProposalStatus.pending,
          isSenderMe: true,
          remainingTtlLabel: '23:59:50',
          note: note,
        );
        final msg = ChatMessageItem(
          messageId: 'm-${_msgSeq++}',
          clientMessageId: 'sw-${DateTime.now().microsecondsSinceEpoch}',
          threadId: threadId,
          senderIsMe: true,
          text: 'Đề xuất đổi giáo trình 1–1',
          timestampLabel: 'Vừa xong',
          swapCard: proposal,
        );
        _messagesByThread
            .putIfAbsent(threadId, () => <ChatMessageItem>[])
            .add(msg);
        return msg;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-CHAT-05]: Giả lập xử lý 5 trạng thái Thẻ Đề xuất Đổi 1–1 (`06-13`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-chat-05
  @override
  Future<SwapProposalCardData> respondSwapProposal({
    required String threadId,
    required String proposalId,
    required SwapProposalStatus nextStatus,
    int? counterDeltaVnd,
    bool simulateConflict409 = false,
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final list = _messagesByThread[threadId] ?? <ChatMessageItem>[];
        final idx = list.indexWhere((m) => m.swapCard?.proposalId == proposalId);
        if (idx < 0) {
          throw const NotFound404Exception('Không tìm thấy thẻ đề xuất đổi.');
        }
        final current = list[idx].swapCard!;
        final updated = simulateConflict409
            ? current.copyWith(status: SwapProposalStatus.conflictUnavailable)
            : current.copyWith(
                status: nextStatus,
                deltaVnd: counterDeltaVnd?.clamp(-15000, 15000) ??
                    current.deltaVnd,
              );
        list[idx] = list[idx].copyWith(swapCard: updated);
        return updated;
      },
      requiresAuth: false,
    );
  }
}
