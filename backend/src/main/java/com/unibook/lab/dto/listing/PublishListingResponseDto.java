package com.unibook.lab.dto.listing;

import java.util.UUID;

public record PublishListingResponseDto(
        UUID listingId,
        int autoMatchedStudentsCount,
        String campusLabel
) {
}
