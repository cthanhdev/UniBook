package com.unibook.lab.dto.listing;

public record ListingStatePatchDto(
        Boolean hidden,
        Boolean sold
) {
}
