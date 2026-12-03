package com.unibook.lab.dto.auth;

import com.fasterxml.jackson.annotation.JsonInclude;
import java.util.UUID;

@JsonInclude(JsonInclude.Include.NON_NULL)
public record OtpChallengeResponseDto(
        UUID otpSessionId,
        String email,
        int expiresInSeconds,
        int resendCooldownSeconds,
        int attemptsRemaining,
        String devOtpCode
) {
}
