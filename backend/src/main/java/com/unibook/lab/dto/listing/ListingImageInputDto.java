package com.unibook.lab.dto.listing;

public record ListingImageInputDto(
        String objectKey,
        String label,
        Boolean isCover
) {
}
