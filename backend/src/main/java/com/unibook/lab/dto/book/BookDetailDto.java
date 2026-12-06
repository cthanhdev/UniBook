package com.unibook.lab.dto.book;

import com.unibook.lab.entity.ListingMode;
import java.util.List;
import java.util.UUID;

public record BookDetailDto(
        UUID id,
        String courseCode,
        String title,
        String coverShortTitle,
        String coverSubtitle,
        String publisherTag,
        String paletteName,
        String postedAgoLabel,
        ListingMode mode,
        int priceVnd,
        Integer originalPriceVnd,
        String exchangeTargetLabel,
        int conditionPercent,
        String conditionDescription,
        List<HighlightPageDto> highlightPages,
        String freebieDescription,
        BookSellerSummaryDto seller,
        String status,
        boolean isFavorite,
        int favoriteCount,
        int viewsCount
) {
}
