package com.unibook.lab.dto.media;

public record ListingPresignItemDto(
        String objectKey,
        String uploadUrl,
        String publicUrl,
        int expiresInSeconds
) {
}
