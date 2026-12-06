package com.unibook.lab.repository;

import com.unibook.lab.entity.Favorite;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface FavoriteRepository extends JpaRepository<Favorite, Long> {

    boolean existsByUserIdAndListingId(UUID userId, UUID listingId);

    void deleteByUserIdAndListingId(UUID userId, UUID listingId);

    int countByListingId(UUID listingId);

    int countByUserId(UUID userId);

    @EntityGraph(attributePaths = {"listing", "listing.seller"})
    List<Favorite> findAllByUserIdOrderByCreatedAtDesc(UUID userId);

    @Query("select f.listing.id from Favorite f where f.user.id = :userId")
    Set<UUID> findListingIdsByUserId(@Param("userId") UUID userId);
}
