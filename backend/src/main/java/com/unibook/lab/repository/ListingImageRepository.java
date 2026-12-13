package com.unibook.lab.repository;

import com.unibook.lab.entity.ListingImage;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ListingImageRepository extends JpaRepository<ListingImage, UUID> {

    List<ListingImage> findAllByListingIdOrderBySortOrderAsc(UUID listingId);

    List<ListingImage> findAllByListingIdInOrderBySortOrderAsc(Collection<UUID> listingIds);

    boolean existsByObjectKey(String objectKey);

    boolean existsByObjectKeyAndListingIdNot(String objectKey, UUID listingId);

    @Modifying(flushAutomatically = true)
    @Query("delete from ListingImage i where i.listing.id = :listingId")
    void deleteAllByListingId(@Param("listingId") UUID listingId);
}
