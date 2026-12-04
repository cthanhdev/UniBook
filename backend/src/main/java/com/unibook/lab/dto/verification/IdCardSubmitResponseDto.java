package com.unibook.lab.dto.verification;

public record IdCardSubmitResponseDto(
        IdCardSubmissionDto submission,
        String accessToken,
        String refreshToken
) {
}
