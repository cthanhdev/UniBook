package com.unibook.lab.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(
        name = "reviews",
        indexes = @Index(name = "idx_review_target_user", columnList = "target_user_id")
)
public class Review {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "target_user_id", nullable = false)
    private User targetUser;

    @Column(name = "reviewer_name", nullable = false, length = 120)
    private String reviewerName;

    @Column(name = "reviewer_initials", nullable = false, length = 8)
    private String reviewerInitials;

    @Column(name = "reviewer_cohort_badge", nullable = false, length = 64)
    private String reviewerCohortBadge;

    @Column(nullable = false)
    private double rating;

    @Column(name = "course_code", nullable = false, length = 16)
    private String courseCode;

    @Column(name = "handoff_badge_label", nullable = false, length = 80)
    private String handoffBadgeLabel;

    @Column(name = "is_swap", nullable = false)
    private boolean swap = false;

    @Column(name = "is_seller_role", nullable = false)
    private boolean sellerRole = true;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String comment;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    protected Review() {
    }

    public Review(
            User targetUser,
            String reviewerName,
            String reviewerInitials,
            String reviewerCohortBadge,
            double rating,
            String courseCode,
            String handoffBadgeLabel,
            boolean swap,
            boolean sellerRole,
            String comment,
            Instant createdAt
    ) {
        this.targetUser = targetUser;
        this.reviewerName = reviewerName;
        this.reviewerInitials = reviewerInitials;
        this.reviewerCohortBadge = reviewerCohortBadge;
        this.rating = rating;
        this.courseCode = courseCode;
        this.handoffBadgeLabel = handoffBadgeLabel;
        this.swap = swap;
        this.sellerRole = sellerRole;
        this.comment = comment;
        this.createdAt = createdAt;
    }

    @PrePersist
    void prePersist() {
        if (this.createdAt == null) {
            this.createdAt = Instant.now();
        }
    }

    public UUID getId() {
        return id;
    }

    public User getTargetUser() {
        return targetUser;
    }

    public String getReviewerName() {
        return reviewerName;
    }

    public String getReviewerInitials() {
        return reviewerInitials;
    }

    public String getReviewerCohortBadge() {
        return reviewerCohortBadge;
    }

    public double getRating() {
        return rating;
    }

    public String getCourseCode() {
        return courseCode;
    }

    public String getHandoffBadgeLabel() {
        return handoffBadgeLabel;
    }

    public boolean isSwap() {
        return swap;
    }

    public boolean isSellerRole() {
        return sellerRole;
    }

    public String getComment() {
        return comment;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}
