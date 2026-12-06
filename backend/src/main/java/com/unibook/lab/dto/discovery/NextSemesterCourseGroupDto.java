package com.unibook.lab.dto.discovery;

import java.util.List;

public record NextSemesterCourseGroupDto(
        String courseCode,
        String courseName,
        List<ListingSummaryDto> listings
) {
}
