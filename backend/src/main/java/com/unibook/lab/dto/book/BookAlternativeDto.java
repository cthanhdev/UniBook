package com.unibook.lab.dto.book;

import com.unibook.lab.entity.ListingMode;
import java.util.UUID;

public record BookAlternativeDto(
        UUID id,
        String courseCode,
        String title,
        String coverShortTitle,
        String coverSubtitle,
        String publisherTag,
        String paletteName,
        int conditionPercent,
        String highlightTag,
        String freebieTag,
        ListingMode mode,
        int priceVnd,
        String exchangeLabel,
        String sellerName,
        double sellerRating,
        String campusLocation
) {
}
