package com.unibook.lab.dto.listing;

import com.unibook.lab.entity.ListingMode;
import java.util.List;
import java.util.UUID;

public record StorefrontListingDto(
        UUID id,
        String courseCode,
        String title,
        String paletteName,
        ListingMode mode,
        int priceVnd,
        int conditionPercent,
        String tab,
        String highlightSummary,
        String freebieSummary,
        int viewsCount,
        int likesCount,
        boolean isHidden,
        boolean hasActiveDeal,
        int daysRemainingInTrash,
        String statusCaption,
        String completedRatingLabel,
        List<StorefrontPhotoDto> photos,
        List<String> highlightTags
) {
}
