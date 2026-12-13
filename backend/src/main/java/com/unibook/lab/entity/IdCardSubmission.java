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
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(
        name = "id_card_submissions",
        indexes = @Index(name = "idx_idcard_user_status", columnList = "user_id, status")
)
public class IdCardSubmission {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "university_id", nullable = false)
    private University university;

    @Column(name = "full_name", nullable = false, length = 120)
    private String fullName;

    @Column(nullable = false, length = 32)
    private String mssv;

    @Column(name = "object_key", nullable = false, length = 255, unique = true)
    private String objectKey;

    @Column(name = "auto_mask_applied", nullable = false)
    private boolean autoMaskApplied = true;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 24)
    private IdCardStatus status = IdCardStatus.PENDING_24H;

    @Column(name = "submitted_at", nullable = false, updatable = false)
    private Instant submittedAt;

    @Column(name = "expected_review_by", nullable = false)
    private Instant expectedReviewBy;

    @Column(name = "rejection_reason", length = 255)
    private String rejectionReason;

    @Column(name = "rejection_tips_json", columnDefinition = "TEXT")
    private String rejectionTipsJson;

    protected IdCardSubmission() {
    }

    public IdCardSubmission(
            User user,
            University university,
            String fullName,
            String mssv,
            String objectKey,
            boolean autoMaskApplied,
            IdCardStatus status,
            Instant submittedAt,
            Instant expectedReviewBy
    ) {
        this.user = user;
        this.university = university;
        this.fullName = fullName;
        this.mssv = mssv;
        this.objectKey = objectKey;
        this.autoMaskApplied = autoMaskApplied;
        this.status = status;
        this.submittedAt = submittedAt;
        this.expectedReviewBy = expectedReviewBy;
    }

    @PrePersist
    void prePersist() {
        if (this.submittedAt == null) {
            this.submittedAt = Instant.now();
        }
    }

    public UUID getId() {
        return id;
    }

    public User getUser() {
        return user;
    }

    public University getUniversity() {
        return university;
    }

    public String getFullName() {
        return fullName;
    }

    public String getMssv() {
        return mssv;
    }

    public String getObjectKey() {
        return objectKey;
    }

    public boolean isAutoMaskApplied() {
        return autoMaskApplied;
    }

    public IdCardStatus getStatus() {
        return status;
    }

    public void setStatus(IdCardStatus status) {
        this.status = status;
    }

    public Instant getSubmittedAt() {
        return submittedAt;
    }

    public Instant getExpectedReviewBy() {
        return expectedReviewBy;
    }

    public String getRejectionReason() {
        return rejectionReason;
    }

    public void setRejectionReason(String rejectionReason) {
        this.rejectionReason = rejectionReason;
    }

    public String getRejectionTipsJson() {
        return rejectionTipsJson;
    }

    public void setRejectionTipsJson(String rejectionTipsJson) {
        this.rejectionTipsJson = rejectionTipsJson;
    }
}
