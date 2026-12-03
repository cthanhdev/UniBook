package com.unibook.lab.dto.auth;

public record LockoutStatusDto(
        boolean locked,
        long retryAfterSeconds,
        int attemptsRemaining
) {
}
