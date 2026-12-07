package com.unibook.lab.dto.profile;

import com.unibook.lab.dto.listing.StorefrontListingDto;
import java.util.List;
import java.util.UUID;

public record PublicSellerProfileDto(
        UUID sellerId,
        String displayName,
        String initials,
        String campusCohortBadge,
        boolean isVerified,
        double ratingAvg,
        int reviewCount,
        int completedDealsCount,
        String updatedAgoLabel,
        List<StorefrontListingDto> activeListings,
        List<StudentReviewItemDto> recentReviews
) {
}
