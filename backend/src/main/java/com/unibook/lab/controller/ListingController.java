package com.unibook.lab.controller;

import com.unibook.lab.dto.book.BookAlternativeDto;
import com.unibook.lab.dto.book.BookDetailDto;
import com.unibook.lab.dto.listing.CreateListingRequestDto;
import com.unibook.lab.dto.listing.PublishListingResponseDto;
import com.unibook.lab.dto.listing.UpdateListingRequestDto;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.service.BookDetailService;
import com.unibook.lab.service.ListingManageService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/**
 * Exposes textbook listing detail, alternative suggestions, creation, and owner update endpoints.
 */
@RestController
@RequestMapping("/api/v1/listings")
@Tag(name = "Book Detail & Listings", description = "Transparent textbook detail, highlight pages, alternatives, and verified seller publishing")
public class ListingController {

    private final BookDetailService bookDetailService;
    private final ListingManageService listingManageService;

    public ListingController(BookDetailService bookDetailService, ListingManageService listingManageService) {
        this.bookDetailService = bookDetailService;
        this.listingManageService = listingManageService;
    }

    @GetMapping("/alternatives")
    @Operation(summary = "Suggest active textbook alternatives sharing the same course code (M-BOOK-02)")
    public List<BookAlternativeDto> getAlternatives(
            @RequestParam String courseCode,
            @RequestParam(required = false) UUID excludeListingId,
            @RequestParam(defaultValue = "4") int limit
    ) {
        return bookDetailService.getAlternatives(courseCode, excludeListingId, limit);
    }

    @GetMapping("/{listingId}")
    @Operation(summary = "Get transparent textbook detail and highlight pages (M-BOOK-01)")
    public BookDetailDto getBookDetail(
            @PathVariable UUID listingId,
            @AuthenticationPrincipal AuthenticatedUser principal
    ) {
        return bookDetailService.getBookDetail(listingId, principal);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Create and publish a textbook listing (M-LIST-01, Verified Gate 403)")
    public PublishListingResponseDto createListing(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @RequestBody CreateListingRequestDto request
    ) {
        if (principal == null) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc chưa xác thực.");
        }
        return listingManageService.createListing(principal.userId(), request);
    }

    @PatchMapping("/{listingId}")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Update an existing listing owned by the verified seller (M-LIST-01)")
    public BookDetailDto updateListing(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable UUID listingId,
            @RequestBody UpdateListingRequestDto request
    ) {
        if (principal == null) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc chưa xác thực.");
        }
        return listingManageService.updateListing(principal.userId(), listingId, request);
    }
}
