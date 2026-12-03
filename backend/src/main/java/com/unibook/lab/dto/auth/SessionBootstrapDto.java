package com.unibook.lab.dto.auth;

public record SessionBootstrapDto(
        String startupState,
        boolean hasCompletedOnboarding,
        boolean isVerifiedStudent,
        boolean isIdCardPending24h,
        boolean notificationPermissionGranted,
        String campusName
) {
}
