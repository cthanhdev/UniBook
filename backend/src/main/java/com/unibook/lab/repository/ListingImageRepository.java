package com.unibook.lab.repository;

import com.unibook.lab.entity.ListingImage;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ListingImageRepository extends JpaRepository<ListingImage, UUID> {

    List<ListingImage> findAllByListingIdOrderBySortOrderAsc(UUID listingId);

    void deleteAllByListingId(UUID listingId);
}
