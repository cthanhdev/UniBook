package com.unibook.lab.controller;

import com.unibook.lab.dto.verification.CancelIdCardResponseDto;
import com.unibook.lab.dto.verification.CapabilitiesDto;
import com.unibook.lab.dto.verification.IdCardSubmissionDto;
import com.unibook.lab.dto.verification.IdCardSubmitRequestDto;
import com.unibook.lab.dto.verification.IdCardSubmitResponseDto;
import com.unibook.lab.dto.verification.NextSemesterSettingsDto;
import com.unibook.lab.dto.verification.PresignRequestDto;
import com.unibook.lab.dto.verification.PresignResponseDto;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.service.IdempotencyService;
import com.unibook.lab.service.VerificationService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayDeque;
import java.util.Deque;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Exposes backup Student ID Card upload/status/cancel, capability gate, and next-semester courses APIs.
 */
@RestController
@RequestMapping("/api/v1")
@Tag(name = "Verification & Capabilities", description = "Backup Student ID Card KYC, 403 Gate, and Next-Semester Courses")
public class VerificationController {

    private static final Duration PRESIGN_RATE_WINDOW = Duration.ofMinutes(1);

    private final VerificationService verificationService;
    private final IdempotencyService idempotencyService;
    private final int idCardPresignMaxPerMinute;
    private final ConcurrentHashMap<String, Deque<Instant>> presignBuckets = new ConcurrentHashMap<>();

    public VerificationController(
            VerificationService verificationService,
            IdempotencyService idempotencyService,
            @Value("${unibook.auth.id-card-presign-max-per-minute:20}") int idCardPresignMaxPerMinute
    ) {
        this.verificationService = verificationService;
        this.idempotencyService = idempotencyService;
        this.idCardPresignMaxPerMinute = Math.max(1, idCardPresignMaxPerMinute);
    }

    @PostMapping("/verification/id-card/presign")
    @Operation(summary = "Create MinIO private presigned PUT URL for Student ID Card (M-AUTH-06)")
    public PresignResponseDto presignIdCard(
            @Valid @RequestBody PresignRequestDto request,
            HttpServletRequest servletRequest
    ) {
        enforcePresignRateLimit(servletRequest != null ? servletRequest.getRemoteAddr() : "unknown");
        return verificationService.createIdCardPresign(request);
    }

    private void enforcePresignRateLimit(String clientIp) {
        String key = (clientIp == null || clientIp.isBlank()) ? "unknown" : clientIp;
        Instant now = Instant.now();
        Instant cutoff = now.minus(PRESIGN_RATE_WINDOW);
        Deque<Instant> timestamps = presignBuckets.computeIfAbsent(key, ignored -> new ArrayDeque<>());
        synchronized (timestamps) {
            while (!timestamps.isEmpty() && timestamps.peekFirst().isBefore(cutoff)) {
                timestamps.removeFirst();
            }
            if (timestamps.size() >= idCardPresignMaxPerMinute) {
                int retryAfter = (int) Math.max(1, Duration.between(now, timestamps.peekFirst().plus(PRESIGN_RATE_WINDOW)).getSeconds());
                throw ApiException.rateLimited("Bạn thao tác tải ảnh quá nhanh. Vui lòng thử lại sau.", retryAfter);
            }
            timestamps.addLast(now);
        }
    }

    @PostMapping("/verification/id-card")
    @Operation(summary = "Submit Student ID Card for 24h review (M-AUTH-06)")
    public ResponseEntity<IdCardSubmitResponseDto> submitIdCard(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKey,
            @Valid @RequestBody IdCardSubmitRequestDto request
    ) {
        String scopeKey = principal != null ? principal.userId().toString() : "anon";
        IdCardSubmitResponseDto response = idempotencyService.execute(
                scopeKey,
                "POST:/api/v1/verification/id-card",
                idempotencyKey,
                request,
                IdCardSubmitResponseDto.class,
                () -> verificationService.submitIdCard(principal, request)
        );
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @GetMapping("/verification/id-card/status")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Get latest Student ID Card verification status (M-AUTH-06)")
    public ResponseEntity<IdCardSubmissionDto> getIdCardStatus(
            @AuthenticationPrincipal AuthenticatedUser principal
    ) {
        AuthenticatedUser user = requirePrincipal(principal);
        return verificationService.getLatestStatus(user.userId())
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.noContent().build());
    }

    @DeleteMapping("/verification/id-card/{submissionId}")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Cancel pending Student ID Card submission and delete private image (M-AUTH-07)")
    public CancelIdCardResponseDto cancelIdCard(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable UUID submissionId
    ) {
        AuthenticatedUser user = requirePrincipal(principal);
        return verificationService.cancelSubmission(user.userId(), submissionId);
    }

    @GetMapping("/me/capabilities")
    @Operation(summary = "Check current student verification capabilities for 403 Gate (M-AUTH-08)")
    public CapabilitiesDto getCapabilities(@AuthenticationPrincipal AuthenticatedUser principal) {
        return verificationService.getMyCapabilities(principal);
    }

    @GetMapping("/me/next-semester-courses")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Read next-semester course preferences (M-PROF-05)")
    public NextSemesterSettingsDto getNextSemesterCourses(
            @AuthenticationPrincipal AuthenticatedUser principal
    ) {
        AuthenticatedUser user = requirePrincipal(principal);
        return verificationService.getNextSemesterSettings(user.userId());
    }

    @PutMapping("/me/next-semester-courses")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Update next-semester course preferences (M-AUTH-08, M-PROF-05)")
    public NextSemesterSettingsDto updateNextSemesterCourses(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @Valid @RequestBody NextSemesterSettingsDto request
    ) {
        AuthenticatedUser user = requirePrincipal(principal);
        return verificationService.updateNextSemesterSettings(user.userId(), request);
    }

    private AuthenticatedUser requirePrincipal(AuthenticatedUser principal) {
        if (principal == null) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc chưa xác thực.");
        }
        return principal;
    }
}
