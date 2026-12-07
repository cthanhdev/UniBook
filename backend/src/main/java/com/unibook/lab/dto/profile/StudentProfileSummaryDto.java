package com.unibook.lab.dto.profile;

import java.util.UUID;

public record StudentProfileSummaryDto(
        UUID userId,
        String displayName,
        String initials,
        String universityBadge,
        boolean isVerified,
        double ratingAvg,
        int reviewCount,
        String semesterLabel,
        int activeCount,
        int soldCount,
        int favoriteCount,
        String featuredListingTitle,
        String featuredCourseCode,
        String featuredPriceLabel,
        Integer featuredConditionPercent
) {
}
