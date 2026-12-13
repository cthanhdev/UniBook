package com.unibook.lab.dto.discovery;

import com.unibook.lab.entity.ListingMode;
import java.util.UUID;

public record ListingSummaryDto(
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
        String highlightLabel,
        String freebieLabel,
        String sellerName,
        String sellerInitials,
        boolean isSellerVerified,
        double sellerRating,
        boolean useWarmSellerAvatar,
        String campusId,
        boolean isFavorite,
        String coverImageUrl
) {
}
