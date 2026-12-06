package com.unibook.lab.dto.book;

import java.util.List;
import java.util.UUID;

public record BookSellerSummaryDto(
        UUID sellerId,
        String displayName,
        String initials,
        String campusCohortBadge,
        boolean isVerified,
        double rating,
        int ratingCount,
        String responseRateLabel,
        List<String> handoffSpots,
        boolean useWarmAvatar
) {
}
