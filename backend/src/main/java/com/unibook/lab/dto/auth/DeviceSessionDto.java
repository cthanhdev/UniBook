package com.unibook.lab.dto.auth;

import java.time.Instant;
import java.util.UUID;

public record DeviceSessionDto(
        UUID sessionId,
        String deviceName,
        Instant lastActiveAt,
        boolean isCurrent
) {
}
