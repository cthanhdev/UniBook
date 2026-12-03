package com.unibook.lab.dto.verification;

import com.unibook.lab.entity.IdCardStatus;

public record CapabilitiesDto(
        boolean isVerified,
        IdCardStatus idCardStatus,
        boolean canPostListing,
        boolean canChatOrMeetup,
        boolean canBrowseAndSave,
        IdCardSubmissionDto pendingSubmission
) {
}
