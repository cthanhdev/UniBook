package com.unibook.lab.dto.listing;

import com.unibook.lab.entity.ListingMode;
import java.util.List;

public record CreateListingRequestDto(
        ListingMode mode,
        String courseCode,
        String title,
        Integer priceVnd,
        String swapTargetCourse,
        Integer swapDeltaVnd,
        Integer conditionPercent,
        String conditionNote,
        List<String> highlightTags,
        String freebieDescription,
        List<String> campusSpotIds,
        List<ListingImageInputDto> images
) {
}
