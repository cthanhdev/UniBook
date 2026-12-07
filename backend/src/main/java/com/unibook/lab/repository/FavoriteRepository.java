package com.unibook.lab.repository;

import com.unibook.lab.entity.Favorite;
import java.util.Collection;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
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

    @Query("select f.listing.id, count(f) from Favorite f where f.listing.id in :listingIds group by f.listing.id")
    List<Object[]> countByListingIds(@Param("listingIds") Collection<UUID> listingIds);

    @Modifying(flushAutomatically = true)
    @Query("delete from Favorite f where f.listing.id = :listingId")
    void deleteAllByListingId(@Param("listingId") UUID listingId);
}
