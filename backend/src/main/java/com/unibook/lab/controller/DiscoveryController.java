package com.unibook.lab.controller;

import com.unibook.lab.dto.discovery.CourseAlertDto;
import com.unibook.lab.dto.discovery.DiscoveryFeedResponseDto;
import com.unibook.lab.dto.discovery.NextSemesterCourseGroupDto;
import com.unibook.lab.dto.discovery.SearchCountDto;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.security.AuthenticatedUser;
import com.unibook.lab.service.DiscoveryService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Exposes Explore Feed, Confirm-by-preview search, Next-Semester Auto-Match, and Course Alerts.
 */
@RestController
@RequestMapping("/api/v1")
@Tag(name = "Discovery & Search", description = "Explore feed, search/count preview, next-semester recommendations, and course alerts")
public class DiscoveryController {

    private final DiscoveryService discoveryService;

    public DiscoveryController(DiscoveryService discoveryService) {
        this.discoveryService = discoveryService;
    }

    @GetMapping("/listings/feed")
    @Operation(summary = "Fetch campus explore feed (M-DISC-01)")
    public DiscoveryFeedResponseDto getFeed(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @RequestParam(defaultValue = "all") String campusId,
            @RequestParam(required = false) String quickChip,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        return discoveryService.fetchFeed(principal, campusId, quickChip, page, size);
    }

    @GetMapping("/listings/search/count")
    @Operation(summary = "Preview matching listing count before applying filter sheet (M-DISC-02)")
    public SearchCountDto countSearch(
            @RequestParam(required = false) String q,
            @RequestParam(defaultValue = "ALL") String mode,
            @RequestParam(defaultValue = "false") boolean minCondition85,
            @RequestParam(defaultValue = "false") boolean hasFreebie,
            @RequestParam(defaultValue = "false") boolean lowHighlight,
            @RequestParam(defaultValue = "all") String campusId,
            @RequestParam(required = false) String courseCode
    ) {
        return discoveryService.countSearch(q, mode, minCondition85, hasFreebie, lowHighlight, campusId, courseCode);
    }

    @GetMapping("/listings/search")
    @Operation(summary = "Search and filter active listings (M-DISC-02)")
    public DiscoveryFeedResponseDto searchListings(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @RequestParam(required = false) String q,
            @RequestParam(defaultValue = "ALL") String mode,
            @RequestParam(defaultValue = "false") boolean minCondition85,
            @RequestParam(defaultValue = "false") boolean hasFreebie,
            @RequestParam(defaultValue = "false") boolean lowHighlight,
            @RequestParam(defaultValue = "all") String campusId,
            @RequestParam(required = false) String courseCode,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        return discoveryService.searchListings(
                principal, q, mode, minCondition85, hasFreebie, lowHighlight, campusId, courseCode, page, size
        );
    }

    @GetMapping("/recommendations/next-semester")
    @Operation(summary = "Group active listings by next-semester course codes (M-DISC-03)")
    public List<NextSemesterCourseGroupDto> getRecommendations(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @RequestParam(required = false) List<String> courseCodes,
            @RequestParam(defaultValue = "all") String campusId
    ) {
        return discoveryService.getNextSemesterRecommendations(principal, courseCodes, campusId);
    }

    @PostMapping("/alerts/courses/{courseCode}")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Subscribe to new textbook alerts for a course code (M-DISC-04)")
    public CourseAlertDto subscribeCourseAlert(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable String courseCode
    ) {
        if (principal == null) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc chưa xác thực.");
        }
        return discoveryService.subscribeCourseAlert(principal.userId(), courseCode);
    }

    @DeleteMapping("/alerts/courses/{courseCode}")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(summary = "Unsubscribe from new textbook alerts for a course code (M-DISC-04)")
    public CourseAlertDto unsubscribeCourseAlert(
            @AuthenticationPrincipal AuthenticatedUser principal,
            @PathVariable String courseCode
    ) {
        if (principal == null) {
            throw ApiException.unauthorized("Phiên đăng nhập đã hết hạn hoặc chưa xác thực.");
        }
        return discoveryService.unsubscribeCourseAlert(principal.userId(), courseCode);
    }
}
