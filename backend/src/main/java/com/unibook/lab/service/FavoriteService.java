package com.unibook.lab.service;

import com.unibook.lab.dto.book.FavoriteListingDto;
import com.unibook.lab.dto.book.FavoriteToggleResponseDto;
import com.unibook.lab.entity.Favorite;
import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import com.unibook.lab.entity.User;
import com.unibook.lab.exception.ApiException;
import com.unibook.lab.repository.FavoriteRepository;
import com.unibook.lab.repository.ListingRepository;
import com.unibook.lab.repository.UserRepository;
import java.util.List;
import java.util.UUID;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Manages idempotent favorite toggles and saved textbook lists (`M-BOOK-03`, `M-BOOK-04`).
 */
@Service
@Transactional(noRollbackFor = ApiException.class)
public class FavoriteService {

    private final FavoriteRepository favoriteRepository;
    private final ListingRepository listingRepository;
    private final UserRepository userRepository;
    private final TransactionTemplate requiresNewTx;

    public FavoriteService(
            FavoriteRepository favoriteRepository,
            ListingRepository listingRepository,
            UserRepository userRepository,
            PlatformTransactionManager transactionManager
    ) {
        this.favoriteRepository = favoriteRepository;
        this.listingRepository = listingRepository;
        this.userRepository = userRepository;
        this.requiresNewTx = new TransactionTemplate(transactionManager);
        this.requiresNewTx.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }

    public FavoriteToggleResponseDto addFavorite(UUID userId, UUID listingId) {
        Listing listing = listingRepository.findById(listingId)
                .filter(l -> (l.getStatus() == ListingStatus.ACTIVE || l.getStatus() == ListingStatus.SOLD) && !l.isHidden())
                .orElseThrow(() -> ApiException.notFound("Nội dung không còn tồn tại hoặc đã bị gỡ.", listingId.toString()));

        if (!userRepository.existsById(userId)) {
            throw ApiException.unauthorized("Phiên đăng nhập không hợp lệ.");
        }

        if (!favoriteRepository.existsByUserIdAndListingId(userId, listingId)) {
            try {
                requiresNewTx.executeWithoutResult(status -> favoriteRepository.saveAndFlush(
                        new Favorite(userRepository.getReferenceById(userId), listingRepository.getReferenceById(listing.getId()))
                ));
            } catch (DataIntegrityViolationException ignored) {
                // Concurrent double-tap already persisted the unique (user_id, listing_id) favorite.
            }
        }

        int count = favoriteRepository.countByListingId(listingId);
        return new FavoriteToggleResponseDto(listingId, true, count);
    }

    public FavoriteToggleResponseDto removeFavorite(UUID userId, UUID listingId) {
        favoriteRepository.deleteByUserIdAndListingId(userId, listingId);
        int count = listingRepository.existsById(listingId) ? favoriteRepository.countByListingId(listingId) : 0;
        return new FavoriteToggleResponseDto(listingId, false, count);
    }

    @Transactional(readOnly = true)
    public List<FavoriteListingDto> getMyFavorites(UUID userId) {
        return favoriteRepository.findAllByUserIdOrderByCreatedAtDesc(userId).stream()
                .map(fav -> toFavoriteListingDto(fav))
                .toList();
    }

    private FavoriteListingDto toFavoriteListingDto(Favorite fav) {
        Listing listing = fav.getListing();
        User seller = listing.getSeller();
        String mappedStatus = switch (listing.getStatus()) {
            case ACTIVE -> listing.isHidden() ? "REMOVED_404" : "AVAILABLE";
            case SOLD -> listing.isHidden() ? "REMOVED_404" : "SOLD";
            case TRASH, DRAFT -> "REMOVED_404";
        };
        String exchangeLabel = listing.getMode() == ListingMode.SWAP ? "Nhận trao đổi" : null;

        return new FavoriteListingDto(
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
                DiscoveryService.extractInitials(seller.getFullName()),
                seller.getRatingAvg(),
                mappedStatus,
                BookDetailService.formatRelativeTime(fav.getCreatedAt(), "Đã lưu")
        );
    }
}
