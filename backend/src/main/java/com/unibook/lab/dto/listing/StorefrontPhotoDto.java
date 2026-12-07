package com.unibook.lab.dto.listing;

import java.util.UUID;

public record StorefrontPhotoDto(
        UUID id,
        String label,
        String objectKey,
        String publicUrl,
        boolean isCover
) {
}
