package com.unibook.lab.controller;

import com.unibook.lab.dto.book.BookAlternativeDto;
import com.unibook.lab.dto.book.BookDetailDto;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.service.BookDetailService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import java.util.UUID;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Exposes textbook listing detail and alternative suggestion endpoints.
 */
@RestController
@RequestMapping("/api/v1/listings")
@Tag(name = "Book Detail & Listings", description = "Transparent textbook detail, highlight pages, and course alternatives")
public class ListingController {

    private final BookDetailService bookDetailService;

    public ListingController(BookDetailService bookDetailService) {
        this.bookDetailService = bookDetailService;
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
}
