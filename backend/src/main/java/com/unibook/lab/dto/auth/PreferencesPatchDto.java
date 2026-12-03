package com.unibook.lab.dto.auth;

public record PreferencesPatchDto(
        Boolean hasCompletedOnboarding,
        Boolean notificationPermissionGranted,
        String preferredCampusId
) {
}
