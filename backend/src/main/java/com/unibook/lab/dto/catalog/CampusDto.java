package com.unibook.lab.dto.catalog;

public record CampusDto(
        String id,
        String shortLabel,
        String fullName,
        boolean isNewLaunchEmpty
) {
}
