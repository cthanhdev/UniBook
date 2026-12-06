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
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Manages idempotent favorite toggles and saved textbook lists (`M-BOOK-03`, `M-BOOK-04`).
 */
@Service
@Transactional(noRollbackFor = ApiException.class)
public class FavoriteService {

    private final FavoriteRepository favoriteRepository;
    private final ListingRepository listingRepository;
    private final UserRepository userRepository;

    public FavoriteService(
            FavoriteRepository favoriteRepository,
            ListingRepository listingRepository,
            UserRepository userRepository
    ) {
        this.favoriteRepository = favoriteRepository;
        this.listingRepository = listingRepository;
        this.userRepository = userRepository;
    }

    public FavoriteToggleResponseDto addFavorite(UUID userId, UUID listingId) {
        Listing listing = listingRepository.findById(listingId)
                .filter(l -> l.getStatus() != ListingStatus.TRASH)
                .orElseThrow(() -> ApiException.notFound("Nội dung không còn tồn tại hoặc đã bị gỡ.", listingId.toString()));

        User user = userRepository.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("Phiên đăng nhập không hợp lệ."));

        if (!favoriteRepository.existsByUserIdAndListingId(userId, listingId)) {
            favoriteRepository.save(new Favorite(user, listing));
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
            case ACTIVE -> "AVAILABLE";
            case SOLD -> "SOLD";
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
