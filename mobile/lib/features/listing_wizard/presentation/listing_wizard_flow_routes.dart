import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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

    return ListingWizardPage(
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
      onClose: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.home);
        }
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
      onContinueInBackground: controller.continueUploadInBackground,
      onRetryUpload: () {
        handleSubmit();
      },
      onSaveOfflineDraft: () {
        controller.saveOfflineDraftNow();
        context.pushReplacement(AppRoutes.myDraftsSold);
      },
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
