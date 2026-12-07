package com.unibook.lab.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.unibook.lab.dto.book.BookAlternativeDto;
import com.unibook.lab.dto.book.BookDetailDto;
import com.unibook.lab.dto.book.BookSellerSummaryDto;
import com.unibook.lab.dto.book.HighlightPageDto;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingImage;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.User;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.repository.FavoriteRepository;
import com.unibook.lab.repository.ListingImageRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.security.AuthenticatedUser;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Provides transparent textbook details, highlight page inspection payloads, and same-course alternatives.
 */
@Service
public class BookDetailService {

    private final ListingRepository listingRepository;
    private final ListingImageRepository listingImageRepository;
    private final FavoriteRepository favoriteRepository;
    private final ObjectMapper objectMapper;

    public BookDetailService(
            ListingRepository listingRepository,
            ListingImageRepository listingImageRepository,
            FavoriteRepository favoriteRepository,
            ObjectMapper objectMapper
    ) {
        this.listingRepository = listingRepository;
        this.listingImageRepository = listingImageRepository;
        this.favoriteRepository = favoriteRepository;
        this.objectMapper = objectMapper;
    }

    @Transactional(noRollbackFor = ApiException.class)
    public BookDetailDto getBookDetail(UUID listingId, AuthenticatedUser principal) {
        Listing listing = listingRepository.findById(listingId)
                .orElseThrow(() -> ApiException.notFound("Nội dung không còn tồn tại hoặc đã bị gỡ.", listingId.toString()));

        boolean isOwner = principal != null && listing.getSeller().getId().equals(principal.userId());
        if (listing.getStatus() == ListingStatus.TRASH
                || (listing.getStatus() == ListingStatus.DRAFT && !isOwner)
                || (listing.isHidden() && !isOwner)) {
            throw ApiException.notFound("Nội dung không còn tồn tại hoặc đã bị gỡ.", listingId.toString());
        }

        int updatedViewsCount = listing.getViewsCount();
        if (listing.getStatus() == ListingStatus.ACTIVE || listing.getStatus() == ListingStatus.SOLD) {
            listingRepository.incrementViewsCount(listingId);
            updatedViewsCount += 1;
        }
        return buildDetailDto(listing, principal, updatedViewsCount);
    }

    public BookDetailDto buildDetailDto(Listing listing, AuthenticatedUser principal, int viewsCount) {
        UUID listingId = listing.getId();
        String publisherTag = listing.getPublisherTag();

        List<HighlightPageDto> pages = listingImageRepository.findAllByListingIdOrderBySortOrderAsc(listingId).stream()
                .map(img -> toHighlightPageDto(img, publisherTag))
                .toList();

        User seller = listing.getSeller();
        String cohortBadge = seller.getUniversity().getShortCode() + " " + seller.getCohort();
        BookSellerSummaryDto sellerDto = new BookSellerSummaryDto(
                seller.getId(),
                seller.getFullName(),
                DiscoveryService.extractInitials(seller.getFullName()),
                cohortBadge,
                seller.isVerified(),
                seller.getRatingAvg(),
                seller.getReviewCount(),
                "Phản hồi ~8 phút",
                deserializeStrings(listing.getHandoffSpotsJson()),
                seller.getCohort().endsWith("1")
        );

        String exchangeTargetLabel = listing.getMode() == ListingMode.SWAP
                ? (listing.getSwapTargetCourse() != null && !listing.getSwapTargetCourse().isBlank()
                        ? "Đổi lấy " + listing.getSwapTargetCourse()
                        : "Nhận trao đổi 1–1")
                : null;

        String mappedStatus = switch (listing.getStatus()) {
            case SOLD -> "SOLD";
            case DRAFT -> "DRAFT";
            case ACTIVE, TRASH -> "AVAILABLE";
        };
        boolean isFavorite = principal != null && favoriteRepository.existsByUserIdAndListingId(principal.userId(), listingId);
        int favoriteCount = favoriteRepository.countByListingId(listingId);

        return new BookDetailDto(
                listing.getId(),
                listing.getCourseCode(),
                listing.getTitle(),
                listing.getCoverShortTitle(),
                listing.getCoverSubtitle(),
                publisherTag,
                listing.getPaletteName(),
                formatRelativeTime(listing.getCreatedAt(), "Đăng"),
                listing.getMode(),
                listing.getPriceVnd(),
                listing.getOriginalPriceVnd(),
                exchangeTargetLabel,
                listing.getConditionPercent(),
                listing.getConditionDescription(),
                pages,
                listing.getFreebieDescription(),
                sellerDto,
                mappedStatus,
                isFavorite,
                favoriteCount,
                viewsCount
        );
    }

    @Transactional(readOnly = true)
    public List<BookAlternativeDto> getAlternatives(String courseCode, UUID excludeListingId, int limit) {
        if (courseCode == null || courseCode.isBlank()) {
            return List.of();
        }
        String normalizedCode = courseCode.trim().toUpperCase(Locale.ROOT);
        int safeLimit = Math.min(10, Math.max(1, limit));

        Specification<Listing> spec = (root, cq, cb) -> {
            var p = cb.conjunction();
            p = cb.and(p, cb.equal(cb.upper(root.get("courseCode")), normalizedCode));
            p = cb.and(p, cb.equal(root.get("status"), ListingStatus.ACTIVE));
            p = cb.and(p, cb.isFalse(root.get("hidden")));
            if (excludeListingId != null) {
                p = cb.and(p, cb.notEqual(root.get("id"), excludeListingId));
            }
            return p;
        };

        return listingRepository.findAll(
                        spec,
                        PageRequest.of(0, safeLimit, Sort.by(Sort.Direction.DESC, "createdAt"))
                ).getContent().stream()
                .map(this::toAlternativeDto)
                .toList();
    }

    private BookAlternativeDto toAlternativeDto(Listing listing) {
        String exchangeLabel = listing.getMode() == ListingMode.SWAP ? "Nhận trao đổi" : null;
        return new BookAlternativeDto(
                listing.getId(),
                listing.getCourseCode(),
                listing.getTitle(),
                listing.getCoverShortTitle(),
                listing.getCoverSubtitle(),
                listing.getPublisherTag(),
                listing.getPaletteName(),
                listing.getConditionPercent(),
                listing.getHighlightLabel(),
                listing.getFreebieDescription(),
                listing.getMode(),
                listing.getPriceVnd(),
                exchangeLabel,
                listing.getSeller().getFullName(),
                listing.getSeller().getRatingAvg(),
                listing.getCampus().getFullName()
        );
    }

    private HighlightPageDto toHighlightPageDto(ListingImage img, String publisherTag) {
        String safeTag = (publisherTag != null && !publisherTag.isBlank()) ? publisherTag : "UniBook";
        String footer = "© " + safeTag + " • UniBook";
        return new HighlightPageDto(
                img.getId(),
                img.getPageNumberLabel(),
                img.getChapterLabel(),
                img.getChipSummary(),
                img.getSectionTitle(),
                img.getExcerptText(),
                img.getHighlightNotePeach(),
                img.getHighlightFormulaSand(),
                img.getFormulaAsideNote(),
                img.getMarginHandwrittenNote(),
                img.getCameraCaptureSummary(),
                footer,
                img.isCover(),
                img.getPublicUrl()
        );
    }

    private List<String> deserializeStrings(String json) {
        if (json == null || json.isBlank()) {
            return List.of();
        }
        try {
            return objectMapper.readValue(json, new TypeReference<>() {});
        } catch (Exception ex) {
            return List.of();
        }
    }

    public static String formatRelativeTime(Instant timestamp, String prefix) {
        if (timestamp == null) {
            return prefix + " gần đây";
        }
        long minutes = Math.max(1, Duration.between(timestamp, Instant.now()).toMinutes());
        if (minutes < 60) {
            return prefix + " " + minutes + " phút trước";
        }
        long hours = minutes / 60;
        if (hours < 24) {
            return prefix + " " + hours + " giờ trước";
        }
        long days = hours / 24;
        return prefix + " " + days + " ngày trước";
    }
}
