package com.unibook.lab.dto.verification;

import com.unibook.lab.entity.IdCardStatus;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record IdCardSubmissionDto(
        UUID submissionId,
        String universityId,
        String universityName,
        String fullName,
        String mssv,
        IdCardStatus status,
        Instant submittedAt,
        Instant expectedReviewBy,
        String estimatedRemainingText,
        String maskedPreviewLabel,
        String rejectionReason,
        List<String> rejectionTips
) {
}
