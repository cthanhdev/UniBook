package com.unibook.lab.dto.profile;

import java.util.UUID;

public record StudentReviewItemDto(
        UUID id,
        String reviewerName,
        String reviewerInitials,
        String reviewerCohortBadge,
        double rating,
        String timeAgoLabel,
        String courseCode,
        String handoffBadgeLabel,
        boolean isSwap,
        boolean isSellerRole,
        String comment
) {
}
