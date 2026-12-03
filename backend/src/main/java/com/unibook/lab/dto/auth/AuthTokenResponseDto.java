package com.unibook.lab.dto.auth;

public record AuthTokenResponseDto(
        String accessToken,
        String refreshToken,
        AuthStudentDto student
) {
}
