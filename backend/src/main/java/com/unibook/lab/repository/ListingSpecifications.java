package com.unibook.lab.repository;

import com.unibook.lab.entity.Listing;
import com.unibook.lab.entity.ListingMode;
import com.unibook.lab.entity.ListingStatus;
import jakarta.persistence.criteria.Predicate;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import org.springframework.data.jpa.domain.Specification;

/**
 * Shared dynamic JPA criteria builder guaranteeing identical predicates between
 * `/api/v1/listings/search/count` and `/api/v1/listings/search`.
 */
public final class ListingSpecifications {

    private ListingSpecifications() {
    }

    public static Specification<Listing> fromFilter(
            String query,
            String mode,
            boolean minCondition85,
            boolean hasFreebie,
            boolean lowHighlight,
            String campusId,
            String courseCode
    ) {
        return (root, cq, cb) -> {
            List<Predicate> predicates = new ArrayList<>();
            predicates.add(cb.equal(root.get("status"), ListingStatus.ACTIVE));
            predicates.add(cb.isFalse(root.get("hidden")));

            if (campusId != null && !campusId.isBlank() && !"all".equalsIgnoreCase(campusId.trim())) {
                predicates.add(cb.equal(root.get("campus").get("id"), campusId.trim().toLowerCase(Locale.ROOT)));
            }

            if (mode != null && !mode.isBlank() && !"ALL".equalsIgnoreCase(mode.trim())) {
                ListingMode parsedMode = ListingMode.valueOf(mode.trim().toUpperCase(Locale.ROOT));
                predicates.add(cb.equal(root.get("mode"), parsedMode));
            }

            if (minCondition85) {
                predicates.add(cb.greaterThanOrEqualTo(root.get("conditionPercent"), 85));
            }

            if (hasFreebie) {
                predicates.add(cb.isNotNull(root.get("freebieDescription")));
                predicates.add(cb.notEqual(cb.trim(root.get("freebieDescription")), ""));
            }

            if (lowHighlight) {
                Predicate noWrite = cb.like(cb.lower(root.get("highlightLabel")), "%chưa viết%");
                Predicate fewMark = cb.like(cb.lower(root.get("highlightLabel")), "%ít đánh dấu%");
                Predicate oneTag = cb.like(cb.lower(root.get("highlightLabel")), "%highlight 1 mục%");
                predicates.add(cb.or(noWrite, fewMark, oneTag));
            }

            if (courseCode != null && !courseCode.isBlank()) {
                predicates.add(cb.equal(
                        cb.upper(root.get("courseCode")),
                        courseCode.trim().toUpperCase(Locale.ROOT)
                ));
            }

            if (query != null && !query.isBlank()) {
                String pattern = "%" + escapeLikePattern(query.trim().toLowerCase(Locale.ROOT)) + "%";
                Predicate byTitle = cb.like(cb.lower(root.get("title")), pattern, '\\');
                Predicate byCode = cb.like(cb.lower(root.get("courseCode")), pattern, '\\');
                Predicate bySubtitle = cb.like(cb.lower(root.get("coverSubtitle")), pattern, '\\');
                predicates.add(cb.or(byTitle, byCode, bySubtitle));
            }

            return cb.and(predicates.toArray(Predicate[]::new));
        };
    }

    private static String escapeLikePattern(String value) {
        return value
                .replace("\\", "\\\\")
                .replace("%", "\\%")
                .replace("_", "\\_");
    }
}
