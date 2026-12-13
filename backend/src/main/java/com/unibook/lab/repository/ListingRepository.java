package com.unibook.lab.repository;

import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingStatus;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ListingRepository extends JpaRepository<Listing, UUID>, JpaSpecificationExecutor<Listing> {

    @Override
    @EntityGraph(attributePaths = {"seller", "campus"})
    Page<Listing> findAll(Specification<Listing> spec, Pageable pageable);

    @Query("select upper(l.courseCode), count(l) from Listing l "
            + "where l.status = :status and l.hidden = false group by upper(l.courseCode)")
    List<Object[]> countVisibleByCourseCode(@Param("status") ListingStatus status);

    int countByStatusAndHiddenFalse(ListingStatus status);

    int countByCampusIdAndStatusAndHiddenFalse(String campusId, ListingStatus status);

    int countByCourseCodeInAndStatusAndHiddenFalse(Collection<String> courseCodes, ListingStatus status);

    int countByCampusIdAndCourseCodeInAndStatusAndHiddenFalse(
            String campusId,
            Collection<String> courseCodes,
            ListingStatus status
    );

    @EntityGraph(attributePaths = {"seller", "campus"})
    List<Listing> findAllByCourseCodeInAndStatusAndHiddenFalseOrderByCreatedAtDesc(
            Collection<String> courseCodes,
            ListingStatus status
    );

    @Modifying
    @Query("update Listing l set l.viewsCount = l.viewsCount + 1 where l.id = :id")
    int incrementViewsCount(@Param("id") UUID id);

    @EntityGraph(attributePaths = {"seller", "campus"})
    List<Listing> findAllBySellerIdOrderByCreatedAtDesc(UUID sellerId);

    @EntityGraph(attributePaths = {"seller", "campus"})
    List<Listing> findAllBySellerIdAndStatusOrderByCreatedAtDesc(UUID sellerId, ListingStatus status);

    @EntityGraph(attributePaths = {"seller", "campus"})
    List<Listing> findAllBySellerIdAndStatusAndHiddenFalseOrderByCreatedAtDesc(UUID sellerId, ListingStatus status);

    int countBySellerIdAndStatus(UUID sellerId, ListingStatus status);

    int countBySellerIdAndStatusAndHiddenFalse(UUID sellerId, ListingStatus status);

    List<Listing> findAllByStatusAndTrashExpiresAtBefore(ListingStatus status, Instant cutoff);
}
