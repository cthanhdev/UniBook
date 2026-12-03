package com.unibook.lab.dto.catalog;

public record CourseOptionDto(
        String code,
        String name,
        int credits,
        String semesterLabel,
        int matchedListingsCount
) {
}
