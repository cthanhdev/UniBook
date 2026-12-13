package com.unibook.lab.controller;

import com.unibook.lab.dto.verification.DevIdCardDecisionDto;
import com.unibook.lab.dto.verification.DevPendingIdCardDto;
import com.unibook.lab.dto.verification.IdCardSubmissionDto;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.service.VerificationService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.List;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * LAB-only Swagger helper endpoints to approve or reject pending Student ID Cards without an OCR worker.
 */
@RestController
@RequestMapping("/api/v1/dev")
@ConditionalOnProperty(name = "unibook.lab.dev-endpoints-enabled", havingValue = "true")
@Tag(name = "Dev LAB Tools", description = "LAB-only endpoints for reviewing Student ID Card submissions")
public class DevLabController {

    private final VerificationService verificationService;
    private final String devAdminKey;

    public DevLabController(
            VerificationService verificationService,
            @Value("${unibook.lab.dev-admin-key:}") String devAdminKey
    ) {
        this.verificationService = verificationService;
        this.devAdminKey = devAdminKey == null ? "" : devAdminKey.trim();
    }

    @GetMapping("/verification/id-card/pending")
    @Operation(summary = "List pending Student ID Card submissions with temporary preview URLs")
    public List<DevPendingIdCardDto> listPendingIdCards(
            @RequestHeader(value = "X-Dev-Admin-Key", required = false) String providedKey
    ) {
        requireAdminKey(providedKey);
        return verificationService.listPendingSubmissionsForDev();
    }

    @PostMapping("/verification/id-card/{submissionId}/decision")
    @Operation(summary = "Approve or reject a Student ID Card submission (APPROVED / REJECTED)")
    public IdCardSubmissionDto decideIdCard(
            @RequestHeader(value = "X-Dev-Admin-Key", required = false) String providedKey,
            @PathVariable UUID submissionId,
            @Valid @RequestBody DevIdCardDecisionDto request
    ) {
        requireAdminKey(providedKey);
        return verificationService.applyDevDecision(submissionId, request);
    }

    private void requireAdminKey(String providedKey) {
        if (devAdminKey.isEmpty()) {
            return;
        }
        String candidate = providedKey == null ? "" : providedKey.trim();
        if (!MessageDigest.isEqual(
                devAdminKey.getBytes(StandardCharsets.UTF_8),
                candidate.getBytes(StandardCharsets.UTF_8))) {
            throw ApiException.forbidden("Thiếu hoặc sai khóa quản trị X-Dev-Admin-Key.");
        }
    }
}
