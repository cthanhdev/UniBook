package com.unibook.lab.controller;

import com.unibook.lab.dto.book.BookAlternativeDto;
import com.unibook.lab.dto.book.BookDetailDto;
import com.unibook.lab.dto.listing.CreateListingRequestDto;
import com.unibook.lab.dto.listing.ListingStatePatchDto;
import com.unibook.lab.dto.listing.PermanentDeleteRequestDto;
import com.unibook.lab.dto.listing.PublishListingResponseDto;
import com.unibook.lab.dto.listing.StorefrontListingDto;
import com.unibook.lab.dto.listing.UpdateListingRequestDto;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.service.BookDetailService;
import com.unibook.lab.service.IdempotencyService;
import com.unibook.lab.service.ListingManageService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/**
 * Exposes textbook listing detail, alternative suggestions, creation, owner update,
 * and 4-tab storefront lifecycle endpoints.
 */
@RestController
@RequestMapping("/api/v1")
@Tag(name = "Book Detail & Listings", description = "Textbook detail, verified publishing, and 4-tab storefront lifecycle")
public class ListingController {

    private final BookDetailService bookDetailService;
    private final ListingManageService listingManageService;
    private final IdempotencyService idempotencyService;

    public ListingController(
            BookDetailService bookDetailService,
            ListingManageService listingManageService,
            IdempotencyService idempotencyService
    ) {
        this.bookDetailService = bookDetailService;
        this.listingManageService = listingManageService;
        this.idempotencyService = idempotencyService;
    }

    @GetMapping("/listings/alternatives")
    @Operation(summary = "Suggest active textbook alternatives sharing the same course code (M-BOOK-02)")
    public List<BookAlternativeDto> getAlternatives(
            @RequestParam String courseCode,
            @RequestParam(required = false) UUID excludeListingId,
            @RequestParam(defaultValue = "4") int limit
    ) {
        return bookDetailService.getAlternatives(courseCode, excludeListingId, limit);
    }

    @GetMapping("/listings/{listingId}")
    @Operation(summary = "Get transparent textbook detail and highlight pages (M-BOOK-01)")
    public BookDetailDto getBookDetail(
            @PathVariable UUID listingId,
            @AuthenticationPrincipal AuthenticatedUser principal
    ) {
        return bookDetailService.getBookDetail(listingId, principal);
    }

    @PostMapping("/listings")
    @ResponseStatus(HttpStatus.CREATED)
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Create and publish a textbook listing (M-LIST-01, Verified Gate 403)")
    public PublishListingResponseDto createListing(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKey,
            @Valid @RequestBody CreateListingRequestDto request
    ) {
        UUID userId = requireUserId(principal);
        return idempotencyService.execute(
                userId.toString(),
                "POST:/api/v1/listings",
                idempotencyKey,
                request,
                PublishListingResponseDto.class,
                () -> listingManageService.createListing(userId, request)
        );
    }

    @PatchMapping("/listings/{listingId}")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Update an existing listing owned by the verified seller (M-LIST-01)")
    public BookDetailDto updateListing(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable UUID listingId,
            @Valid @RequestBody UpdateListingRequestDto request
    ) {
        return listingManageService.updateListing(requireUserId(principal), listingId, request);
    }

    @GetMapping("/me/listings")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Get seller's 4-tab storefront listings filtered by optional status (M-LIST-04)")
    public List<StorefrontListingDto> getMyStorefront(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @RequestParam(required = false) ListingStatus status
    ) {
        return listingManageService.getMyStorefront(requireUserId(principal), status);
    }

    @PatchMapping("/listings/{listingId}/state")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Toggle listing visibility (hidden) or sold/relist state (M-LIST-04)")
    public StorefrontListingDto patchListingState(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable UUID listingId,
            @Valid @RequestBody ListingStatePatchDto request
    ) {
        return listingManageService.patchListingState(requireUserId(principal), listingId, request);
    }

    @DeleteMapping("/listings/{listingId}")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Soft-delete listing to 30-day Trash with 409 active deal guard (M-LIST-04)")
    public StorefrontListingDto softDeleteListing(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable UUID listingId
    ) {
        return listingManageService.softDeleteListing(requireUserId(principal), listingId);
    }

    @PostMapping("/listings/{listingId}/restore")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Restore a TRASH listing back to ACTIVE (M-LIST-04)")
    public StorefrontListingDto restoreListing(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable UUID listingId
    ) {
        return listingManageService.restoreListing(requireUserId(principal), listingId);
    }

    @DeleteMapping("/listings/{listingId}/permanent")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Permanently delete a TRASH listing and clean up MinIO objects (M-LIST-04)")
    public void permanentDeleteListing(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable UUID listingId,
            @Valid @RequestBody PermanentDeleteRequestDto request
    ) {
        listingManageService.permanentDeleteListing(requireUserId(principal), listingId, request);
    }

    private UUID requireUserId(AuthenticatedUser principal) {
        if (principal == null) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc chưa xác thực.");
        }
        return principal.userId();
    }
}
