package com.unibook.lab.controller;

import com.unibook.lab.dto.profile.PublicSellerProfileDto;
import com.unibook.lab.dto.profile.StudentProfileSummaryDto;
import com.unibook.lab.dto.profile.StudentReviewsDto;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.service.ProfileService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.UUID;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Exposes student profile hub (`M-PROF-01`), public seller profiles (`M-PROF-02`),
 * and aggregated student reviews (`M-PROF-04`).
 */
@RestController
@RequestMapping("/api/v1")
@Tag(name = "Profile & Reviews", description = "Student profile hub, public seller storefronts, and review breakdowns")
public class ProfileController {

    private final ProfileService profileService;

    public ProfileController(ProfileService profileService) {
        this.profileService = profileService;
    }

    @GetMapping("/me/profile")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Get authenticated student profile hub & storefront counters (M-PROF-01)")
    public StudentProfileSummaryDto getMyProfile(@AuthenticationPrincipal AuthenticatedUser principal) {
        if (principal == null) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc chưa xác thực.");
        }
        return profileService.getMyProfile(principal.userId());
    }

    @GetMapping("/users/{userId}/public-profile")
    @Operation(summary = "Get public seller profile with active textbooks and recent reviews (M-PROF-02)")
    public PublicSellerProfileDto getPublicSellerProfile(@PathVariable UUID userId) {
        return profileService.getPublicSellerProfile(userId);
    }

    @GetMapping("/users/{userId}/reviews")
    @Operation(summary = "Get student review list & star/role breakdown (M-PROF-04)")
    public StudentReviewsDto getStudentReviews(@PathVariable UUID userId) {
        return profileService.getStudentReviews(userId);
    }
}
