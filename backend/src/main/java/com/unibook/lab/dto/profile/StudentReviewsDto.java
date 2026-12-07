package com.unibook.lab.dto.profile;

import java.util.List;
import java.util.UUID;

public record StudentReviewsDto(
        UUID sellerId,
        double ratingAvg,
        int totalCount,
        int fiveStarCount,
        int fourStarCount,
        int sellerRoleCount,
        int buyerRoleCount,
        int swapCount,
        List<StudentReviewItemDto> items
) {
}
