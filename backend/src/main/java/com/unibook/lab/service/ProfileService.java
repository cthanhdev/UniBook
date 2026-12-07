package com.unibook.lab.service;

import com.unibook.lab.dto.listing.StorefrontListingDto;
import com.unibook.lab.dto.profile.PublicSellerProfileDto;
import com.unibook.lab.dto.profile.StudentProfileSummaryDto;
import com.unibook.lab.dto.profile.StudentReviewItemDto;
import com.unibook.lab.dto.profile.StudentReviewsDto;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.Review;
import com.unibook.lab.entity.User;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.repository.FavoriteRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.ReviewRepository;
import com.unibook.lab.repository.UserRepository;
import java.text.NumberFormat;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Provides private profile hub counters (`M-PROF-01`), public seller profiles (`M-PROF-02`),
 * and review breakdowns (`M-PROF-04`).
 */
@Service
@Transactional(readOnly = true)
public class ProfileService {

    private static final String CURRENT_SEMESTER = "Kỳ 2 (2026–2027)";

    private final UserRepository userRepository;
    private final ListingRepository listingRepository;
    private final FavoriteRepository favoriteRepository;
    private final ReviewRepository reviewRepository;
    private final ListingManageService listingManageService;

    public ProfileService(
            UserRepository userRepository,
            ListingRepository listingRepository,
            FavoriteRepository favoriteRepository,
            ReviewRepository reviewRepository,
            ListingManageService listingManageService
    ) {
        this.userRepository = userRepository;
        this.listingRepository = listingRepository;
        this.favoriteRepository = favoriteRepository;
        this.reviewRepository = reviewRepository;
        this.listingManageService = listingManageService;
    }

    public StudentProfileSummaryDto getMyProfile(UUID userId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Tài khoản không tồn tại hoặc phiên không hợp lệ."));

        List<Listing> activeVisible = listingRepository.findAllBySellerIdAndStatusAndHiddenFalseOrderByCreatedAtDesc(
                userId,
                ListingStatus.ACTIVE
        );
        int activeCount = activeVisible.size();
        int soldCount = listingRepository.countBySellerIdAndStatus(userId, ListingStatus.SOLD);
        int favoriteCount = favoriteRepository.countByUserId(userId);

        List<Review> reviews = reviewRepository.findAllByTargetUserIdOrderByCreatedAtDesc(userId);
        int reviewCount = reviews.size();
        double ratingAvg = computeRatingAvg(reviews);

        String shortCode = user.getUniversity().getShortCode();
        String badgePrefix = user.isVerified() ? "Đã xác minh SV" : "Chưa xác minh SV";
        String universityBadge = badgePrefix + " • " + shortCode + " (" + user.getCohort() + ")";

        Listing featured = activeVisible.isEmpty() ? null : activeVisible.getFirst();
        String featuredTitle = featured != null ? featured.getTitle() : null;
        String featuredCourse = featured != null ? featured.getCourseCode() : null;
        String featuredPriceLabel = featured != null ? formatPriceLabel(featured) : null;
        Integer featuredCondition = featured != null ? featured.getConditionPercent() : null;

        return new StudentProfileSummaryDto(
                user.getId(),
                user.getFullName(),
                DiscoveryService.extractInitials(user.getFullName()),
                universityBadge,
                user.isVerified(),
                ratingAvg,
                reviewCount,
                CURRENT_SEMESTER,
                activeCount,
                soldCount,
                favoriteCount,
                featuredTitle,
                featuredCourse,
                featuredPriceLabel,
                featuredCondition
        );
    }

    public PublicSellerProfileDto getPublicSellerProfile(UUID sellerId) {
        User seller = userRepository.findById(sellerId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy hồ sơ sinh viên.", sellerId.toString()));

        List<Listing> activeListings = listingRepository.findAllBySellerIdAndStatusAndHiddenFalseOrderByCreatedAtDesc(
                sellerId,
                ListingStatus.ACTIVE
        );
        List<StorefrontListingDto> activeDtos = listingManageService.toStorefrontDtos(activeListings);

        List<Review> reviews = reviewRepository.findAllByTargetUserIdOrderByCreatedAtDesc(sellerId);
        List<StudentReviewItemDto> recentReviewDtos = reviews.stream()
                .limit(5)
                .map(this::toReviewItemDto)
                .toList();

        int reviewCount = reviews.size();
        double ratingAvg = computeRatingAvg(reviews);
        int soldCount = listingRepository.countBySellerIdAndStatus(sellerId, ListingStatus.SOLD);
        int completedDeals = Math.max(seller.getCompletedDealsCount(), soldCount);

        String campusCohortBadge = (seller.isVerified() ? "Đã xác minh SV • " : "Chưa xác minh SV • ")
                + seller.getUniversity().getShortCode()
                + " (" + seller.getCohort() + ")";

        String updatedAgo = activeListings.isEmpty()
                ? BookDetailService.formatRelativeTime(seller.getCreatedAt(), "Tham gia")
                : BookDetailService.formatRelativeTime(activeListings.getFirst().getUpdatedAt(), "Cập nhật");

        return new PublicSellerProfileDto(
                seller.getId(),
                seller.getFullName(),
                DiscoveryService.extractInitials(seller.getFullName()),
                campusCohortBadge,
                seller.isVerified(),
                ratingAvg,
                reviewCount,
                completedDeals,
                updatedAgo,
                activeDtos,
                recentReviewDtos
        );
    }

    public StudentReviewsDto getStudentReviews(UUID sellerId) {
        if (!userRepository.existsById(sellerId)) {
            throw ApiException.notFound("Không tìm thấy hồ sơ sinh viên.", sellerId.toString());
        }

        List<Review> reviews = reviewRepository.findAllByTargetUserIdOrderByCreatedAtDesc(sellerId);
        int totalCount = reviews.size();
        int fiveStarCount = 0;
        int fourStarCount = 0;
        int sellerRoleCount = 0;
        int buyerRoleCount = 0;
        int swapCount = 0;

        for (Review r : reviews) {
            long rounded = Math.round(r.getRating());
            if (rounded >= 5) {
                fiveStarCount++;
            } else if (rounded == 4) {
                fourStarCount++;
            }
            if (r.isSellerRole()) {
                sellerRoleCount++;
            } else {
                buyerRoleCount++;
            }
            if (r.isSwap()) {
                swapCount++;
            }
        }

        List<StudentReviewItemDto> items = reviews.stream()
                .map(this::toReviewItemDto)
                .toList();

        return new StudentReviewsDto(
                sellerId,
                computeRatingAvg(reviews),
                totalCount,
                fiveStarCount,
                fourStarCount,
                sellerRoleCount,
                buyerRoleCount,
                swapCount,
                items
        );
    }

    private StudentReviewItemDto toReviewItemDto(Review review) {
        return new StudentReviewItemDto(
                review.getId(),
                review.getReviewerName(),
                review.getReviewerInitials(),
                review.getReviewerCohortBadge(),
                review.getRating(),
                BookDetailService.formatRelativeTime(review.getCreatedAt(), "Đánh giá"),
                review.getCourseCode(),
                review.getHandoffBadgeLabel(),
                review.isSwap(),
                review.isSellerRole(),
                review.getComment()
        );
    }

    private double computeRatingAvg(List<Review> reviews) {
        if (reviews.isEmpty()) {
            return 0.0;
        }
        double sum = 0.0;
        for (Review r : reviews) {
            sum += r.getRating();
        }
        return Math.round((sum / reviews.size()) * 10.0) / 10.0;
    }

    private String formatPriceLabel(Listing listing) {
        if (listing.getMode() == ListingMode.FREEBIE) {
            return "0đ (Tặng)";
        }
        if (listing.getMode() == ListingMode.SWAP) {
            return "Nhận trao đổi";
        }
        NumberFormat nf = NumberFormat.getIntegerInstance(Locale.forLanguageTag("vi-VN"));
        return nf.format(listing.getPriceVnd()) + "đ";
    }
}
