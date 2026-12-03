package com.unibook.lab.dto.catalog;

public record UniversityDto(
        String id,
        String name,
        String shortCode,
        String allowedEmailDomain,
        boolean isSupported
) {
}
