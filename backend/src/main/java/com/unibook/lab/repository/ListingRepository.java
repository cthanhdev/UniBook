package com.unibook.lab.repository;

import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingStatus;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;

public interface ListingRepository extends JpaRepository<Listing, UUID>, JpaSpecificationExecutor<Listing> {

    int countByCourseCodeIgnoreCaseAndStatusAndHiddenFalse(String courseCode, ListingStatus status);

    int countByStatusAndHiddenFalse(ListingStatus status);

    int countByCampusIdAndStatusAndHiddenFalse(String campusId, ListingStatus status);

    int countByCourseCodeInAndStatusAndHiddenFalse(Collection<String> courseCodes, ListingStatus status);

    List<Listing> findAllByCourseCodeInAndStatusAndHiddenFalseOrderByCreatedAtDesc(
            Collection<String> courseCodes,
            ListingStatus status
    );

    List<Listing> findTop4ByCourseCodeIgnoreCaseAndIdNotAndStatusAndHiddenFalseOrderByCreatedAtDesc(
            String courseCode,
            UUID excludeId,
            ListingStatus status
    );

    List<Listing> findAllBySellerIdOrderByCreatedAtDesc(UUID sellerId);

    List<Listing> findAllBySellerIdAndStatusOrderByCreatedAtDesc(UUID sellerId, ListingStatus status);

    int countBySellerIdAndStatus(UUID sellerId, ListingStatus status);
}
