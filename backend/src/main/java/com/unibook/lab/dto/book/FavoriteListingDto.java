package com.unibook.lab.dto.book;

import com.unibook.lab.entity.ListingMode;
import java.util.UUID;

public record FavoriteListingDto(
        UUID id,
        String courseCode,
        String title,
        String coverShortTitle,
        String coverSubtitle,
        String paletteName,
        ListingMode mode,
        int priceVnd,
        String exchangeLabel,
        int conditionPercent,
        String highlightTag,
        String freebieTag,
        String sellerName,
        String sellerInitials,
        double sellerRating,
        String status,
        String savedAtLabel
) {
}
