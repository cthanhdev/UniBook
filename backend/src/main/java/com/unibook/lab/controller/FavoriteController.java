package com.unibook.lab.controller;

import com.unibook.lab.dto.book.FavoriteListingDto;
import com.unibook.lab.dto.book.FavoriteToggleResponseDto;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.service.FavoriteService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import java.util.UUID;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Exposes idempotent favorite toggle and saved favorites list endpoints.
 */
@RestController
@RequestMapping("/api/v1")
@Tag(name = "Favorites", description = "Save, remove, and list favorite textbooks")
public class FavoriteController {

    private final FavoriteService favoriteService;

    public FavoriteController(FavoriteService favoriteService) {
        this.favoriteService = favoriteService;
    }

    @PutMapping("/favorites/{listingId}")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Add textbook to favorites idempotently (M-BOOK-03)")
    public FavoriteToggleResponseDto addFavorite(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable UUID listingId
    ) {
        return favoriteService.addFavorite(requireUserId(principal), listingId);
    }

    @DeleteMapping("/favorites/{listingId}")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Remove textbook from favorites idempotently (M-BOOK-03)")
    public FavoriteToggleResponseDto removeFavorite(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable UUID listingId
    ) {
        return favoriteService.removeFavorite(requireUserId(principal), listingId);
    }

    @GetMapping("/me/favorites")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "List saved favorite textbooks (M-BOOK-04)")
    public List<FavoriteListingDto> getMyFavorites(@AuthenticationPrincipal AuthenticatedUser principal) {
        return favoriteService.getMyFavorites(requireUserId(principal));
    }

    private UUID requireUserId(AuthenticatedUser principal) {
        if (principal == null) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc chưa xác thực.");
        }
        return principal.userId();
    }
}
