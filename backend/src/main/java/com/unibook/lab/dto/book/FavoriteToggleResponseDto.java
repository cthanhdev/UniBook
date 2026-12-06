package com.unibook.lab.dto.book;

import java.util.UUID;

public record FavoriteToggleResponseDto(
        UUID listingId,
        boolean isFavorite,
        int favoriteCount
) {
}
