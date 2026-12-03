package com.unibook.lab.dto.verification;

import jakarta.validation.constraints.NotBlank;

public record DevIdCardDecisionDto(
        @NotBlank(message = "Quyết định không được để trống.") String decision,
        String rejectionReason
) {
}
