package com.unibook.lab.service;

import com.unibook.lab.dto.discovery.CourseAlertDto;
import com.unibook.lab.dto.discovery.DiscoveryFeedResponseDto;
import com.unibook.lab.dto.discovery.ListingSummaryDto;
import com.unibook.lab.dto.discovery.NextSemesterCourseGroupDto;
import com.unibook.lab.dto.discovery.SearchCountDto;
import com.unibook.lab.entity.Campus;
import com.unibook.lab.entity.Course;
import com.unibook.lab.entity.CourseAlert;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingImage;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.User;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.repository.CampusRepository;
import com.unibook.lab.repository.CourseAlertRepository;
import com.unibook.lab.repository.CourseRepository;
import com.unibook.lab.repository.FavoriteRepository;
import com.unibook.lab.repository.ListingImageRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.ListingSpecifications;
import com.unibook.lab.repository.UserNextSemesterCourseRepository;
import com.unibook.lab.repository.UserRepository;
import com.unibook.lab.security.AuthenticatedUser;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.regex.Pattern;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Handles Explore feed, Confirm-by-preview search/count, Next-Semester Auto-Match,
 * and idempotent course alerts.
 */
@Service
@Transactional(readOnly = true)
public class DiscoveryService {

    private static final Pattern COURSE_CODE_PATTERN = Pattern.compile("^[A-Z0-9]{4,16}$");
    private static final List<String> DEFAULT_PREVIEW_COURSES = List.of("CO2003", "MT2013", "MT1005");

    private final ListingRepository listingRepository;
    private final ListingImageRepository listingImageRepository;
    private final CampusRepository campusRepository;
    private final CourseRepository courseRepository;
    private final CourseAlertRepository courseAlertRepository;
    private final UserRepository userRepository;
    private final UserNextSemesterCourseRepository nextCourseRepository;
    private final FavoriteRepository favoriteRepository;
    private final TransactionTemplate requiresNewTx;

    public DiscoveryService(
            ListingRepository listingRepository,
            ListingImageRepository listingImageRepository,
            CampusRepository campusRepository,
            CourseRepository courseRepository,
            CourseAlertRepository courseAlertRepository,
            UserRepository userRepository,
            UserNextSemesterCourseRepository nextCourseRepository,
            FavoriteRepository favoriteRepository,
            PlatformTransactionManager transactionManager
    ) {
        this.listingRepository = listingRepository;
        this.listingImageRepository = listingImageRepository;
        this.campusRepository = campusRepository;
        this.courseRepository = courseRepository;
        this.courseAlertRepository = courseAlertRepository;
        this.userRepository = userRepository;
        this.nextCourseRepository = nextCourseRepository;
        this.favoriteRepository = favoriteRepository;
        this.requiresNewTx = new TransactionTemplate(transactionManager);
        this.requiresNewTx.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }

    public DiscoveryFeedResponseDto fetchFeed(
            AuthenticatedUser principal,
            String campusId,
            String quickChip,
            int page,
            int size
    ) {
        int safePage = Math.max(0, page);
        int safeSize = Math.min(50, Math.max(1, size));
        String normalizedCampus = normalizeCampusId(campusId);
        if (isNewLaunchCampus(normalizedCampus)) {
            return new DiscoveryFeedResponseDto(List.of(), 0, 0, true, false, safePage, safeSize, 0, 0, false);
        }

        String chip = quickChip == null ? "" : quickChip.trim().toLowerCase(Locale.ROOT);
        String mode = null;
        boolean minCondition85 = false;
        boolean hasFreebie = false;
        boolean lowHighlight = false;
        switch (chip) {
            case "freebie" -> mode = "FREEBIE";
            case "swap" -> mode = "SWAP";
            case "lowhighlight" -> lowHighlight = true;
            case "mincondition85" -> minCondition85 = true;
            default -> {
                // "all" or blank keeps default feed
            }
        }

        return queryFeed(principal, null, mode, minCondition85, hasFreebie, lowHighlight, normalizedCampus, null, page, size);
    }

    public SearchCountDto countSearch(
            String query,
            String mode,
            boolean minCondition85,
            boolean hasFreebie,
            boolean lowHighlight,
            String campusId,
            String courseCode
    ) {
        validateMode(mode);
        String normalizedCampus = normalizeCampusId(campusId);
        if (isNewLaunchCampus(normalizedCampus)) {
            return new SearchCountDto(0);
        }
        Specification<Listing> spec = ListingSpecifications.fromFilter(
                query, mode, minCondition85, hasFreebie, lowHighlight, normalizedCampus, courseCode
        );
        return new SearchCountDto(listingRepository.count(spec));
    }

    public DiscoveryFeedResponseDto searchListings(
            AuthenticatedUser principal,
            String query,
            String mode,
            boolean minCondition85,
            boolean hasFreebie,
            boolean lowHighlight,
            String campusId,
            String courseCode,
            int page,
            int size
    ) {
        validateMode(mode);
        int safePage = Math.max(0, page);
        int safeSize = Math.min(50, Math.max(1, size));
        String normalizedCampus = normalizeCampusId(campusId);
        if (isNewLaunchCampus(normalizedCampus)) {
            return new DiscoveryFeedResponseDto(List.of(), 0, 0, true, false, safePage, safeSize, 0, 0, false);
        }
        return queryFeed(principal, query, mode, minCondition85, hasFreebie, lowHighlight, normalizedCampus, courseCode, page, size);
    }

    public List<NextSemesterCourseGroupDto> getNextSemesterRecommendations(
            AuthenticatedUser principal,
            List<String> requestedCodes,
            String campusId
    ) {
        String normalizedCampus = normalizeCampusId(campusId);
        if (isNewLaunchCampus(normalizedCampus)) {
            return List.of();
        }

        Set<String> targetCodes = new LinkedHashSet<>();
        if (requestedCodes != null) {
            for (String raw : requestedCodes) {
                if (raw == null || raw.isBlank()) {
                    continue;
                }
                for (String token : raw.split(",")) {
                    String trimmed = token.trim().toUpperCase(Locale.ROOT);
                    if (!trimmed.isEmpty()) {
                        targetCodes.add(trimmed);
                    }
                }
            }
        }

        if (targetCodes.isEmpty() && principal != null) {
            nextCourseRepository.findAllByUserIdOrderByIdAsc(principal.userId()).stream()
                    .map(link -> link.getCourse().getCode().toUpperCase(Locale.ROOT))
                    .forEach(targetCodes::add);
        }

        if (targetCodes.isEmpty()) {
            return List.of();
        }

        List<Listing> allActive = listingRepository.findAllByCourseCodeInAndStatusAndHiddenFalseOrderByCreatedAtDesc(
                targetCodes,
                ListingStatus.ACTIVE
        );

        Map<String, List<Listing>> grouped = new LinkedHashMap<>();
        for (String code : targetCodes) {
            grouped.put(code, new ArrayList<>());
        }
        for (Listing listing : allActive) {
            if (!"all".equals(normalizedCampus) && !listing.getCampus().getId().equals(normalizedCampus)) {
                continue;
            }
            String key = listing.getCourseCode().toUpperCase(Locale.ROOT);
            grouped.computeIfAbsent(key, ignored -> new ArrayList<>()).add(listing);
        }

        Map<String, String> courseNames = new LinkedHashMap<>();
        for (Course c : courseRepository.findAllById(targetCodes)) {
            courseNames.put(c.getCode().toUpperCase(Locale.ROOT), c.getName());
        }

        Set<UUID> favoriteIds = resolveFavoriteIds(principal);
        List<Listing> matchingListings = new ArrayList<>();
        grouped.values().forEach(matchingListings::addAll);
        Map<UUID, String> coverImageUrls = resolveCoverImageUrls(matchingListings);
        List<NextSemesterCourseGroupDto> result = new ArrayList<>();
        for (Map.Entry<String, List<Listing>> entry : grouped.entrySet()) {
            String code = entry.getKey();
            List<ListingSummaryDto> summaries = entry.getValue().stream()
                    .map(l -> toSummaryDto(l, favoriteIds, coverImageUrls))
                    .toList();
            result.add(new NextSemesterCourseGroupDto(
                    code,
                    courseNames.getOrDefault(code, "Học phần " + code),
                    summaries
            ));
        }
        return result;
    }

    @Transactional(noRollbackFor = ApiException.class)
    public CourseAlertDto subscribeCourseAlert(UUID userId, String rawCourseCode) {
        String code = validateCourseCode(rawCourseCode);
        if (!userRepository.existsById(userId)) {
            throw ApiException.unauthorized("Phiên đăng nhập không hợp lệ.");
        }
        if (!courseAlertRepository.existsByUserIdAndCourseCode(userId, code)) {
            try {
                requiresNewTx.executeWithoutResult(status ->
                        courseAlertRepository.saveAndFlush(new CourseAlert(userRepository.getReferenceById(userId), code))
                );
            } catch (DataIntegrityViolationException ignored) {
                // Concurrent double-tap already persisted the unique (user_id, course_code) alert.
            }
        }
        return new CourseAlertDto(code, true);
    }

    @Transactional(noRollbackFor = ApiException.class)
    public CourseAlertDto unsubscribeCourseAlert(UUID userId, String rawCourseCode) {
        String code = validateCourseCode(rawCourseCode);
        courseAlertRepository.deleteByUserIdAndCourseCode(userId, code);
        return new CourseAlertDto(code, false);
    }

    public ListingSummaryDto toSummaryDto(Listing listing, Set<UUID> favoriteIds) {
        return toSummaryDto(listing, favoriteIds, Map.of());
    }

    public ListingSummaryDto toSummaryDto(Listing listing, Set<UUID> favoriteIds, Map<UUID, String> coverImageUrls) {
        User seller = listing.getSeller();
        String exchangeLabel = listing.getMode() == ListingMode.SWAP ? "Nhận trao đổi" : null;
        return new ListingSummaryDto(
                listing.getId(),
                listing.getCourseCode(),
                listing.getTitle(),
                listing.getCoverShortTitle(),
                listing.getCoverSubtitle(),
                listing.getPaletteName(),
                listing.getMode(),
                listing.getPriceVnd(),
                exchangeLabel,
                listing.getConditionPercent(),
                listing.getHighlightLabel(),
                listing.getFreebieDescription(),
                seller.getFullName(),
                extractInitials(seller.getFullName()),
                seller.isVerified(),
                seller.getRatingAvg(),
                seller.getCohort().endsWith("1"),
                listing.getCampus().getId(),
                favoriteIds.contains(listing.getId()),
                coverImageUrls.get(listing.getId())
        );
    }

    private Map<UUID, String> resolveCoverImageUrls(List<Listing> listings) {
        if (listings.isEmpty()) {
            return Map.of();
        }
        List<UUID> ids = listings.stream().map(Listing::getId).distinct().toList();
        Map<UUID, String> coverMap = new LinkedHashMap<>();
        for (ListingImage img : listingImageRepository.findAllByListingIdInOrderBySortOrderAsc(ids)) {
            if (img.getPublicUrl() == null || img.getPublicUrl().isBlank()) {
                continue;
            }
            UUID listingId = img.getListing().getId();
            if (img.isCover()) {
                coverMap.put(listingId, img.getPublicUrl());
            } else {
                coverMap.putIfAbsent(listingId, img.getPublicUrl());
            }
        }
        return coverMap;
    }

    private DiscoveryFeedResponseDto queryFeed(
            AuthenticatedUser principal,
            String query,
            String mode,
            boolean minCondition85,
            boolean hasFreebie,
            boolean lowHighlight,
            String normalizedCampus,
            String courseCode,
            int page,
            int size
    ) {
        int safePage = Math.max(0, page);
        int safeSize = Math.min(50, Math.max(1, size));
        Specification<Listing> spec = ListingSpecifications.fromFilter(
                query, mode, minCondition85, hasFreebie, lowHighlight, normalizedCampus, courseCode
        );
        Page<Listing> resultPage = listingRepository.findAll(
                spec,
                PageRequest.of(safePage, safeSize, Sort.by(Sort.Direction.DESC, "createdAt"))
        );

        Set<UUID> favoriteIds = resolveFavoriteIds(principal);
        Map<UUID, String> coverImageUrls = resolveCoverImageUrls(resultPage.getContent());
        List<ListingSummaryDto> items = resultPage.getContent().stream()
                .map(l -> toSummaryDto(l, favoriteIds, coverImageUrls))
                .toList();

        int totalCampusBooks = "all".equals(normalizedCampus)
                ? listingRepository.countByStatusAndHiddenFalse(ListingStatus.ACTIVE)
                : listingRepository.countByCampusIdAndStatusAndHiddenFalse(normalizedCampus, ListingStatus.ACTIVE);

        List<String> matchCodes = resolveUserCourseCodes(principal);
        int nextSemesterMatchCount;
        if (matchCodes.isEmpty()) {
            nextSemesterMatchCount = 0;
        } else if ("all".equals(normalizedCampus)) {
            nextSemesterMatchCount = listingRepository.countByCourseCodeInAndStatusAndHiddenFalse(
                    matchCodes,
                    ListingStatus.ACTIVE
            );
        } else {
            nextSemesterMatchCount = listingRepository.countByCampusIdAndCourseCodeInAndStatusAndHiddenFalse(
                    normalizedCampus,
                    matchCodes,
                    ListingStatus.ACTIVE
            );
        }

        return new DiscoveryFeedResponseDto(
                items,
                totalCampusBooks,
                nextSemesterMatchCount,
                false,
                false,
                safePage,
                safeSize,
                resultPage.getTotalElements(),
                resultPage.getTotalPages(),
                resultPage.hasNext()
        );
    }

    private Set<UUID> resolveFavoriteIds(AuthenticatedUser principal) {
        if (principal == null) {
            return Set.of();
        }
        return favoriteRepository.findListingIdsByUserId(principal.userId());
    }

    private List<String> resolveUserCourseCodes(AuthenticatedUser principal) {
        if (principal == null) {
            return DEFAULT_PREVIEW_COURSES;
        }
        return nextCourseRepository.findAllByUserIdOrderByIdAsc(principal.userId()).stream()
                .map(link -> link.getCourse().getCode())
                .toList();
    }

    private String normalizeCampusId(String campusId) {
        if (campusId == null || campusId.isBlank()) {
            return "all";
        }
        return campusId.trim().toLowerCase(Locale.ROOT);
    }

    private boolean isNewLaunchCampus(String campusId) {
        if ("all".equals(campusId)) {
            return false;
        }
        return campusRepository.findById(campusId)
                .map(Campus::isNewLaunchEmpty)
                .orElse(false);
    }

    private void validateMode(String mode) {
        if (mode == null || mode.isBlank() || "ALL".equalsIgnoreCase(mode.trim())) {
            return;
        }
        try {
            ListingMode.valueOf(mode.trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException ex) {
            throw ApiException.validation(
                    "Chế độ trao đổi không hợp lệ.",
                    Map.of("mode", "Chỉ hỗ trợ ALL, SELL, SWAP hoặc FREEBIE.")
            );
        }
    }

    private String validateCourseCode(String rawCourseCode) {
        String code = rawCourseCode == null ? "" : rawCourseCode.trim().toUpperCase(Locale.ROOT);
        if (!COURSE_CODE_PATTERN.matcher(code).matches()) {
            throw ApiException.validation(
                    "Mã môn học không hợp lệ.",
                    Map.of("courseCode", "Mã môn phải gồm 4-16 ký tự chữ hoặc số.")
            );
        }
        return code;
    }

    public static String extractInitials(String fullName) {
        if (fullName == null || fullName.isBlank()) {
            return "SV";
        }
        String[] parts = fullName.trim().split("\\s+");
        if (parts.length == 1) {
            return parts[0].substring(0, Math.min(2, parts[0].length())).toUpperCase(Locale.ROOT);
        }
        char first = parts[parts.length - 2].charAt(0);
        char second = parts[parts.length - 1].charAt(0);
        return ("" + first + second).toUpperCase(Locale.ROOT);
    }
}
