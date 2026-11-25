import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/discovery/domain/discovery_repository.dart';
import 'package:unibook_mobile/features/listing_wizard/presentation/listing_wizard_page.dart';
import 'package:unibook_mobile/features/safe_chat/domain/safe_chat_repository.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/inbox_page.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/safe_chat_providers.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/safe_chat_thread_page.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/widgets/propose_book_swap_sheet.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/widgets/swap_proposal_chat_card.dart';

class _PresetMockEnvNotifier extends MockEnvironmentNotifier {
  _PresetMockEnvNotifier(this._initial);

  final MockEnvironmentConfig _initial;

  @override
  MockEnvironmentConfig build() => _initial;
}

class _PresetSafeChatQaNotifier extends SafeChatQaFlagsNotifier {
  _PresetSafeChatQaNotifier(this._initial);

  final SafeChatQaFlags _initial;

  @override
  SafeChatQaFlags build() => _initial;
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

const CourseAssistantPrompt _sampleAssistant = CourseAssistantPrompt(
  title: 'Trợ lý Sách Kỳ 2 — Tự động ghép môn',
  message: 'Có 2 sinh viên vừa đăng CO2003 & MT2013 gần Sảnh H6.',
  badgeLabel: 'CO2003 • MT2013',
  courseCodes: <String>['CO2003', 'MT2013'],
);

const List<ChatThreadSummary> _sampleThreads = <ChatThreadSummary>[
  ChatThreadSummary(
    threadId: 'th-co2003-01',
    peerUserId: 'usr-nam-01',
    peerName: 'Trần Hoàng Nam',
    peerInitials: 'HN',
    peerCohortBadge: 'SV ĐH Bách Khoa (K21) • 4.9 ★',
    peerRating: 4.9,
    isPeerVerified: true,
    isPeerOnline: true,
    courseCode: 'CO2003',
    listingId: 'bk-co2003-01',
    listingTitle: 'Giáo trình Cấu trúc dữ liệu & Giải thuật',
    listingPriceLabel: '65.000đ',
    lastMessagePreview: 'Mình còn bản 92% tặng kèm đề thi cuối kỳ nè.',
    lastMessageAtLabel: '14:20',
    unreadCount: 2,
  ),
  ChatThreadSummary(
    threadId: 'th-mt2013-02',
    peerUserId: 'usr-mai-02',
    peerName: 'Nguyễn Thị Mai',
    peerInitials: 'TM',
    peerCohortBadge: 'SV ĐH KHTN (K22) • 4.8 ★',
    peerRating: 4.8,
    isPeerVerified: true,
    isPeerOnline: false,
    courseCode: 'MT2013',
    listingId: 'bk-mt2013-swap',
    listingTitle: 'Xác suất thống kê — Đề xuất đổi 1–1',
    listingPriceLabel: 'Đổi 1–1',
    lastMessagePreview: 'Đề xuất đổi 1–1 đang chờ phản hồi',
    lastMessageAtLabel: 'Hôm qua',
    unreadCount: 0,
  ),
];

const List<SwapOfferCandidate> _sampleCandidates = <SwapOfferCandidate>[
  SwapOfferCandidate(
    listingId: 'bk-my-1',
    courseCode: 'MT1005',
    title: 'Giáo trình Giải tích 2 — NXB ĐHQG',
    conditionPercent: 90,
    freebieBadge: 'Tặng đề cương',
    priceVnd: 45000,
  ),
  SwapOfferCandidate(
    listingId: 'bk-my-2',
    courseCode: 'PH1003',
    title: 'Vật lý đại cương A1 (kèm bài giải)',
    conditionPercent: 85,
    freebieBadge: null,
    priceVnd: 35000,
  ),
];

SwapProposalCardData _sampleSwapCard(
  SwapProposalStatus status, {
  bool isSenderMe = false,
  int deltaVnd = 0,
}) {
  return SwapProposalCardData(
    proposalId: 'swap-${status.name}-$isSenderMe',
    offeredListingId: 'bk-my-1',
    offeredCourseCode: 'MT1005',
    offeredTitle: 'Giáo trình Giải tích 2',
    offeredConditionPercent: 90,
    targetListingId: 'bk-mt2013-swap',
    targetCourseCode: 'MT2013',
    targetTitle: 'Xác suất thống kê',
    targetConditionPercent: 92,
    deltaVnd: deltaVnd,
    status: status,
    isSenderMe: isSenderMe,
    remainingTtlLabel: 'Còn 23h 45m',
    note: 'Hẹn ở sảnh A1 buổi sáng nha bạn.',
  );
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Cụm 8: Light/Dark & 390x844 / 360x780 overflow matrix', () {
    const viewports = <Size>[Size(390, 844), Size(360, 780)];

    for (final size in viewports) {
      for (final isDark in <bool>[false, true]) {
        final modeLabel = isDark ? 'Dark' : 'Light';
        final vpLabel = '${size.width.toInt()}x${size.height.toInt()}';

        testWidgets(
          '06-01 / 06-06 / 06-07 Inbox states render 0 overflow ($modeLabel $vpLabel)',
          (WidgetTester tester) async {
            await tester.binding.setSurfaceSize(size);
            addTearDown(() => tester.binding.setSurfaceSize(null));

            // 06-06 Skeleton
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: InboxPage(
                  isLoading: true,
                  isVerifiedStudent: true,
                  threads: const <ChatThreadSummary>[],
                  searchQuery: '',
                  onSearchChanged: (_) {},
                  onRetry: () {},
                  onVerifyTap: () {},
                  onOpenAssistantRecommendations: () {},
                  onOpenExplore: () {},
                  onThreadTap: (_) {},
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 50));
            expect(find.byKey(const ValueKey<String>('inbox_skeleton_view')), findsOneWidget);
            expect(tester.takeException(), isNull);

            // 06-07 Empty
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: InboxPage(
                  isLoading: false,
                  isVerifiedStudent: true,
                  threads: const <ChatThreadSummary>[],
                  searchQuery: '',
                  onSearchChanged: (_) {},
                  onRetry: () {},
                  onVerifyTap: () {},
                  onOpenAssistantRecommendations: () {},
                  onOpenExplore: () {},
                  onThreadTap: (_) {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey<String>('inbox_empty_state_card')), findsOneWidget);
            expect(tester.takeException(), isNull);

            // 06-01 Core Inbox
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: InboxPage(
                  isLoading: false,
                  isVerifiedStudent: true,
                  threads: _sampleThreads,
                  assistant: _sampleAssistant,
                  searchQuery: '',
                  onSearchChanged: (_) {},
                  onRetry: () {},
                  onVerifyTap: () {},
                  onOpenAssistantRecommendations: () {},
                  onOpenExplore: () {},
                  onThreadTap: (_) {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey<String>('inbox_course_assistant_card')), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          '06-02 / 06-08 / 06-13 Safe Chat & Swap Cards 5+ states 0 overflow ($modeLabel $vpLabel)',
          (WidgetTester tester) async {
            await tester.binding.setSurfaceSize(size);
            addTearDown(() => tester.binding.setSurfaceSize(null));

            final detail = ChatThreadDetailData(
              thread: _sampleThreads[1],
              exchangeMode: ListingExchangeMode.swap,
              messages: <ChatMessageItem>[
                const ChatMessageItem(
                  messageId: 'm1',
                  clientMessageId: 'cm1',
                  threadId: 'th-mt2013-02',
                  senderIsMe: false,
                  text: 'Bạn muốn đổi cuốn nào vậy?',
                  timestampLabel: '09:10',
                ),
                ChatMessageItem(
                  messageId: 'm2',
                  clientMessageId: 'cm2',
                  threadId: 'th-mt2013-02',
                  senderIsMe: false,
                  text: 'Đề xuất đổi 1–1',
                  timestampLabel: '09:12',
                  swapCard: _sampleSwapCard(
                    SwapProposalStatus.pending,
                    isSenderMe: false,
                    deltaVnd: 15000,
                  ),
                ),
                ChatMessageItem(
                  messageId: 'm3',
                  clientMessageId: 'cm3',
                  threadId: 'th-mt2013-02',
                  senderIsMe: true,
                  text: 'Đề xuất đã gửi',
                  timestampLabel: '09:15',
                  swapCard: _sampleSwapCard(
                    SwapProposalStatus.pending,
                    isSenderMe: true,
                  ),
                ),
                ChatMessageItem(
                  messageId: 'm4',
                  clientMessageId: 'cm4',
                  threadId: 'th-mt2013-02',
                  senderIsMe: true,
                  text: 'Đề xuất đã chấp nhận',
                  timestampLabel: '09:16',
                  swapCard: _sampleSwapCard(SwapProposalStatus.accepted),
                ),
                ChatMessageItem(
                  messageId: 'm5',
                  clientMessageId: 'cm5',
                  threadId: 'th-mt2013-02',
                  senderIsMe: true,
                  text: 'Đề xuất đã thu hồi',
                  timestampLabel: '09:17',
                  swapCard: _sampleSwapCard(SwapProposalStatus.withdrawn),
                ),
                ChatMessageItem(
                  messageId: 'm6',
                  clientMessageId: 'cm6',
                  threadId: 'th-mt2013-02',
                  senderIsMe: true,
                  text: 'Đề xuất hết hạn',
                  timestampLabel: '09:18',
                  swapCard: _sampleSwapCard(SwapProposalStatus.expired24h),
                ),
                ChatMessageItem(
                  messageId: 'm7',
                  clientMessageId: 'cm7',
                  threadId: 'th-mt2013-02',
                  senderIsMe: true,
                  text: 'Xung đột 409',
                  timestampLabel: '09:19',
                  swapCard: _sampleSwapCard(SwapProposalStatus.conflictUnavailable),
                ),
                const ChatMessageItem(
                  messageId: 'local-1',
                  clientMessageId: 'local-c1',
                  threadId: 'th-mt2013-02',
                  senderIsMe: true,
                  text: 'Mình đang gửi khi mất mạng ở hầm xe KTX',
                  timestampLabel: '09:20',
                  deliveryStatus: ChatMessageDeliveryStatus.queuedOffline,
                  offlineQueuedReason: 'Chờ mạng • Nhấn Thử lại',
                ),
              ],
            );

            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: SafeChatThreadPage(
                  isLoading: false,
                  isOffline: true,
                  detail: detail,
                  onRetryLoad: () {},
                  onReportPeer: () {},
                  onSendText: (_) {},
                  onRetryQueuedMessage: (_) {},
                  onRecallQueuedMessage: (_) {},
                  onUndoRecallQueued: () {},
                  onOpenSwapSheet: () {},
                  onAcceptSwap: (_) {},
                  onCounterSwap: (_, _) {},
                  onRejectSwap: (_) {},
                  onWithdrawSwap: (_) {},
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byKey(const ValueKey<String>('chat_offline_status_pill')), findsOneWidget);
            final chatScrollable = find
                .descendant(
                  of: find.byKey(const ValueKey<String>('chat_messages_scroll')),
                  matching: find.byType(Scrollable),
                )
                .first;
            await tester.scrollUntilVisible(
              find.byKey(const ValueKey<String>('chat_retry_queued_local-c1')),
              240,
              scrollable: chatScrollable,
            );
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey<String>('chat_retry_queued_local-c1')), findsOneWidget);
            expect(find.byKey(const ValueKey<String>('chat_recall_queued_local-c1')), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          '05-08 ProposeBookSwapSheet both Candidate & Empty 30s states 0 overflow ($modeLabel $vpLabel)',
          (WidgetTester tester) async {
            await tester.binding.setSurfaceSize(size);
            addTearDown(() => tester.binding.setSurfaceSize(null));

            // Candidate list state
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: Scaffold(
                  body: ProposeBookSwapSheet(
                    targetCourseCode: 'MT2013',
                    targetTitle: 'Xác suất thống kê',
                    targetConditionPercent: 92,
                    peerDisplayName: 'Nguyễn Thị Mai',
                    peerRating: 4.8,
                    candidates: _sampleCandidates,
                    onSubmitSwap: ({required offered, required deltaVnd, note}) async => true,
                    onQuickCreateBook: () {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey<String>('swap_sheet_submit_button')), findsOneWidget);
            expect(tester.takeException(), isNull);

            // Empty storefront 30s CTA state
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: Scaffold(
                  body: ProposeBookSwapSheet(
                    targetCourseCode: 'MT2013',
                    targetTitle: 'Xác suất thống kê',
                    targetConditionPercent: 92,
                    peerDisplayName: 'Nguyễn Thị Mai',
                    peerRating: 4.8,
                    candidates: const <SwapOfferCandidate>[],
                    onSubmitSwap: ({required offered, required deltaVnd, note}) async => true,
                    onQuickCreateBook: () {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey<String>('swap_empty_storefront_state')), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('Cụm 8 E2E Flows', () {
    testWidgets(
      '05-08 empty storefront -> 30s CTA opens /listings/new wizard',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(
                    simulatedLatency: Duration.zero,
                  ),
                ),
              ),
              safeChatQaFlagsProvider.overrideWith(
                () => _PresetSafeChatQaNotifier(
                  const SafeChatQaFlags(
                    simulateSwapEmptyStorefront: true,
                    enableAutoReplyBot: false,
                  ),
                ),
              ),
            ],
            child: const UniBookApp(initialLocation: '/chats/th-mt2013-02'),
          ),
        );
        await tester.pumpAndSettle();

        final swapChip = find.byKey(const ValueKey<String>('chat_quick_swap_chip'));
        await tester.ensureVisible(swapChip);
        await tester.tap(swapChip);
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('swap_empty_storefront_state')), findsOneWidget);

        await tester.tap(find.text('Đăng nhanh cuốn sách (30s)'));
        await tester.pumpAndSettle();

        expect(find.byType(ListingWizardPage), findsOneWidget);
      },
    );

    testWidgets(
      '05-08 -> 06-13 propose swap +15k, counter-offer, withdraw, and Conflict 409',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final container = ProviderContainer(
          overrides: [
            mockEnvProvider.overrideWith(
              () => _PresetMockEnvNotifier(
                const MockEnvironmentConfig(simulatedLatency: Duration.zero),
              ),
            ),
            safeChatQaFlagsProvider.overrideWith(
              () => _PresetSafeChatQaNotifier(
                const SafeChatQaFlags(enableAutoReplyBot: false),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const UniBookApp(initialLocation: '/chats/th-mt2013-02'),
          ),
        );
        await tester.pumpAndSettle();

        // Existing seed card from peer supports Accept
        expect(find.byType(SwapProposalChatCard), findsOneWidget);

        // Open 05-08 and propose a new swap with +15.000đ
        final swapChip = find.byKey(const ValueKey<String>('chat_quick_swap_chip'));
        await tester.ensureVisible(swapChip);
        await tester.tap(swapChip);
        await tester.pumpAndSettle();

        final sheetScrollable = find
            .descendant(
              of: find.byKey(const ValueKey<String>('propose_swap_sheet_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
        final delta15kFinder = find.byKey(const ValueKey<String>('swap_sheet_delta_15000'));
        await tester.scrollUntilVisible(delta15kFinder, 180, scrollable: sheetScrollable);
        await tester.pumpAndSettle();
        await tester.tap(delta15kFinder);
        await tester.pumpAndSettle();

        final submitFinder = find.byKey(const ValueKey<String>('swap_sheet_submit_button'));
        await tester.scrollUntilVisible(submitFinder, 200, scrollable: sheetScrollable);
        await tester.pumpAndSettle();
        await tester.tap(submitFinder);
        await tester.pumpAndSettle();

        final chatScrollable = find
            .descendant(
              of: find.byKey(const ValueKey<String>('chat_messages_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
        final editDeltaFinder = find.text('Sửa mức bù').last;
        await tester.scrollUntilVisible(editDeltaFinder, 220, scrollable: chatScrollable);
        await tester.pumpAndSettle();

        expect(find.byType(SwapProposalChatCard), findsAtLeastNWidgets(1));
        expect(
          find.text('Bù trừ chênh lệch: +15.000đ (Người đề xuất bù thêm)'),
          findsAtLeastNWidgets(1),
        );

        // Sender edits delta -> back to 0đ
        await tester.tap(editDeltaFinder);
        await tester.pumpAndSettle();
        expect(find.text('Đổi ngang 1–1 • Không bù trừ tiền mặt'), findsAtLeastNWidgets(1));

        // Sender withdraws -> RB-05 reopens ACTIVE
        final withdrawFinder = find.text('Thu hồi đề xuất').last;
        await tester.scrollUntilVisible(withdrawFinder, 160, scrollable: chatScrollable);
        await tester.pumpAndSettle();
        await tester.tap(withdrawFinder);
        await tester.pumpAndSettle();
        expect(
          find.text('Cả hai cuốn sách đã tự động mở lại trạng thái Đang mở bán (RB-05).'),
          findsAtLeastNWidgets(1),
        );

        // Enable Conflict 409 QA flag -> scroll up to peer proposal and tap Accept
        container
            .read(safeChatQaFlagsProvider.notifier)
            .setSimulateSwapConflict409(true);
        await tester.pumpAndSettle();

        final acceptFinder = find.text('Chấp nhận đổi 1–1').first;
        await tester.scrollUntilVisible(acceptFinder, -220, scrollable: chatScrollable);
        await tester.pumpAndSettle();
        await tester.tap(acceptFinder);
        await tester.pumpAndSettle();

        expect(
          find.text('Một trong hai cuốn vừa có giao dịch khác. Hai bên đều không bị mất lượt.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '06-08 offline queue: send queued -> retry sent & recall with 8s Undo',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final container = ProviderContainer(
          overrides: [
            mockEnvProvider.overrideWith(
              () => _PresetMockEnvNotifier(
                const MockEnvironmentConfig(
                  simulatedLatency: Duration.zero,
                  simulateOffline: true,
                ),
              ),
            ),
            safeChatQaFlagsProvider.overrideWith(
              () => _PresetSafeChatQaNotifier(
                const SafeChatQaFlags(enableAutoReplyBot: false),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const UniBookApp(initialLocation: '/chats/th-co2003-01'),
          ),
        );
        await tester.pumpAndSettle();

        final chatScrollable = find
            .descendant(
              of: find.byKey(const ValueKey<String>('chat_messages_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;

        // Send first offline message
        await tester.enterText(
          find.byKey(const ValueKey<String>('chat_message_input')),
          'Mình đang ở tầng 1 Sảnh H6 nha',
        );
        await tester.tap(find.byKey(const ValueKey<String>('chat_send_button')));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Mình đang ở tầng 1 Sảnh H6 nha'),
          200,
          scrollable: chatScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('Mình đang ở tầng 1 Sảnh H6 nha'), findsOneWidget);
        expect(find.text('Thử lại'), findsOneWidget);

        // Restore connectivity and tap Thử lại
        container
            .read(mockEnvProvider.notifier)
            .setSimulateOffline(false);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Thử lại').first);
        await tester.pumpAndSettle();
        expect(find.text('Thử lại'), findsNothing);
        // Clear retry feedback snackbar before testing recall.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Turn offline back on -> send 2nd message -> Thu hồi -> Undo
        container
            .read(mockEnvProvider.notifier)
            .setSimulateOffline(true);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('chat_message_input')),
          'Tin nháp chờ mạng để thu hồi',
        );
        await tester.tap(find.byKey(const ValueKey<String>('chat_send_button')));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Tin nháp chờ mạng để thu hồi'),
          200,
          scrollable: chatScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('Tin nháp chờ mạng để thu hồi'), findsOneWidget);
        await tester.tap(find.text('Thu hồi').first);
        await tester.pumpAndSettle();
        expect(find.text('Tin nháp chờ mạng để thu hồi'), findsNothing);

        // Undo recall within 8s
        final undoFinder = find.text('Hoàn tác');
        expect(undoFinder, findsOneWidget);
        await tester.tap(undoFinder);
        await tester.pumpAndSettle();
        expect(find.text('Tin nháp chờ mạng để thu hồi'), findsOneWidget);

        // Wait out 8s Undo snackbar cleanly
        await tester.pump(const Duration(seconds: 9));
        await tester.pumpAndSettle();
      },
    );
  });
}
