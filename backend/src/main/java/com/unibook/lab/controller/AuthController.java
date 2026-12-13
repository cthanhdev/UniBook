package com.unibook.lab.controller;

import com.unibook.lab.dto.auth.AuthTokenResponseDto;
import com.unibook.lab.dto.auth.DeviceSessionDto;
import com.unibook.lab.dto.auth.LockoutStatusDto;
import com.unibook.lab.dto.auth.OtpChallengeResponseDto;
import com.unibook.lab.dto.auth.OtpRequestDto;
import com.unibook.lab.dto.auth.OtpVerifyRequestDto;
import com.unibook.lab.dto.auth.PreferencesPatchDto;
import com.unibook.lab.dto.auth.RefreshTokenRequestDto;
import com.unibook.lab.dto.auth.SessionBootstrapDto;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.service.AuthService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Exposes Phase 2 authentication, OTP challenge, JWT refresh, session bootstrap, and device session APIs.
 */
@RestController
@RequestMapping("/api/v1")
@Tag(name = "Auth & Sessions", description = "OTP verification, JWT refresh, session bootstrap, and device revocation")
public class AuthController {

    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    @PostMapping("/auth/otp/request")
    @Operation(summary = "Request 6-digit .edu.vn OTP challenge (M-AUTH-02)")
    public OtpChallengeResponseDto requestOtp(@Valid @RequestBody OtpRequestDto request) {
        return authService.requestOtp(request);
    }

    @PostMapping("/auth/otp/verify")
    @Operation(summary = "Verify 6-digit OTP and issue access/refresh tokens (M-AUTH-03)")
    public AuthTokenResponseDto verifyOtp(@Valid @RequestBody OtpVerifyRequestDto request) {
        return authService.verifyOtp(request);
    }

    @DeleteMapping("/auth/otp/{otpSessionId}")
    @Operation(summary = "Invalidate an active OTP challenge (M-AUTH-05, RB-08)")
    public Map<String, Boolean> invalidateOtp(@PathVariable UUID otpSessionId) {
        return authService.invalidateOtp(otpSessionId);
    }

    @PostMapping("/auth/reauth")
    @Operation(summary = "Re-authenticate in place on 401 expiry using OTP (M-AUTH-04)")
    public AuthTokenResponseDto reauthenticate(@Valid @RequestBody OtpVerifyRequestDto request) {
        return authService.reauthenticateInPlace(request);
    }

    @GetMapping("/auth/otp/lockout-status")
    @Operation(summary = "Check OTP brute-force lockout status by email (M-AUTH-04)")
    public LockoutStatusDto getLockoutStatus(@RequestParam String email) {
        return authService.getLockoutStatus(email);
    }

    @PostMapping("/auth/refresh")
    @Operation(summary = "Rotate refresh token and issue new access token (M-AUTH-03)")
    public AuthTokenResponseDto refresh(@Valid @RequestBody RefreshTokenRequestDto request) {
        return authService.refresh(request);
    }

    @PostMapping("/auth/logout")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Revoke the current authenticated device session (AUD-07)")
    public Map<String, Boolean> logout(@AuthenticationPrincipal AuthenticatedUser principal) {
        AuthenticatedUser authenticated = requirePrincipal(principal);
        return authService.logout(authenticated.userId(), authenticated.sessionId());
    }

    @GetMapping("/auth/me")
    @Operation(summary = "Bootstrap session startup state (M-APP-01, optional JWT)")
    public SessionBootstrapDto getBootstrapMe(@AuthenticationPrincipal AuthenticatedUser principal) {
        return authService.getBootstrapMe(principal);
    }

    @PatchMapping("/students/me/preferences")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Update onboarding, notification, and preferred campus preferences (M-APP-01)")
    public SessionBootstrapDto updatePreferences(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @Valid @RequestBody PreferencesPatchDto request
    ) {
        AuthenticatedUser authenticated = requirePrincipal(principal);
        return authService.updatePreferences(authenticated.userId(), request);
    }

    @GetMapping("/auth/sessions")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "List active device sessions for the authenticated student (M-SETT-04)")
    public List<DeviceSessionDto> getSessions(@AuthenticationPrincipal AuthenticatedUser principal) {
        AuthenticatedUser authenticated = requirePrincipal(principal);
        return authService.getSessions(authenticated.userId(), authenticated.sessionId());
    }

    @DeleteMapping("/auth/sessions/others")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Revoke all active sessions except the current JWT session (M-SETT-04)")
    public Map<String, Integer> revokeOtherSessions(@AuthenticationPrincipal AuthenticatedUser principal) {
        AuthenticatedUser authenticated = requirePrincipal(principal);
        return authService.revokeOtherSessions(authenticated.userId(), authenticated.sessionId());
    }

    @DeleteMapping("/auth/sessions/{sessionId}")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Revoke a specific device session owned by the authenticated student (M-SETT-04)")
    public Map<String, Boolean> revokeSession(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable UUID sessionId
    ) {
        AuthenticatedUser authenticated = requirePrincipal(principal);
        return authService.revokeSession(authenticated.userId(), sessionId);
    }

    private AuthenticatedUser requirePrincipal(AuthenticatedUser principal) {
        if (principal == null) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc chưa xác thực.");
        }
        return principal;
    }
}
