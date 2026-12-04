package com.unibook.lab.controller;

import com.unibook.lab.dto.verification.DevIdCardDecisionDto;
import com.unibook.lab.dto.verification.DevPendingIdCardDto;
import com.unibook.lab.dto.verification.IdCardSubmissionDto;
import com.unibook.lab.service.VerificationService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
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

    public DevLabController(VerificationService verificationService) {
        this.verificationService = verificationService;
    }

    @GetMapping("/verification/id-card/pending")
    @Operation(summary = "List pending Student ID Card submissions with temporary preview URLs")
    public List<DevPendingIdCardDto> listPendingIdCards() {
        return verificationService.listPendingSubmissionsForDev();
    }

    @PostMapping("/verification/id-card/{submissionId}/decision")
    @Operation(summary = "Approve or reject a Student ID Card submission (APPROVED / REJECTED)")
    public IdCardSubmissionDto decideIdCard(
            @PathVariable UUID submissionId,
            @Valid @RequestBody DevIdCardDecisionDto request
    ) {
        return verificationService.applyDevDecision(submissionId, request);
    }
}
