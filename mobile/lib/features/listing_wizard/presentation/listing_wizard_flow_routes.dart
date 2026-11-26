import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../splash/presentation/splash_flow_routes.dart';
import '../domain/listing_wizard_repository.dart';
import 'listing_success_page.dart';
import 'listing_wizard_page.dart';
import 'listing_wizard_providers.dart';
import 'my_drafts_and_sold_page.dart';

/// Host connecting `/listings/new` (`05-01`, `05-02`, `05-04`..`05-07`) to Riverpod
/// and routing cleanly to `/listings/success` (`05-03`) or `/my-listings/drafts` (`05-10`).
class ListingWizardHost extends ConsumerWidget {
  /// Creates a [ListingWizardHost].
  const ListingWizardHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(listingWizardControllerProvider);
    final controller = ref.read(listingWizardControllerProvider.notifier);

    if (state.lastActionFeedback != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final msg = ref.read(listingWizardControllerProvider).lastActionFeedback;
        if (msg != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
          controller.clearFeedback();
        }
      });
    }

    Future<void> handleSubmit() async {
      final ok = await controller.submitListing();
      if (ok && context.mounted) {
        context.go(AppRoutes.listingSuccess);
      }
    }

    void handleClose() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    }

    return _DraggableBottomSheetHost(
      isDragDisabled: state.isUploading,
      onDismiss: handleClose,
      child: ListingWizardPage(
        step: state.step,
        draft: state.draft,
        priceGuide: state.priceGuide,
        validationErrors: state.validationErrors,
        firstErrorField: state.firstErrorField,
        errorShakeEpoch: state.errorShakeEpoch,
        isUploading: state.isUploading,
        uploadProgress: state.uploadProgress,
        isOfflineOrTimeoutFallback: state.isOfflineOrTimeoutFallback,
        fallbackBannerMessage: state.fallbackBannerMessage,
        isRunningInBackground: state.isRunningInBackground,
        pendingResumeDraft: state.pendingResumeDraft,
        onAcceptResumeDraft: controller.acceptPendingResumeDraft,
        onDismissResumeDraft: controller.dismissPendingResumeDraft,
        onSaveDraftOnExit: controller.saveDraftOnExit,
        onClose: () {
          controller.saveDraftOnExit();
          handleClose();
        },
        onBackToStep1: controller.goBackToStep1,
      onPickPhoto: (isCover) => controller.pickPhoto(isCover: isCover),
      onRemovePhoto: controller.removePhoto,
      onModeChanged: controller.setMode,
      onCourseSelected: controller.setCourseCode,
      onTitleChanged: controller.setTitle,
      onPriceChanged: controller.setPriceInput,
      onApplySuggestedPrice: controller.applySuggestedPrice,
      onSwapTargetChanged: controller.setSwapTargetCourse,
      onSwapDeltaChanged: controller.setSwapDeltaVnd,
      onConditionPercentChanged: controller.setConditionPercent,
      onConditionNoteChanged: controller.setConditionNote,
      onAddHighlightTag: controller.addHighlightTag,
      onRemoveHighlightTag: controller.removeHighlightTag,
      onFreebieChanged: controller.setFreebieDescription,
      onToggleCampusSpot: controller.toggleCampusSpot,
      onNextStep: controller.validateAndAdvanceStep1,
      onSubmit: () {
        handleSubmit();
      },
      onCancelUpload: controller.cancelUploadNow,
      onContinueInBackground: () {
        controller.continueUploadInBackground();
        handleClose();
      },
      onRetryUpload: () {
        handleSubmit();
      },
      onSaveOfflineDraft: () {
        controller.saveOfflineDraftNow();
        context.pushReplacement(AppRoutes.myDraftsSold);
      },
      ),
    );
  }
}

class _DraggableBottomSheetHost extends StatefulWidget {
  const _DraggableBottomSheetHost({
    required this.child,
    required this.onDismiss,
    this.isDragDisabled = false,
  });

  final Widget child;
  final VoidCallback onDismiss;
  final bool isDragDisabled;

  @override
  State<_DraggableBottomSheetHost> createState() =>
      _DraggableBottomSheetHostState();
}

class _DraggableBottomSheetHostState extends State<_DraggableBottomSheetHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _snapController;
  double _dragOffset = 0.0;
  double _snapStartOffset = 0.0;
  bool _isScrollAtTop = true;
  int? _activePointer;
  Offset _pointerDownPos = Offset.zero;
  bool _isDraggingSheet = false;
  double _velocityY = 0.0;
  DateTime? _lastMoveTime;
  bool _didDismiss = false;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        if (!mounted) return;
        setState(() {
          _dragOffset = _snapStartOffset * (1.0 - _snapController.value);
        });
      });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_didDismiss || widget.isDragDisabled) return;
    _snapController.stop();
    _activePointer = event.pointer;
    _pointerDownPos = event.position;
    _isDraggingSheet = false;
    _velocityY = 0.0;
    _lastMoveTime = DateTime.now();
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (_didDismiss ||
        widget.isDragDisabled ||
        event.pointer != _activePointer) {
      return;
    }

    final now = DateTime.now();
    final dtMs = _lastMoveTime != null
        ? now.difference(_lastMoveTime!).inMicroseconds / 1000.0
        : 16.0;
    _lastMoveTime = now;
    if (dtMs > 0.5) {
      _velocityY = (event.delta.dy / dtMs) * 1000.0;
    }

    if (!_isDraggingSheet) {
      final totalDy = event.position.dy - _pointerDownPos.dy;
      final totalDx = (event.position.dx - _pointerDownPos.dx).abs();
      if (_isScrollAtTop && totalDy > 10.0 && totalDy > totalDx * 1.25) {
        _isDraggingSheet = true;
      } else {
        return;
      }
    }

    final maxHeight = MediaQuery.sizeOf(context).height;
    setState(() {
      _dragOffset = (_dragOffset + event.delta.dy).clamp(0.0, maxHeight);
    });
  }

  void _handlePointerEnd(int pointer) {
    if (pointer != _activePointer) return;
    _activePointer = null;
    if (!_isDraggingSheet) return;
    _isDraggingSheet = false;

    if (_didDismiss || widget.isDragDisabled) return;

    final maxHeight = MediaQuery.sizeOf(context).height;
    final dismissThreshold = math.min(140.0, maxHeight * 0.22);
    if (_dragOffset >= dismissThreshold || _velocityY > 550.0) {
      _didDismiss = true;
      widget.onDismiss();
      return;
    }

    if (_dragOffset > 0.0) {
      _snapStartOffset = _dragOffset;
      _snapController.value = 0.0;
      if (UniBookMotionPolicy.shouldReduceMotion(context)) {
        setState(() {
          _dragOffset = 0.0;
        });
      } else {
        _snapController.animateWith(
          SpringSimulation(
            UniBookMotionTokens.springRelease,
            0.0,
            1.0,
            0.0,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final topPadding = MediaQuery.paddingOf(context).top;

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 &&
            notification.metrics.axis == Axis.vertical) {
          _isScrollAtTop = notification.metrics.pixels <= 0.5;
        }
        return false;
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _handlePointerDown,
        onPointerMove: _handlePointerMove,
        onPointerUp: (event) => _handlePointerEnd(event.pointer),
        onPointerCancel: (event) => _handlePointerEnd(event.pointer),
        child: Transform.translate(
          offset: Offset(0.0, _dragOffset),
          child: ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(_dragOffset > 0.5 ? 24.0 : 0.0),
            ),
            child: Stack(
              children: <Widget>[
                widget.child,
                Positioned(
                  top: topPadding + 4.0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: tokens.borderSubtle.withValues(alpha: 0.9),
                          borderRadius: UniBookRadius.pillBorderRadius,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Host connecting `/listings/success` (`05-03`) after publishing a textbook.
class ListingSuccessHost extends ConsumerWidget {
  /// Creates a [ListingSuccessHost].
  const ListingSuccessHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wizardState = ref.watch(listingWizardControllerProvider);
    final result = wizardState.publishedResult ??
        PublishListingResult(
          listingId: 'bk-co2003-01',
          draft: wizardState.draft,
          autoMatchedStudentsCount: 14,
          campusLabel: 'ĐH Bách Khoa • Cơ sở 1',
        );

    return ListingSuccessPage(
      result: result,
      onViewListing: () {
        final targetId = result.listingId;
        ref.read(listingWizardControllerProvider.notifier).resetWizard();
        context.go(AppRoutes.bookDetailFor(targetId));
      },
      onBackHome: () {
        ref.read(listingWizardControllerProvider.notifier).resetWizard();
        context.go(AppRoutes.home);
      },
    );
  }
}

/// Host connecting `/my-listings/drafts` (`05-10`) to [MyDraftsAndSoldController].
class MyDraftsAndSoldHost extends ConsumerWidget {
  /// Creates a [MyDraftsAndSoldHost].
  const MyDraftsAndSoldHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(myDraftsAndSoldControllerProvider);
    final controller = ref.read(myDraftsAndSoldControllerProvider.notifier);

    return MyDraftsAndSoldPage(
      selectedTabIndex: state.selectedTabIndex,
      draftEntries: state.draftEntries,
      soldEntries: state.soldEntries,
      isLoading: state.isLoading,
      errorMessage: state.errorMessage,
      onRetry: controller.load,
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.home);
        }
      },
      onCreateNew: () => context.push(AppRoutes.listingCreate),
      onSelectTab: controller.setTabIndex,
      onResumeDraft: (draft) {
        ref
            .read(listingWizardControllerProvider.notifier)
            .loadExistingDraft(draft);
        context.push(AppRoutes.listingCreate);
      },
      onDeleteDraft: controller.deleteDraft,
      onRestoreDraft: controller.restoreDraft,
      onReopenListing: (entry) => controller.reopenListing(entry.id),
    );
  }
}
