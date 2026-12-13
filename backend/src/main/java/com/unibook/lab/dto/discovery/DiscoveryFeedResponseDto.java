package com.unibook.lab.dto.discovery;

import java.util.List;

public record DiscoveryFeedResponseDto(
        List<ListingSummaryDto> items,
        int totalCampusBooks,
        int nextSemesterMatchCount,
        boolean isNewCampusEmpty,
        boolean hasPartialBannerError,
        int page,
        int size,
        long totalElements,
        int totalPages,
        boolean hasNext
) {
}
