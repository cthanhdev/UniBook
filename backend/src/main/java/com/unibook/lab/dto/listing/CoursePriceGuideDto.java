package com.unibook.lab.dto.listing;

public record CoursePriceGuideDto(
        String courseCode,
        String courseName,
        int minVnd,
        int maxVnd,
        int suggestedVnd,
        int demandCount
) {
}
