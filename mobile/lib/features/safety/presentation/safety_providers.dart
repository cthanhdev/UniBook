import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../data/mock_safety_repository.dart';
import '../domain/safety_repository.dart';

/// Synchronous QA flags for Cluster 10 (`06-03`, `06-12`, `07-04..05`, `08-03`).
class SafetyQaFlags {
  /// Creates [SafetyQaFlags].
  const SafetyQaFlags({
    this.simulateEvidenceUploadTimeout15s = false,
  });

  final bool simulateEvidenceUploadTimeout15s;

  SafetyQaFlags copyWith({bool? simulateEvidenceUploadTimeout15s}) {
    return SafetyQaFlags(
      simulateEvidenceUploadTimeout15s: simulateEvidenceUploadTimeout15s ??
          this.simulateEvidenceUploadTimeout15s,
    );
  }
}

/// Controller for [safetyQaFlagsProvider].
class SafetyQaFlagsNotifier extends Notifier<SafetyQaFlags> {
  @override
  SafetyQaFlags build() => const SafetyQaFlags();

  void setSimulateEvidenceUploadTimeout15s(bool v) =>
      state = state.copyWith(simulateEvidenceUploadTimeout15s: v);
}

/// Global QA flags provider for Cluster 10.
final safetyQaFlagsProvider =
    NotifierProvider<SafetyQaFlagsNotifier, SafetyQaFlags>(
  SafetyQaFlagsNotifier.new,
);

/// OS Adapter swap seam for safety evidence photos (`ADR-0001`).
final safetyEvidencePickerProvider =
    Provider<SafetyEvidencePickerAdapter>((ref) {
  return MockSafetyEvidencePickerAdapter();
});

/// Single DI swap point for [SafetyRepository].
///
/// MOCK-API [M-CHAT-04], [M-SAFE-01..04]:
/// Trả về [MockSafetyRepository] khi `useMockApi == true`.
final safetyRepositoryProvider = Provider<SafetyRepository>((ref) {
  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);
  return MockSafetyRepository(
    readEnv: () {
      final base =
          isDisposed ? const MockEnvironmentConfig() : ref.read(mockEnvProvider);
      final qa =
          isDisposed ? const SafetyQaFlags() : ref.read(safetyQaFlagsProvider);
      return qa.simulateEvidenceUploadTimeout15s
          ? base.copyWith(simulateUploadTimeout15s: true)
          : base;
    },
  );
});

/// State for `08-03` Safety Center & Blocked Accounts (`M-SAFE-03`).
class BlockedAccountsState {
  /// Creates a [BlockedAccountsState].
  const BlockedAccountsState({
    this.isLoading = true,
    this.items = const <BlockedAccountEntry>[],
    this.errorMessage,
  });

  final bool isLoading;
  final List<BlockedAccountEntry> items;
  final String? errorMessage;

  BlockedAccountsState copyWith({
    bool? isLoading,
    List<BlockedAccountEntry>? items,
    Object? errorMessage = _unset,
  }) {
    return BlockedAccountsState(
      isLoading: isLoading ?? this.isLoading,
      items: items ?? this.items,
      errorMessage:
          errorMessage == _unset ? this.errorMessage : errorMessage as String?,
    );
  }
}

/// Controller driving `08-03` Blocked Accounts list & Tier 2 unblock.
class BlockedAccountsController extends Notifier<BlockedAccountsState> {
  @override
  BlockedAccountsState build() {
    Future<void>.microtask(load);
    return const BlockedAccountsState(isLoading: true);
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    final repo = ref.read(safetyRepositoryProvider);
    try {
      final list = await repo.fetchBlockedAccounts();
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, items: list, errorMessage: null);
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  Future<void> unblock(String userId) async {
    final repo = ref.read(safetyRepositoryProvider);
    try {
      final list = await repo.unblockAccount(userId);
      if (!ref.mounted) return;
      state = state.copyWith(items: list, errorMessage: null);
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(errorMessage: e.message);
    }
  }

  /// Restores a recently unblocked account during the 8s Undo window (`RB-02`).
  void restoreBlocked(BlockedAccountEntry entry) {
    if (state.items.any((e) => e.userId == entry.userId)) return;
    state = state.copyWith(
      items: <BlockedAccountEntry>[entry, ...state.items],
      errorMessage: null,
    );
  }
}

/// Provider driving `08-03` Safety Center (`M-SAFE-03`).
final blockedAccountsControllerProvider =
    NotifierProvider<BlockedAccountsController, BlockedAccountsState>(
  BlockedAccountsController.new,
);

const Object _unset = Object();
