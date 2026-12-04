package com.unibook.lab.dto.verification;

public record DevPendingIdCardDto(
        IdCardSubmissionDto submission,
        String previewUrl
) {
}
