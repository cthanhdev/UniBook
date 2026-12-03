package com.unibook.lab.dto.verification;

public record PresignResponseDto(
        String objectKey,
        String uploadUrl,
        int expiresInSeconds
) {
}
