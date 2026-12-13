package com.unibook.lab.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(
        name = "listings",
        indexes = {
                @Index(name = "idx_listing_status_hidden_campus", columnList = "status, is_hidden, campus_id"),
                @Index(name = "idx_listing_course", columnList = "course_code"),
                @Index(name = "idx_listing_seller_status", columnList = "seller_id, status")
        }
)
public class Listing {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "seller_id", nullable = false)
    private User seller;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "campus_id", nullable = false)
    private Campus campus;

    @Column(name = "course_code", nullable = false, length = 16)
    private String courseCode;

    @Column(nullable = false, length = 200)
    private String title;

    @Column(name = "cover_short_title", nullable = false, length = 64)
    private String coverShortTitle;

    @Column(name = "cover_subtitle", nullable = false, length = 80)
    private String coverSubtitle;

    @Column(name = "publisher_tag", nullable = false, length = 24)
    private String publisherTag;

    @Column(name = "palette_name", nullable = false, length = 16)
    private String paletteName;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 16)
    private ListingMode mode;

    @Column(name = "price_vnd", nullable = false)
    private int priceVnd = 0;

    @Column(name = "original_price_vnd")
    private Integer originalPriceVnd;

    @Column(name = "swap_target_course", length = 120)
    private String swapTargetCourse;

    @Column(name = "swap_delta_vnd", nullable = false)
    private int swapDeltaVnd = 0;

    @Column(name = "condition_percent", nullable = false)
    private int conditionPercent;

    @Column(name = "condition_description", nullable = false, columnDefinition = "TEXT")
    private String conditionDescription;

    @Column(name = "highlight_label", nullable = false, length = 64)
    private String highlightLabel;

    @Column(name = "highlight_tags_json", nullable = false, columnDefinition = "TEXT")
    private String highlightTagsJson = "[]";

    @Column(name = "freebie_description", length = 255)
    private String freebieDescription;

    @Column(name = "handoff_spots_json", nullable = false, columnDefinition = "TEXT")
    private String handoffSpotsJson = "[]";

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 16)
    private ListingStatus status = ListingStatus.ACTIVE;

    @Enumerated(EnumType.STRING)
    @Column(name = "previous_status", length = 16)
    private ListingStatus previousStatus;

    @Column(name = "is_hidden", nullable = false)
    private boolean hidden = false;

    @Column(name = "has_active_deal", nullable = false)
    private boolean hasActiveDeal = false;

    @Column(name = "views_count", nullable = false)
    private int viewsCount = 0;

    @Column(name = "deleted_at")
    private Instant deletedAt;

    @Column(name = "trash_expires_at")
    private Instant trashExpiresAt;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    protected Listing() {
    }

    public Listing(
            User seller,
            Campus campus,
            String courseCode,
            String title,
            String coverShortTitle,
            String coverSubtitle,
            String publisherTag,
            String paletteName,
            ListingMode mode,
            int priceVnd,
            Integer originalPriceVnd,
            String swapTargetCourse,
            int swapDeltaVnd,
            int conditionPercent,
            String conditionDescription,
            String highlightLabel,
            String highlightTagsJson,
            String freebieDescription,
            String handoffSpotsJson,
            ListingStatus status
    ) {
        this.seller = seller;
        this.campus = campus;
        this.courseCode = courseCode;
        this.title = title;
        this.coverShortTitle = coverShortTitle;
        this.coverSubtitle = coverSubtitle;
        this.publisherTag = publisherTag;
        this.paletteName = paletteName;
        this.mode = mode;
        this.priceVnd = priceVnd;
        this.originalPriceVnd = originalPriceVnd;
        this.swapTargetCourse = swapTargetCourse;
        this.swapDeltaVnd = swapDeltaVnd;
        this.conditionPercent = conditionPercent;
        this.conditionDescription = conditionDescription;
        this.highlightLabel = highlightLabel;
        this.highlightTagsJson = highlightTagsJson;
        this.freebieDescription = freebieDescription;
        this.handoffSpotsJson = handoffSpotsJson;
        this.status = status;
    }

    @PrePersist
    void prePersist() {
        Instant now = Instant.now();
        if (this.createdAt == null) {
            this.createdAt = now;
        }
        if (this.updatedAt == null) {
            this.updatedAt = now;
        }
    }

    @PreUpdate
    void preUpdate() {
        this.updatedAt = Instant.now();
    }

    public UUID getId() {
        return id;
    }

    public User getSeller() {
        return seller;
    }

    public Campus getCampus() {
        return campus;
    }

    public void setCampus(Campus campus) {
        this.campus = campus;
    }

    public String getCourseCode() {
        return courseCode;
    }

    public String getTitle() {
        return title;
    }

    public void setTitle(String title) {
        this.title = title;
    }

    public void setCoverShortTitle(String coverShortTitle) {
        this.coverShortTitle = coverShortTitle;
    }

    public String getCoverShortTitle() {
        return coverShortTitle;
    }

    public String getCoverSubtitle() {
        return coverSubtitle;
    }

    public String getPublisherTag() {
        return publisherTag;
    }

    public String getPaletteName() {
        return paletteName;
    }

    public ListingMode getMode() {
        return mode;
    }

    public void setMode(ListingMode mode) {
        this.mode = mode;
    }

    public int getPriceVnd() {
        return priceVnd;
    }

    public void setPriceVnd(int priceVnd) {
        this.priceVnd = priceVnd;
    }

    public Integer getOriginalPriceVnd() {
        return originalPriceVnd;
    }

    public String getSwapTargetCourse() {
        return swapTargetCourse;
    }

    public void setSwapTargetCourse(String swapTargetCourse) {
        this.swapTargetCourse = swapTargetCourse;
    }

    public int getSwapDeltaVnd() {
        return swapDeltaVnd;
    }

    public void setSwapDeltaVnd(int swapDeltaVnd) {
        this.swapDeltaVnd = swapDeltaVnd;
    }

    public int getConditionPercent() {
        return conditionPercent;
    }

    public void setConditionPercent(int conditionPercent) {
        this.conditionPercent = conditionPercent;
    }

    public String getConditionDescription() {
        return conditionDescription;
    }

    public void setConditionDescription(String conditionDescription) {
        this.conditionDescription = conditionDescription;
    }

    public String getHighlightLabel() {
        return highlightLabel;
    }

    public void setHighlightLabel(String highlightLabel) {
        this.highlightLabel = highlightLabel;
    }

    public String getHighlightTagsJson() {
        return highlightTagsJson;
    }

    public void setHighlightTagsJson(String highlightTagsJson) {
        this.highlightTagsJson = highlightTagsJson;
    }

    public String getFreebieDescription() {
        return freebieDescription;
    }

    public void setFreebieDescription(String freebieDescription) {
        this.freebieDescription = freebieDescription;
    }

    public String getHandoffSpotsJson() {
        return handoffSpotsJson;
    }

    public void setHandoffSpotsJson(String handoffSpotsJson) {
        this.handoffSpotsJson = handoffSpotsJson;
    }

    public ListingStatus getStatus() {
        return status;
    }

    public void setStatus(ListingStatus status) {
        this.status = status;
    }

    public ListingStatus getPreviousStatus() {
        return previousStatus;
    }

    public void setPreviousStatus(ListingStatus previousStatus) {
        this.previousStatus = previousStatus;
    }

    public boolean isHidden() {
        return hidden;
    }

    public void setHidden(boolean hidden) {
        this.hidden = hidden;
    }

    public boolean isHasActiveDeal() {
        return hasActiveDeal;
    }

    public void setHasActiveDeal(boolean hasActiveDeal) {
        this.hasActiveDeal = hasActiveDeal;
    }

    public int getViewsCount() {
        return viewsCount;
    }

    public void setViewsCount(int viewsCount) {
        this.viewsCount = viewsCount;
    }

    public Instant getDeletedAt() {
        return deletedAt;
    }

    public void setDeletedAt(Instant deletedAt) {
        this.deletedAt = deletedAt;
    }

    public Instant getTrashExpiresAt() {
        return trashExpiresAt;
    }

    public void setTrashExpiresAt(Instant trashExpiresAt) {
        this.trashExpiresAt = trashExpiresAt;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }
}
