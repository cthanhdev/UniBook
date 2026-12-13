package com.unibook.lab.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(
        name = "users",
        uniqueConstraints = @UniqueConstraint(
                name = "uk_users_univ_mssv",
                columnNames = {"university_id", "mssv"}
        )
)
public class User {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "university_id", nullable = false)
    private University university;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "preferred_campus_id")
    private Campus preferredCampus;

    @Column(nullable = false, unique = true, length = 160)
    private String email;

    @Column(nullable = false, length = 32)
    private String mssv;

    @Column(name = "full_name", nullable = false, length = 120)
    private String fullName;

    @Column(nullable = false, length = 16)
    private String cohort;

    @Column(nullable = false)
    private boolean verified = false;

    @Column(name = "has_completed_onboarding", nullable = false)
    private boolean hasCompletedOnboarding = false;

    @Column(name = "notification_permission_granted", nullable = false)
    private boolean notificationPermissionGranted = false;

    @Column(name = "auto_notify_new_matches", nullable = false)
    private boolean autoNotifyNewMatches = true;

    @Column(name = "notify_freebie_matches", nullable = false)
    private boolean notifyFreebieMatches = true;

    @Column(name = "rating_avg", nullable = false)
    private double ratingAvg = 0.0;

    @Column(name = "review_count", nullable = false)
    private int reviewCount = 0;

    @Column(name = "completed_deals_count", nullable = false)
    private int completedDealsCount = 0;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    protected User() {
    }

    public User(
            University university,
            Campus preferredCampus,
            String email,
            String mssv,
            String fullName,
            String cohort,
            boolean verified
    ) {
        this.university = university;
        this.preferredCampus = preferredCampus;
        this.email = email;
        this.mssv = mssv;
        this.fullName = fullName;
        this.cohort = cohort;
        this.verified = verified;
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

    public University getUniversity() {
        return university;
    }

    public void setUniversity(University university) {
        this.university = university;
    }

    public Campus getPreferredCampus() {
        return preferredCampus;
    }

    public void setPreferredCampus(Campus preferredCampus) {
        this.preferredCampus = preferredCampus;
    }

    public String getEmail() {
        return email;
    }

    public void setEmail(String email) {
        this.email = email;
    }

    public String getMssv() {
        return mssv;
    }

    public void setMssv(String mssv) {
        this.mssv = mssv;
    }

    public String getFullName() {
        return fullName;
    }

    public void setFullName(String fullName) {
        this.fullName = fullName;
    }

    public String getCohort() {
        return cohort;
    }

    public void setCohort(String cohort) {
        this.cohort = cohort;
    }

    public boolean isVerified() {
        return verified;
    }

    public void setVerified(boolean verified) {
        this.verified = verified;
    }

    public boolean isHasCompletedOnboarding() {
        return hasCompletedOnboarding;
    }

    public void setHasCompletedOnboarding(boolean hasCompletedOnboarding) {
        this.hasCompletedOnboarding = hasCompletedOnboarding;
    }

    public boolean isNotificationPermissionGranted() {
        return notificationPermissionGranted;
    }

    public void setNotificationPermissionGranted(boolean notificationPermissionGranted) {
        this.notificationPermissionGranted = notificationPermissionGranted;
    }

    public boolean isAutoNotifyNewMatches() {
        return autoNotifyNewMatches;
    }

    public void setAutoNotifyNewMatches(boolean autoNotifyNewMatches) {
        this.autoNotifyNewMatches = autoNotifyNewMatches;
    }

    public boolean isNotifyFreebieMatches() {
        return notifyFreebieMatches;
    }

    public void setNotifyFreebieMatches(boolean notifyFreebieMatches) {
        this.notifyFreebieMatches = notifyFreebieMatches;
    }

    public double getRatingAvg() {
        return ratingAvg;
    }

    public void setRatingAvg(double ratingAvg) {
        this.ratingAvg = ratingAvg;
    }

    public int getReviewCount() {
        return reviewCount;
    }

    public void setReviewCount(int reviewCount) {
        this.reviewCount = reviewCount;
    }

    public int getCompletedDealsCount() {
        return completedDealsCount;
    }

    public void setCompletedDealsCount(int completedDealsCount) {
        this.completedDealsCount = completedDealsCount;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}
